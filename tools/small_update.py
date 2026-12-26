#!/usr/bin/env python3
"""SMALL UPDATES (owner, 2026-12-26: "300 mb update is this as efficient as it can be?").

    tools/small_update.py <old patch.pck> <new patch.pck> <out.frd>
    tools/small_update.py --release build/patches <version> <site>      (release_update.sh does)

Every patch is whole (all that changed since the base install), so that anyone on any version can take it. This writes
what turns the patch a player HAS into the new one, byte for byte: which stretches to copy, and the rest, compressed.
game/ui/small_update.gd puts it together; the updater then checks the result against the same SHA-256 as ever.

FORMAT, little endian: "FRD1", u64 length of the new file, u32 number of ops, u32 packed length, zstd(ops); then
chunks to the end: u32 length, u32 packed length, zstd(data). An op is u64 from, u64 length: a stretch of the old file,
or, with from = 2^63 - 1, the next bytes of the data."""
import collections, hashlib, os, struct, subprocess, sys
import numpy as np

NEW = 2 ** 63 - 1
BLOCK = 512
CHUNK = 4 << 20


def files(path):
    """name -> (offset in the pack, size, md5)"""
    with open(path, "rb") as f:
        assert f.read(4) == b"GDPC", path
        v, _, _, _, flags = struct.unpack("<5I", f.read(20))
        base, = struct.unpack("<Q", f.read(8))
        if v >= 3:
            f.seek(struct.unpack("<Q", f.read(8))[0])
        else:
            f.read(64)
        out = {}
        for _ in range(struct.unpack("<I", f.read(4))[0]):
            n, = struct.unpack("<I", f.read(4))
            name = f.read(n).rstrip(b"\0").decode()
            off, size = struct.unpack("<QQ", f.read(16))
            md5 = f.read(16)
            f.read(4)
            out[name] = (base + off, size, md5)
        return out


def alike(old, new):
    """[(from in old, at in new, length)]: blocks of `old` found anywhere in `new`, grown both ways."""
    if len(old) < BLOCK or len(new) < BLOCK:
        return []
    B = np.uint64(0x9E3779B97F4A7C15 | 1)
    inv = np.uint64(pow(int(B), -1, 2 ** 64))
    top = max(len(old), len(new)) + 1
    with np.errstate(over="ignore"):
        up = np.cumprod(np.concatenate([[np.uint64(1)], np.full(top, B)]), dtype=np.uint64)
        down = np.cumprod(np.concatenate([[np.uint64(1)], np.full(top, inv)]), dtype=np.uint64)

        def sums(b, step):
            x = np.frombuffer(b, np.uint8).astype(np.uint64) + np.uint64(1)
            s = np.concatenate([[np.uint64(0)], np.cumsum(x * up[:len(b)], dtype=np.uint64)])
            at = np.arange(0, len(b) - BLOCK + 1, step)
            return at, (s[at + BLOCK] - s[at]) * down[at]
        oat, oh = sums(old, BLOCK)
        nat, nh = sums(new, 1)
    order = np.argsort(oh, kind="stable")
    oh, oat = oh[order], oat[order]
    k = np.minimum(np.searchsorted(oh, nh), len(oh) - 1)
    hits = np.nonzero(oh[k] == nh)[0]
    out, end = [], 0
    for i in hits.tolist():
        if i < end:
            continue
        o = int(oat[k[i]])
        if old[o:o + BLOCK] != new[i:i + BLOCK]:
            continue
        a = 0
        while i - a > end and o - a > 0 and old[o - a - 1] == new[i - a - 1]:
            a += 1
        n = BLOCK
        while old[o + n:o + n + 4096] == new[i + n:i + n + 4096] and len(new) - i - n >= 4096 and len(old) - o - n >= 4096:
            n += 4096
        while i + n < len(new) and o + n < len(old) and old[o + n] == new[i + n]:
            n += 1
        out.append((o - a, i - a, n + a))
        end = i + n
    return out


def pack(b):
    return subprocess.run(["zstd", "-q", "-19", "-c"], input=b, stdout=subprocess.PIPE, check=True).stdout


