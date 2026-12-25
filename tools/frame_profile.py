#!/usr/bin/env python3
"""WHICH FUNCTION A SLOW FRAME WAS IN. Runs a command (a Godot launch) with this script as its debugger, and asks the
engine for its script profile, frame by frame: every GDScript function with its time. (Not the native calls from them:
asked for those, 4.7.2 crashes at the first script loaded in play. What a function calls of the engine is in its own time.)

  python3 tools/frame_profile.py [--over=12] [--top=12] [--out=<abs file>] -- <godot> <args...>
  under gpu_run.sh: GPU_WRAP="python3 <abs>/tools/frame_profile.py --out=<abs file> --"

Prints PROF lines for each frame whose scripts took longer than --over ms, and at the end what an ordinary frame spends
its scripts on. The profiler itself makes scripts about half as slow again: use it to find out who, not how long.
(needs a debug engine, which tools/bin/godot is)
"""
import signal, socket, struct, subprocess, sys, threading, collections, statistics

over, top, out = 12.0, 12, None
argv = sys.argv[1:]
while argv and argv[0].startswith("--"):
    a = argv.pop(0)
    if a == "--": break
    if a.startswith("--over="): over = float(a[7:])
    if a.startswith("--top="): top = int(a[6:])
    if a.startswith("--out="): out = open(a[6:], "w")

def say(s):
    print(s, file=out or sys.stdout, flush=True)

def enc(v):
    if isinstance(v, bool): return struct.pack("<II", 1, int(v))
    if isinstance(v, int): return struct.pack("<Iq", 2 | 1 << 16, v)
    if isinstance(v, str):
        b = v.encode(); return struct.pack("<II", 4, len(b)) + b + b"\0" * (-len(b) % 4)
    if isinstance(v, list): return struct.pack("<II", 28, len(v)) + b"".join(map(enc, v))
    raise TypeError(v)

class Odd(Exception): pass

def dec(b, p):
    h, = struct.unpack_from("<I", b, p); p += 4
    t, wide = h & 0xff, h >> 16 & 1
    if t == 0: return None, p
    if t == 1: return struct.unpack_from("<I", b, p)[0] != 0, p + 4
    if t == 2: return (struct.unpack_from("<q", b, p)[0], p + 8) if wide else (struct.unpack_from("<i", b, p)[0], p + 4)
    if t == 3: return (struct.unpack_from("<d", b, p)[0], p + 8) if wide else (struct.unpack_from("<f", b, p)[0], p + 4)
    if t in (4, 21):
        n, = struct.unpack_from("<I", b, p); p += 4
        return b[p:p + n].decode(errors="replace"), p + n + (-n % 4)
    if t == 28 and not h >> 16:
        n, = struct.unpack_from("<I", b, p); p += 4
        r = []
        for _ in range(n & 0x7fffffff):
            v, p = dec(b, p); r.append(v)
        return r, p
    if t == 34:
        n, = struct.unpack_from("<I", b, p); p += 4
        r = []
        for _ in range(n):
            k, = struct.unpack_from("<I", b, p); p += 4
            r.append(b[p:p + k].rstrip(b"\0").decode(errors="replace")); p += k + (-k % 4)
        return r, p
    if t in (30, 31, 32, 33):
        n, = struct.unpack_from("<I", b, p); f = {30: "i", 31: "q", 32: "f", 33: "d"}[t]
        return list(struct.unpack_from("<%d%s" % (n, f), b, p + 4)), p + 4 + n * struct.calcsize(f)
    raise Odd(t)

srv = socket.create_server(("127.0.0.1", 0))
port = srv.getsockname()[1]
cmd = argv[:1] + ["--remote-debug", "tcp://127.0.0.1:%d" % port, "--ignore-error-breaks"] + argv[1:]
kid = subprocess.Popen(cmd)
signal.signal(signal.SIGTERM, lambda *_: kid.terminate())
names, total_self, total_all, calls = {}, collections.Counter(), collections.Counter(), collections.Counter()
frames, per = 0, []
odd, seen = collections.Counter(), collections.Counter()

def short(i):
    n = names.get(i, str(i))
    return n.replace("res://", "")

def frame(d):
    global frames
    num, ftime, proc, phys, pframe, script = d[:6]
    p = 7
    for _ in range(d[6]):
        p += 2 + d[p + 1]
    n = d[p]; p += 1
    # (Both the server and the script lists are flat; counts are of elements.)
    fun = []
    step = 5
    k = n // step if n % step == 0 and len(d) - p == n else n
    for i in range(k):
        s = d[p + i * step:p + i * step + step]
        if len(s) < step: break
        fun.append(s)
    frames += 1
    per.append((proc + phys * 0) * 1000)
    for i, c, own, whole, *_ in fun:
        total_self[i] += own; total_all[i] += whole; calls[i] += c
    own_ms = sum(f[2] for f in fun) * 1000
    if own_ms > over:
        fun.sort(key=lambda f: -f[2])
        say("PROF f=%d scripts %.1f ms (frame %.1f proc %.1f phys %.1f)" % (num, own_ms, ftime * 1000, proc * 1000, phys * 1000))
        say("   own:   " + "  ".join("%s %.1f x%d" % (short(f[0]), f[2] * 1000, f[1]) for f in fun[:top] if f[2] > 0.0004))
        fun.sort(key=lambda f: -f[3])
        say("   whole: " + "  ".join("%s %.1f x%d" % (short(f[0]), f[3] * 1000, f[1]) for f in fun[:top * 2] if f[3] > 0.001))

def serve():
    con, _ = srv.accept()
    f = con.makefile("rb")
    def send(m, data, th=1):
        b = enc([m, th, data]); con.sendall(struct.pack("<I", len(b)) + b)
    asked = False
    while True:
        h = f.read(4)
        if len(h) < 4: return
        n, = struct.unpack("<I", h)
        b = f.read(n)
        try: (m, th, d), _ = dec(b, 0)
        except (Odd, struct.error, ValueError) as e:
            odd[repr(e)] += 1; continue
        seen[m] += 1
        # (Once the probe plays, scenes/test/frame_book.gd: switched on in the middle of the boot it crashes the engine.)
        if not asked and m == "output" and "BOOK opens" in str(d):
            asked = True
            send("profiler:servers", [True, [6000, False]])
        if m == "servers:function_signature": names[d[1]] = d[0]
        elif m == "servers:profile_frame": frame(d)
        elif m == "debug_enter": send("continue", [], th)

t = threading.Thread(target=lambda: serve(), daemon=True); t.start()
code = kid.wait()
t.join(3)
say("PROF_HEARD %s, not read %s" % (dict(seen), dict(odd)))
if frames:
    say("PROF_ORDINARY over %d frames, ms a frame (own / whole, calls a frame)" % frames)
    for i, s in total_self.most_common(45):
        say("  %7.3f %7.3f %7.1f  %s" % (s * 1000 / frames, total_all[i] * 1000 / frames, calls[i] / frames, short(i)))
    say("PROF_WHOLE")
    for i, s in total_all.most_common(60):
        say("  %7.3f %7.3f %7.1f  %s" % (total_self[i] * 1000 / frames, s * 1000 / frames, calls[i] / frames, short(i)))
sys.exit(code if code >= 0 else 128 - code)
