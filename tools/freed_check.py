#!/usr/bin/env python3
"""Blocks the code that kills only the SHIPPED game: using a node after something else freed it.

A release build of Godot 4.7.2 has no freed-object checks: a method call, a property read or an `as`
cast on a freed object reads dead memory, where the editor build prints an error and goes on, and `is` on one
never comes back: the game hangs. So does it die of a freed object put into a typed array, looked for in one, or
returned from a function with a typed return. (`== null`, `!= null`, is_instance_valid() and a typed assignment ARE
safe on one, in both builds. Measured on the release template, 2027-01-01.)
It took the game down on 2026-12-07 (a cast) and 2026-12-24 (ranch.kept_stories after the welcome).

  late-check   `x = something as Node3D` and only then is_instance_valid(x): the cast already read it.
               Write  Alive.or_null(something) as Node3D
  loop         a stored list or table of nodes walked, and its entries used, with no is_instance_valid().
               Lists whose nodes nobody else can free are named in tools/freed_check_allow.txt.
  is-first     `x is T and is_instance_valid(x)`: asked what it is before whether it is.
  late-loop    `for n: T in [a, b]:` with the is_instance_valid(n) inside: a list written out there is made an
               Array[T] first, and that reads each one. Write  for n: Variant in [a, b]:

usage: freed_check.py [file.gd ...]     (no files: the whole game). Exit 1 if anything is found.
It does not see: a single stored node used unguarded, or one used after an `await`.
"""
import glob, os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# Engine and game node classes: what a list may hold that can be freed under it.
NODE = re.compile(r"(Node|Node3D|Npc|Pony|StageActor|VisitSet|Building|Pen|RegionFence|CollectorPatrol|Control|Button|"
    r"CanvasItem|CharacterBody3D|\w*Light3D|\w*Body3D|Area3D|\w*Player(2D|3D)?|\w*Particles3D|\w*Instance3D|Label3?D?|"
    r"Sprite3D|TextureRect|CollisionShape3D|Camera3D|PonyActing)$")
SAFE = r"(?:is_instance_valid\(%s\b|Alive\.or_null\(%s\b)"


def allowed():
    out = set()
    with open(os.path.join(ROOT, "tools", "freed_check_allow.txt")) as f:
        for l in f:
            l = l.split("#")[0].strip()
            if l:
                out.add(l)
    return out


