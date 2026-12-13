#!/usr/bin/env python3
"""Count the words a player can read in Filly Rancher, and print them as tables.

    python3 -I tools/dialogue_wordcount.py            # the tables
    python3 -I tools/dialogue_wordcount.py --detail   # plus every counted string, per source

What is counted (player-visible text only, never keys or code):
  1. Conversations: game/data/dialogue/*.tres (compiled from dialogue_src/*.txt), every node
     line and every choice the player can pick. Grouped by source file (act) and by speaker.
  2. Company letters: game/data/story/*.tres (title + body), grouped by chapter.
  3. Stub letters: the _letter(...) bodies in game/systems/letters.gd.
  4. Endings: the closing letters (ui/epilogue.gd letter_text) and the results card
     (systems/endings.gd TITLES and results()).
  5. Toasts: every string literal inside a _toast(...) / call("_toast", ...) / toast call in
     game/ (tests excluded), per file.
  6. Cinematic captions: every "caption": value and caption variable, per file.
  7. Guidance UI: objective card words and explainers (systems/objective.gd), onboarding
     tips, Spike's tips, Rescue-path site prompts (world/act3_world.gd), the request board's
     chapter wording (systems/story_wording.gd).

Counts are approximate for the GDScript sources (strings are pulled out by pattern, format
specifiers like %d count as one word, a few one-word identifiers may be dropped by the
identifier filter). Conversations and letters are exact.

It also prints the longest runs of consecutive talk-box lines with no player choice in
between, per conversation.
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAME = os.path.join(ROOT, "game")
DETAIL = "--detail" in sys.argv

STR = re.compile(r'(&|\^)?"((?:[^"\\\n]|\\.)*)"')
IDENT = re.compile(r"^[a-z0-9_./:#%\-]*$")
WORD = re.compile(r"[A-Za-z0-9{%]")

details = {}


def words(text):
    return sum(1 for tok in text.split() if WORD.search(tok))


def note(group, text):
    details.setdefault(group, []).append(text)


def rel(path):
    return os.path.relpath(path, ROOT)


# --- 1. conversations ------------------------------------------------------------------

def source_of_ids():
    """Conversation id -> the dialogue_src file it is written in."""
    out = {}
    for path in sorted(glob.glob(os.path.join(GAME, "data", "dialogue_src", "*.txt"))):
        for line in open(path, encoding="utf-8"):
            if line.startswith("=== "):
                out[line[4:].strip()] = os.path.basename(path)
    return out


def load_conversations():
    convs = []
    for path in sorted(glob.glob(os.path.join(GAME, "data", "dialogue", "*.tres"))):
        t = open(path, encoding="utf-8").read()
        cid = re.search(r'^id = &"([^"]*)"', t, re.M).group(1)
        speaker = re.search(r'^speaker = &"([^"]*)"', t, re.M).group(1)
        bark = re.search(r"^bark = true", t, re.M) is not None
        i = t.index("Array[Dictionary](") + len("Array[Dictionary](")
        j = t.rindex(")")
        nodes = json.loads(t[i:j])
        convs.append({"id": cid, "speaker": speaker, "bark": bark, "nodes": nodes})
    return convs


def longest_run(nodes):
    """Longest chain of talk-box lines joined only by `next` (no choice in between), and the
    longest full path through the conversation counting every box."""
    by_id = {n["id"]: n for n in nodes}

    def run_from(nid, seen):
        n = by_id.get(nid)
        if n is None or nid in seen:
            return 0
        if n.get("choices"):
            return 1
        nxt = n.get("next", "")
        return 1 + (run_from(nxt, seen | {nid}) if nxt else 0)

    def path_from(nid, seen):
        n = by_id.get(nid)
        if n is None or nid in seen:
            return 0
        seen = seen | {nid}
        best = 0
        if n.get("choices"):
            for c in n["choices"]:
                best = max(best, path_from(c.get("next", ""), seen))
        elif n.get("next"):
            best = path_from(n["next"], seen)
        return 1 + best

    run = max((run_from(n["id"], set()) for n in nodes), default=0)
    full = path_from(nodes[0]["id"], set()) if nodes else 0
    return run, full


# --- GDScript string pulling ------------------------------------------------------------

def gd_strings(span):
    out = []
    for m in STR.finditer(span):
        if m.group(1):  # &"StringName" or ^"NodePath"
            continue
        s = m.group(2)
        before = span[max(0, m.start() - 12):m.start()]
        if re.search(r"(get|get_var|has_flag|set_flag|has|call|load|get_node_or_null)\($", before):
            continue
        if s in ("toast", "_toast") or IDENT.match(s):
            continue
        out.append(s.replace('\\"', '"').replace("\\n", " "))
    return out


def balanced(text, open_at):
    """From the '(' (or '[' '{') at open_at, the span to its matching closer."""
    depth = 0
    i = open_at
    in_str = False
    while i < len(text):
        ch = text[i]
        if in_str:
            if ch == "\\":
                i += 2
                continue
            if ch == '"':
                in_str = False
        elif ch == '"':
            in_str = True
        elif ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
            if depth == 0:
                return text[open_at:i + 1]
        i += 1
    return text[open_at:]


def strip_comments(text):
    out = []
    for line in text.splitlines():
        # Drop a # comment that is not inside a string (good enough for this codebase).
        in_str = False
        cut = len(line)
        k = 0
        while k < len(line):
            ch = line[k]
            if in_str:
                if ch == "\\":
                    k += 2
                    continue
                if ch == '"':
                    in_str = False
            elif ch == '"':
                in_str = True
            elif ch == "#":
                cut = k
                break
            k += 1
        out.append(line[:cut])
    return "\n".join(out)


def gd_files():
    for path in sorted(glob.glob(os.path.join(GAME, "**", "*.gd"), recursive=True)):
        r = rel(path)
        if "/test/" in r or "/test_input/" in r or "/addons/" in r or "/scenes/test/" in r:
            continue
        yield path


TOAST = re.compile(r'(?<!func )(\b_toast\(|call\("_toast",|call\("toast",|\.toast\()')
CAPTION = re.compile(r'"caption":\s*|\bcaption\s*:?=\s*|^const LINE := ', re.M)


def toasts_and_captions():
    toasts, caps = {}, {}
    for path in gd_files():
        text = strip_comments(open(path, encoding="utf-8").read())
        r = rel(path)
        for m in TOAST.finditer(text):
            paren = text.index("(", m.start())
            for s in gd_strings(balanced(text, paren)):
                toasts[r] = toasts.get(r, 0) + words(s)
                note("toast " + r, s)
        # Cinematic captions are only staged from game/world/ (ui/ "caption" is a label name).
        if not r.startswith("game/world/"):
            continue
        for m in CAPTION.finditer(text):
            line_end = text.find("\n", m.end())
            for s in gd_strings(text[m.end():line_end]):
                caps[r] = caps.get(r, 0) + words(s)
                note("caption " + r, s)
    return toasts, caps


def func_body(text, name):
    m = re.search(r"^(static )?func %s\b" % name, text, re.M)
    if not m:
        return ""
    nxt = re.search(r"^(static )?func ", text[m.end():], re.M)
    return text[m.start(): m.end() + (nxt.start() if nxt else len(text))]


def const_block(text, name):
    m = re.search(r"^const %s\b[^=]*=\s*" % name, text, re.M)
    if not m:
        return ""
    return balanced(text, m.end())


def file_strings(relpath, chunks, group):
    text = strip_comments(open(os.path.join(ROOT, relpath), encoding="utf-8").read())
    n = 0
    for chunk in chunks(text):
        for s in gd_strings(chunk):
            n += words(s)
            note(group, s)
    return n


# --- main ---------------------------------------------------------------------------------

def table(title, rows, total_label="Total"):
    print("\n### " + title + "\n")
    print("| Group | Items | Words |")
    print("|---|---:|---:|")
    tot_i = tot_w = 0
    for name, items, w in rows:
        print("| %s | %s | %d |" % (name, items, w))
        tot_i += items if isinstance(items, int) else 0
        tot_w += w
    print("| **%s** | %d | **%d** |" % (total_label, tot_i, tot_w))
    return tot_w


def main():
    src = source_of_ids()
    convs = load_conversations()
    grand = 0

    # Conversations by source file.
    by_file, by_speaker, runs = {}, {}, []
    for c in convs:
        f = src.get(c["id"], "(no source)")
        if c["bark"]:
            f += " (barks)"
        w_conv = 0
        for n in c["nodes"]:
            who = n.get("who", c["speaker"])
            w = words(n.get("text", ""))
            w_conv += w
            by_speaker.setdefault(who, [0, 0])
            by_speaker[who][0] += 1
            by_speaker[who][1] += w
            note("talk " + c["id"], n.get("text", ""))
            for ch in n.get("choices", []):
                cw = words(ch.get("text", ""))
                w_conv += cw
                by_speaker.setdefault("player (choices)", [0, 0])
                by_speaker["player (choices)"][0] += 1
                by_speaker["player (choices)"][1] += cw
                note("talk " + c["id"], "> " + ch.get("text", ""))
        by_file.setdefault(f, [0, 0])
        by_file[f][0] += 1
        by_file[f][1] += w_conv
        run, full = longest_run(c["nodes"])
        runs.append((run, full, c["id"], f, len(c["nodes"])))

    conv_total = table("Conversations by source file (items = conversations)",
        [(k, v[0], v[1]) for k, v in sorted(by_file.items())], "Conversations total")
    table("Conversations by speaker (items = lines)",
        [(k, v[0], v[1]) for k, v in sorted(by_speaker.items(), key=lambda kv: -kv[1][1])],
        "Conversations total")
    grand += conv_total

    # Company letters.
    chap = {}
    for path in sorted(glob.glob(os.path.join(GAME, "data", "story", "*.tres"))):
        t = open(path, encoding="utf-8").read()
        ch = re.search(r'^chapter = &"([^"]*)"', t, re.M).group(1)
        title = re.search(r'^title = "((?:[^"\\]|\\.)*)"', t, re.M).group(1)
        body = re.search(r"^body = PackedStringArray\((.*)\)$", t, re.M).group(1)
        lines = [s.replace('\\"', '"') for s in re.findall(r'"((?:[^"\\]|\\.)*)"', body)]
        w = words(title) + sum(words(s) for s in lines)
        chap.setdefault(ch, [0, 0])
        chap[ch][0] += 1
        chap[ch][1] += w
        note("letter " + os.path.basename(path), title + " / " + " ".join(lines))
    letters_total = table("Company letters, data/story (items = letters)",
        [(k, v[0], v[1]) for k, v in chap.items()], "Letters total")
    grand += letters_total

    # Other text sources.
    other = []
    stub = file_strings("game/systems/letters.gd",
        lambda t: [balanced(t, m.end() - 1) for m in re.finditer(r"_letter\(", t)], "stub letters")
    other.append(("Stub letters (systems/letters.gd: welcome, receipts, notices)", 6, stub))
    ep = file_strings("game/ui/epilogue.gd", lambda t: [func_body(t, "letter_text")], "epilogue letters")
    other.append(("Ending letters (ui/epilogue.gd letter_text)", 5, ep))
    res = file_strings("game/systems/endings.gd",
        lambda t: [const_block(t, "TITLES"), func_body(t, "results")], "endings card")
    other.append(("Ending titles and results card (systems/endings.gd)", 5, res))

    toasts, caps = toasts_and_captions()
    for r, w in sorted(toasts.items(), key=lambda kv: -kv[1]):
        other.append(("Toasts: " + r, len(details.get("toast " + r, [])), w))
    for r, w in sorted(caps.items(), key=lambda kv: -kv[1]):
        other.append(("Cinematic captions: " + r, len(details.get("caption " + r, [])), w))

    obj = file_strings("game/systems/objective.gd",
        lambda t: [balanced(t, m.end() - 1) for m in re.finditer(r"_o\(", t)] + [const_block(t, "EXPLAIN")],
        "objective card")
    other.append(("Objective card and explainers (systems/objective.gd)", len(details.get("objective card", [])), obj))
    onb = file_strings("game/systems/onboarding.gd", lambda t: [const_block(t, "TIPS")], "onboarding tips")
    other.append(("Onboarding tips (systems/onboarding.gd)", len(details.get("onboarding tips", [])), onb))
    spk = file_strings("game/systems/spike_tips.gd", lambda t: [t], "spike tips")
    other.append(("Spike's tips (systems/spike_tips.gd)", len(details.get("spike tips", [])), spk))
    a3 = file_strings("game/world/act3_world.gd",
        lambda t: [func_body(t, "offer"), func_body(t, "act"), func_body(t, "_raid"), func_body(t, "_on_spotted")],
        "act3 prompts")
    other.append(("Rescue-path site prompts (world/act3_world.gd)", len(details.get("act3 prompts", [])), a3))
    bw = file_strings("game/systems/story_wording.gd",
        lambda t: [const_block(t, "BOARD_TEMPLATES"), const_block(t, "PROCESSED_LABELS")], "board wording")
    other.append(("Request board and Pony Book wording (systems/story_wording.gd)", len(details.get("board wording", [])), bw))

    grand += table("Everything else a player reads (items = strings, approximate)", other, "Other total")

    print("\n### Grand total\n")
    print("| Source | Words |")
    print("|---|---:|")
    print("| Conversations | %d |" % conv_total)
    print("| Company letters | %d |" % letters_total)
    print("| Everything else | %d |" % (grand - conv_total - letters_total))
    print("| **All player-visible text** | **%d** |" % grand)

    print("\n### Longest talk-box runs with no choice in between (top 12)\n")
    print("| Conversation | Source | Run (boxes) | Longest full path (boxes) | Nodes |")
    print("|---|---|---:|---:|---:|")
    for run, full, cid, f, n in sorted(runs, key=lambda r: (-r[0], -r[1]))[:12]:
        print("| %s | %s | %d | %d | %d |" % (cid, f, run, full, n))
    walls = [r for r in runs if r[1] > 3]
    print("\nConversations longer than 3 boxes on their longest path: %d of %d" % (len(walls), len(runs)))

    if DETAIL:
        print("\n### Detail\n")
        for g in sorted(details):
            print("== " + g)
            for s in details[g]:
                print("   " + s)


if __name__ == "__main__":
    main()