def make(old_path, new_path, out_path):
    old, new = files(old_path), files(new_path)
    by_md5 = {m: (o, s) for o, s, m in old.values()}
    A, N = open(old_path, "rb"), open(new_path, "rb")

    def read(f, at, n):
        f.seek(at)
        return f.read(n)
    total = os.path.getsize(new_path)
    copies = []
    for name, (off, size, md5) in new.items():
        if size == 0:
            continue
        if md5 in by_md5 and by_md5[md5][1] == size:
            copies.append((by_md5[md5][0], off, size))
        elif name in old:
            o = old[name]
            copies += [(o[0] + a, off + i, n) for a, i, n in alike(read(A, o[0], o[1]), read(N, off, size))]
    copies.sort(key=lambda c: c[1])
    ops, data, at = [], bytearray(), 0
    for frm, to, n in copies + [(0, total, 0)]:
        if to > at:
            ops.append((NEW, to - at))
            data += read(N, at, to - at)
        if n:
            if ops and ops[-1][0] != NEW and ops[-1][0] + ops[-1][1] == frm:
                ops[-1] = (ops[-1][0], ops[-1][1] + n)
            else:
                ops.append((frm, n))
        at = to + n
    assert at == total
    raw = b"".join(struct.pack("<QQ", *o) for o in ops)
    z = pack(raw)
    with open(out_path, "wb") as f:
        f.write(b"FRD1" + struct.pack("<QII", total, len(ops), len(z)) + z)
        for i in range(0, len(data), CHUNK):
            c = bytes(data[i:i + CHUNK])
            z = pack(c)
            f.write(struct.pack("<II", len(c), len(z)) + z)
    print("%s: %.1f MB for %.1f MB, %d ops, %.1f MB of it new" % (
        os.path.basename(out_path), os.path.getsize(out_path) / 1e6, total / 1e6, len(ops), len(data) / 1e6))


def sha(path):
    with open(path, "rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def check(old_path, diff_path, new_path):
    """Put it together as the game does; it must be the new patch to the byte."""
    h = hashlib.sha256()

    def unpack(b):
        return subprocess.run(["zstd", "-d", "-q", "-c"], input=b, stdout=subprocess.PIPE, check=True).stdout
    with open(old_path, "rb") as old, open(diff_path, "rb") as d:
        assert d.read(4) == b"FRD1"
        _, count, z = struct.unpack("<QII", d.read(16))
        ops = struct.iter_unpack("<QQ", unpack(d.read(z)))
        data = b""
        for frm, n in ops:
            if frm != NEW:
                old.seek(frm)
                h.update(old.read(n))
                continue
            while n:
                if not data:
                    raw, z = struct.unpack("<II", d.read(8))
                    data = unpack(d.read(z))
                    assert len(data) == raw
                h.update(data[:n])
                took = min(n, len(data))
                data, n = data[took:], n - took
    assert h.hexdigest() == sha(new_path), "%s does not give %s" % (diff_path, new_path)


# The first version whose card knows the small way (game/ui/small_update.gd), and how many versions back get one.
FIRST = (0, 1, 13)
BACK = 4


def release(root, version, site):
    """For build/patches/<version>: small-<from>-<os>.frd from each of the last versions that went out, and their
    names, sizes and sums in its latest.json."""
    import json
    here = os.path.join(root, version)
    with open(os.path.join(here, "latest.json")) as f:
        info = json.load(f)

    def num(v):
        return tuple(int(x) for x in v.split("."))
    before = []
    for v in os.listdir(root):
        j = os.path.join(root, v, "latest.json")
        if not v.replace(".", "").isdigit() or not FIRST <= num(v) < num(version) or not os.path.exists(os.path.join(root, v, "GATE_OK")):
            continue
        with open(j) as f:
            if json.load(f)["base"] == info["base"]:
                before.append(v)
    for system in ("windows", "linux"):
        ways = {}
        for v in sorted(before, key=num)[-BACK:]:
            old, new = (os.path.join(root, x, "patch-%s-%s.pck" % (x, system)) for x in (v, version))
            name = "small-%s-%s-%s.frd" % (v, version, system)
            out = os.path.join(here, name)
            make(old, new, out)
            check(old, out, new)
            if os.path.getsize(out) < 0.8 * os.path.getsize(new):
                ways[v] = {"url": "%s/%s" % (site, name), "size": os.path.getsize(out), "sha256": sha(out), "of": sha(old)}
        if ways:
            info["small_" + system] = ways
    with open(os.path.join(here, "latest.json"), "w") as f:
        json.dump(info, f, indent=1)


if __name__ == "__main__":
    if sys.argv[1] == "--release":
        release(*sys.argv[2:5])
    else:
        make(*sys.argv[1:4])
        check(*(sys.argv[i] for i in (1, 3, 2)))