def check(path, rel, allow, used):
    lines = open(path, encoding="utf-8").read().split("\n")
    code = [re.sub(r"(^|\s)#.*$", "", l) for l in lines]
    found = []
    # late-check
    for i, l in enumerate(code):
        m = re.match(r"\s*(?:var )?(\w+)\s*(?::\s*\w+\s*)?:?=\s*(.+?) as (\w+)\s*(?:if .*)?$", l)
        if not m or not NODE.match(m[3]):
            continue
        v, src = m[1], m[2]
        if v.startswith("_"):
            continue  # a member set here and checked where it is used, later
        if re.search(r"Alive\.or_null|load\(|instantiate\(|\.new\(|get_node|find_child|get_child\(|get_parent\(|duplicate\(|is_instance_valid", l):
            continue
        base = re.sub(r"[^\w].*$", "", src.strip("("))
        if re.search(r"is_instance_valid\(%s\)" % re.escape(src.strip()), "\n".join(code[max(0, i - 4):i])):
            continue
        for x in code[i:i + 6]:
            if re.search(r"is_instance_valid\(%s\)" % v, x):
                found.append((i + 1, "late-check", "%s is cast before it is checked" % v))
                break
    for i, l in enumerate(code):
        for m in re.finditer(r"(?<![\w.])(\w+(?:\.\w+|\[[^\[\]]+\])*) is (?:not )?[A-Z]\w*", l):
            x = re.escape(m[1])
            at = re.search(r"is_instance_valid\(%s\)" % x, l)
            if at and at.start() > m.start() and not re.search(r"(?<!\w)%s (?:!=|==) null" % x, l[:m.start()]):
                found.append((i + 1, "is-first", "%s is asked what it is before whether it is there" % m[1]))
        m = re.match(r"^(\t*)for (\w+): *(\w+) in \[.*\]:\s*(.*)$", l)
        if m and NODE.match(m[3]) and not re.search(r"\] *\+|\+ *\[", l):
            body = [m[4]]
            for x in code[i + 1:]:
                if x.strip() and len(x) - len(x.lstrip("\t")) <= len(m[1]):
                    break
                body.append(x)
            if re.search(r"is_instance_valid\(%s\)" % m[2], "\n".join(body)):
                found.append((i + 1, "late-loop", "the list is read as %s before %s is checked" % (m[3], m[2])))
    # loops
    members = {}
    for l in code:
        m = re.match(r"(?:static )?var (\w+)\s*(?::\s*([\w\[\], ]+?))?\s*:?=\s*(.*)$", l)
        if m:
            members[m[1]] = (m[2] or "")
    for i, l in enumerate(code):
        m = re.match(r"^(\t*)for (\w+)(?:: *(\w+))? in (\w+)((?:\.(?:values|duplicate)\(\))*):\s*(.*)$", l)
        if m:
            v, vt, c, rest = m[2], m[3] or "", m[4], m[6]
            if c not in members:
                continue
            t = members[c]
            inner = re.match(r"(?:Array|Dictionary)\[(?:\w+, *)?(\w+)\]", t)
            kind = inner[1] if inner else vt
            if kind and not NODE.match(kind):
                continue
            if not kind and not re.search(r"Array|Dictionary|^$", t):
                continue
            body = [rest]
            for x in code[i + 1:i + 30]:
                if x.strip() and len(x) - len(x.lstrip("\t")) <= len(m[1]):
                    break
                body.append(x)
            b = "\n".join(body)
            if not kind and not re.search(r"\b%s as \w|\b%s\.(global_position|queue_free|visible|call|get|position|rotation)\b" % (v, v), b):
                continue
            # A line that checks before it uses is fine as it stands (`x.y if is_instance_valid(x) else z`).
            b = "\n".join(x for x in body if x is rest or not re.search(SAFE % (v, v) + r"[^:]* else ", x))
            use = re.search(r"\b%s\.\w|\(%s as " % (v, v), b)
            if not use or re.search(SAFE % (v, v), b[:use.start()]):
                continue
            if re.search(r"\b%s == null|\b%s != null" % (v, v), b[:use.start()]):
                continue
        else:
            m = re.search(r"\b(_?\w+)\.(?:any|all|map|filter|reduce)\(func\((\w+)(?:: *(\w+))?[^)]*\)[^:]*:(.*)$", l)
            if not m or m[1] not in members:
                continue
            c, v, b = m[1], m[2], m[4]
            inner = re.match(r"Array\[(\w+)\]", members[c])
            if not NODE.match(inner[1] if inner else (m[3] or "")):
                continue
            if not re.search(r"\b%s\." % v, b) or re.search(SAFE % (v, v) + r"|\b%s != null" % v, b):
                continue
        key = "%s %s" % (rel, c)
        if key in allow:
            used.add(key)
            continue
        found.append((i + 1, "loop", "%s is walked with no is_instance_valid(%s)" % (c, v)))
    return found


def main():
    allow, used, bad = allowed(), set(), 0
    files = sys.argv[1:] or sorted(glob.glob(os.path.join(ROOT, "game", "**", "*.gd"), recursive=True) + glob.glob(os.path.join(ROOT, "tools", "gate", "*.gd")))
    for p in files:
        rel = os.path.relpath(p, os.path.join(ROOT, "game"))
        if not sys.argv[1:] and re.match(r"(test|test_input|addons|scenes/test)/", rel):
            continue
        for n, rule, why in check(p, rel, allow, used):
            bad += 1
            print("FREED_RISK game/%s:%d %s: %s" % (rel, n, rule, why))
    if not sys.argv[1:]:
        for k in sorted(allow - used):
            bad += 1
            print("FREED_RISK allow-list entry no longer needed: %s" % k)
    if not bad:
        print("FREED_OK")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
