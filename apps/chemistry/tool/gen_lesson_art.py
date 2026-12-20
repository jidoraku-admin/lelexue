#!/usr/bin/env python3
"""生成化学每课配图（原创扁平矢量，与单元缩略图同画风；0003/0012）。
用法：在 apps/chemistry 下运行 python3 tool/gen_lesson_art.py"""
import glob
import json
import os
import re

PAL = [("#E3F6F2", "#2FB5A0", "#7ED8C8"), ("#FFF3D6", "#F5A623", "#FFD27A"),
       ("#E8EEFF", "#5B7CFA", "#A9BDFF"), ("#FDE8EE", "#E5577D", "#F7A8BE"),
       ("#EAF7E1", "#6BBF3B", "#B4E28F"), ("#F1E9FF", "#8E5CE6", "#C9AEF5"),
       ("#FFEBDD", "#F2793A", "#FFB98F")]
SHAPES = [
    lambda a, b: f'<path d="M26 14h12v28a8 8 0 0 1-12 0z" fill="#fff" fill-opacity=".9"/><rect x="26" y="30" width="12" height="12" rx="5" fill="{b}"/>',
    lambda a, b: f'<path d="M28 14h8v12l10 18a4 4 0 0 1-4 6H22a4 4 0 0 1-4-6l10-18z" fill="#fff" fill-opacity=".9"/><path d="M22 40h20l4 6a2 2 0 0 1-2 3H20a2 2 0 0 1-2-3z" fill="{b}"/>',
    lambda a, b: f'<circle cx="32" cy="32" r="14" fill="#fff" fill-opacity=".9"/><circle cx="32" cy="32" r="6" fill="{b}"/><circle cx="46" cy="18" r="3" fill="{a}"/>',
    lambda a, b: f'<rect x="16" y="36" width="32" height="10" rx="3" fill="#fff" fill-opacity=".9"/><path d="M32 12c6 8 8 12 0 20-8-8-6-12 0-20z" fill="{b}"/>',
]


def svg(i, j):
    bg, fg, soft = PAL[i % len(PAL)]
    body = SHAPES[j % len(SHAPES)](fg, soft)
    dot = f'<circle cx="{14 + 4 * j}" cy="14" r="2" fill="#FFC83D"/>'
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" '
            f'width="64" height="64"><rect width="64" height="64" rx="16" fill="{bg}"/>'
            f'{body}{dot}</svg>')


os.makedirs("assets/rj/g9a/images/lessons", exist_ok=True)
for f in sorted(glob.glob("assets/rj/g9a/learn/unit*.json")):
    d = json.load(open(f, encoding="utf-8"))
    for j, lesson in enumerate(d["lessons"]):
        short = re.sub(r"^chemistry\.g9\.v1\.", "", lesson["lessonId"])
        with open(f"assets/rj/g9a/images/lessons/{short}.svg", "w") as out:
            out.write(svg(d["unit"] - 1, j))
