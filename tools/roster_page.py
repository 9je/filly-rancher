#!/usr/bin/env python3
"""Builds the encounter roster page (playtest/2026-12-15/roster_page/): every canon pony in the
game, her show self, and her planned encounter. Data: docs/encounter_roster.json (+ the wiki
research in docs/research/pony_canon.json); portraits: playtest/2026-12-15/roster/<id>.png.
Run: python3 tools/roster_page.py
"""
import html
import json
import os
import shutil

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DATA = os.path.join(ROOT, "docs", "encounter_roster.json")
CANON = os.path.join(ROOT, "docs", "research", "pony_canon.json")
PORTRAITS = os.path.join(ROOT, "playtest", "2026-12-15", "roster")
OUT = os.path.join(ROOT, "playtest", "2026-12-15", "roster_page")

TIERS = [
    ("legend", "Legends", "A chase across the valley. Big, rare, one each."),
    ("local", "Locals", "A situation she is in when you find her. Short and silly."),
    ("visitor", "Visitors", "Family and friends from out of town, passing through."),
    ("story", "Story", "Ponies the story keeps for later."),
]


def esc(s):
    return html.escape(str(s), quote=True)


def card(p, canon):
    c = canon.get(p["id"], {})
    traits = ", ".join(c.get("canon_traits", [])[:3])
    src = c.get("url", "")
    who = esc(p.get("who", traits))
    rows = "".join(
        '<div class="row"><span class="k">%s</span><span>%s</span></div>' % (esc(k), esc(p[f]))
        for k, f in (("You find", "find"), ("To win over", "win"), ("The moment", "beat"),
                     ("If it goes wrong", "fail")) if p.get(f))
    meta = []
    if p.get("where"):
        meta.append(esc(p["where"]))
    if p.get("time"):
        meta.append(esc(p["time"]))
    link = ('<a class="src" href="%s" target="_blank" rel="noopener">wiki</a>' % esc(src)) if src else ""
    note = ('<p class="note">%s</p>' % esc(p["note"])) if p.get("note") else ""
    return (
        '<article class="card" data-id="{id}" data-tier="{tier}">'
        '<div class="top"><img src="p/{id}.png" alt="{name}" loading="lazy" width="96" height="96">'
        '<div><h3>{name}</h3><p class="who">{who} {link}</p><p class="meta">{meta}</p></div></div>'
        '<h4>{title}</h4>{rows}{note}'
        '<div class="vote" role="group" aria-label="Your take on {name}">'
        '<button data-v="love">Love it</button><button data-v="change">Change</button>'
        '<button data-v="cut">Cut</button></div></article>'
    ).format(id=esc(p["id"]), tier=esc(p["tier"]), name=esc(p["name"]), who=who, link=link,
             meta=" · ".join(meta), title=esc(p.get("title", "")), rows=rows, note=note)


def main():
    os.makedirs(os.path.join(OUT, "p"), exist_ok=True)
    roster = json.load(open(DATA))
    canon = json.load(open(CANON)) if os.path.exists(CANON) else {}
    sections = []
    nav = []
    for key, label, blurb in TIERS:
        ps = [p for p in roster["ponies"] if p["tier"] == key]
        if not ps:
            continue
        for p in ps:
            src = os.path.join(PORTRAITS, p["id"] + ".png")
            if os.path.exists(src):
                shutil.copy(src, os.path.join(OUT, "p", p["id"] + ".png"))
        nav.append('<a href="#%s">%s <b>%d</b></a>' % (key, esc(label), len(ps)))
        sections.append('<section id="%s"><h2>%s</h2><p class="blurb">%s</p><div class="cards">%s</div></section>'
                        % (key, esc(label), esc(blurb), "".join(card(p, canon) for p in ps)))
    page = open(os.path.join(ROOT, "tools", "roster_page.html")).read()
    page = (page.replace("{{TITLE}}", esc(roster["title"])).replace("{{LEDE}}", esc(roster["lede"]))
            .replace("{{RULES}}", "".join("<li>%s</li>" % esc(r) for r in roster["rules"]))
            .replace("{{NAV}}", "".join(nav)).replace("{{SECTIONS}}", "".join(sections))
            .replace("{{COUNT}}", str(len(roster["ponies"]))))
    open(os.path.join(OUT, "index.html"), "w").write(page)
    print("ROSTER_PAGE", OUT, len(roster["ponies"]))


if __name__ == "__main__":
    main()
