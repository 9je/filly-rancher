#!/usr/bin/env python3
"""Builds the core-loop overnight review page (playtest/2026-12-15/review/) from a section list.

Images are copied as 1600 px JPEGs, clips as H.264 MP4s. Run: python3 tools/review_page.py
"""
import html
import json
import os
import shutil
import subprocess
import sys

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "playtest", "2026-12-15")
OUT = os.path.join(SRC, "review")


def media(rel: str) -> str:
    """Copies one render into the page folder; returns its served name."""
    src = os.path.join(SRC, rel)
    name = rel.replace("/", "_")
    if rel.endswith(".mp4"):
        dst = os.path.join(OUT, name)
        if not os.path.exists(dst):
            shutil.copy(src, dst)
        return name
    name = os.path.splitext(name)[0] + ".jpg"
    dst = os.path.join(OUT, name)
    if not os.path.exists(dst) or os.path.getmtime(dst) < os.path.getmtime(src):
        im = Image.open(src).convert("RGB")
        if im.width > 1600:
            im = im.resize((1600, round(im.height * 1600 / im.width)))
        im.save(dst, quality=84)
    return name


def esc(s: str) -> str:
    return html.escape(s, quote=True)


def fig(rel: str, cap: str) -> str:
    n = media(rel)
    if n.endswith(".mp4"):
        return ('<figure><video src="%s" controls loop muted playsinline preload="metadata"></video>'
                '<figcaption>%s</figcaption></figure>' % (esc(n), esc(cap)))
    return ('<figure><img src="%s" alt="%s" loading="lazy"><figcaption>%s</figcaption></figure>'
            % (esc(n), esc(cap), esc(cap)))


def pair(before: str, after: str, cap: str) -> str:
    b, a = media(before), media(after)
    return ('<figure class="ba"><div class="ba-box"><img src="%s" alt="after"><div class="ba-top">'
            '<img src="%s" alt="before"></div><span class="tag l">before</span><span class="tag r">'
            'now</span><input type="range" min="0" max="100" value="50" aria-label="before and after">'
            '</div><figcaption>%s</figcaption></figure>' % (esc(a), esc(b), esc(cap)))


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    spec = json.load(open(os.path.join(SRC, "review_spec.json")))
    parts = []
    for sec in spec["sections"]:
        body = []
        for item in sec.get("items", []):
            if "before" in item:
                body.append(pair(item["before"], item["after"], item["cap"]))
            else:
                body.append(fig(item["src"], item["cap"]))
        pts = "".join("<li>%s</li>" % esc(p) for p in sec.get("points", []))
        parts.append('<section id="%s"><h2>%s</h2>%s<div class="grid %s">%s</div></section>' % (
            esc(sec["id"]), esc(sec["title"]), ("<ul>%s</ul>" % pts) if pts else "",
            esc(sec.get("layout", "two")), "".join(body)))
    nav = "".join('<a href="#%s">%s</a>' % (esc(s["id"]), esc(s["nav"])) for s in spec["sections"])
    hero = media(spec["hero"])
    page = open(os.path.join(ROOT, "tools", "review_page.html")).read()
    page = (page.replace("{{TITLE}}", esc(spec["title"])).replace("{{LEDE}}", esc(spec["lede"]))
            .replace("{{HERO}}", esc(hero)).replace("{{NAV}}", nav)
            .replace("{{ASK}}", "".join("<li>%s</li>" % esc(a) for a in spec["ask"]))
            .replace("{{SECTIONS}}", "".join(parts)))
    open(os.path.join(OUT, "index.html"), "w").write(page)
    print("REVIEW_PAGE", OUT, len(os.listdir(OUT)), "files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
