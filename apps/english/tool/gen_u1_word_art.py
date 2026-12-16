#!/usr/bin/env python3
"""生成 Unit 1 每词原创插画（EN-T-253，A4）。纯脚本绘制的简单人物/场景 SVG，原创，不用对方素材。

依据：决定 0052（本期学科自绘占位，PR 中标「占位」）。
用法：python3 apps/english/tool/gen_u1_word_art.py
"""
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "art", "words")
INK = "#2b2118"
SKIN = "#ffd9b3"
FONT = 'font-family="Arial, Helvetica, sans-serif" font-weight="700"'


def svg(body, bg="#fff6e0"):
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">\n'
        f'  <rect x="8" y="8" width="240" height="240" rx="28" fill="{bg}"/>\n'
        '  <ellipse cx="128" cy="230" rx="70" ry="8" fill="#2b2118" opacity="0.12"/>\n'
        f"  {body}\n</svg>\n"
    )


def kid(x, color="#4aa3df", hair="#3b2a1e", girl=False, arm="down", s=1.0, sit=False):
    """小人：头、身体、手臂。arm: down / wave / self / point / up。脚底在 y=230。"""
    top = 230 - 150 * s
    hy = top + 28 * s
    by = hy + 26 * s
    o = []
    pants = "#5b6b8c"
    if sit:
        o.append(f'<rect x="{x-20*s}" y="{by+46*s}" width="{54*s}" height="{14*s}" rx="6" fill="{pants}" stroke="{INK}" stroke-width="3"/>')
    else:
        for dx in (-16, 4):
            o.append(f'<rect x="{x+dx*s}" y="{by+50*s}" width="{12*s}" height="{40*s}" rx="5" fill="{pants}" stroke="{INK}" stroke-width="3"/>')
    if girl:
        o.append(f'<path d="M{x-14*s} {by} H{x+14*s} L{x+26*s} {by+58*s} H{x-26*s} Z" fill="{color}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    else:
        o.append(f'<rect x="{x-22*s}" y="{by}" width="{44*s}" height="{56*s}" rx="12" fill="{color}" stroke="{INK}" stroke-width="3"/>')
    lx, rx_ = x - 22 * s, x + 22 * s
    ay = by + 8 * s
    arms = {
        "down": [(lx, ay, lx - 8 * s, ay + 38 * s), (rx_, ay, rx_ + 8 * s, ay + 38 * s)],
        "wave": [(lx, ay, lx - 8 * s, ay + 38 * s), (rx_, ay, rx_ + 26 * s, ay - 30 * s)],
        "self": [(lx, ay, lx - 8 * s, ay + 38 * s), (rx_, ay, x + 4 * s, ay + 8 * s)],
        "point": [(lx, ay, lx - 8 * s, ay + 38 * s), (rx_, ay, rx_ + 40 * s, ay + 4 * s)],
        "up": [(lx, ay, lx - 22 * s, ay - 26 * s), (rx_, ay, rx_ + 22 * s, ay - 26 * s)],
    }[arm]
    for a, b, c, d in arms:
        o.append(f'<path d="M{a} {b} L{c} {d}" stroke="{INK}" stroke-width="{11*s}" stroke-linecap="round"/>')
        o.append(f'<path d="M{a} {b} L{c} {d}" stroke="{SKIN}" stroke-width="{6*s}" stroke-linecap="round"/>')
    o.append(f'<circle cx="{x}" cy="{hy}" r="{26*s}" fill="{SKIN}" stroke="{INK}" stroke-width="3"/>')
    if girl:
        o.append(f'<path d="M{x-27*s} {hy+4*s} Q{x-30*s} {hy-30*s} {x} {hy-28*s} Q{x+30*s} {hy-30*s} {x+27*s} {hy+4*s} Q{x+20*s} {hy-12*s} {x} {hy-14*s} Q{x-20*s} {hy-12*s} {x-27*s} {hy+4*s} Z" fill="{hair}"/>')
        o.append(f'<circle cx="{x-28*s}" cy="{hy+10*s}" r="{7*s}" fill="{hair}"/><circle cx="{x+28*s}" cy="{hy+10*s}" r="{7*s}" fill="{hair}"/>')
    else:
        o.append(f'<path d="M{x-26*s} {hy-4*s} Q{x-26*s} {hy-30*s} {x} {hy-28*s} Q{x+26*s} {hy-30*s} {x+26*s} {hy-4*s} Q{x} {hy-16*s} {x-26*s} {hy-4*s} Z" fill="{hair}"/>')
    o.append(f'<circle cx="{x-9*s}" cy="{hy+2*s}" r="{3*s}" fill="{INK}"/><circle cx="{x+9*s}" cy="{hy+2*s}" r="{3*s}" fill="{INK}"/>')
    o.append(f'<path d="M{x-8*s} {hy+12*s} Q{x} {hy+20*s} {x+8*s} {hy+12*s}" stroke="{INK}" stroke-width="3" fill="none" stroke-linecap="round"/>')
    return "\n  ".join(o)


def sun(cx, cy, r=26, color="#ffc93c"):
    dirs = [(1, 0), (.707, .707), (0, 1), (-.707, .707), (-1, 0), (-.707, -.707), (0, -1), (.707, -.707)]
    rays = "".join(
        f'<line x1="{cx}" y1="{cy}" x2="{cx + (r + 14) * c:.1f}" y2="{cy + (r + 14) * d:.1f}" stroke="{color}" stroke-width="5" stroke-linecap="round"/>'
        for c, d in dirs
    )
    return f'{rays}<circle cx="{cx}" cy="{cy}" r="{r}" fill="{color}" stroke="{INK}" stroke-width="3"/>'


def moon(cx, cy):
    return (
        f'<path d="M{cx+10} {cy-30} A30 30 0 1 0 {cx+10} {cy+30} A24 24 0 1 1 {cx+10} {cy-30} Z" fill="#ffe27a" stroke="{INK}" stroke-width="3"/>'
        '<path d="M200 50 l3 8 8 3 -8 3 -3 8 -3 -8 -8 -3 8 -3 Z" fill="#ffe27a"/>'
        '<path d="M60 70 l2 6 6 2 -6 2 -2 6 -2 -6 -6 -2 6 -2 Z" fill="#ffe27a"/>'
    )


def bubble(x, y, w, text, size=26):
    return (
        f'<rect x="{x}" y="{y}" width="{w}" height="40" rx="16" fill="#fff" stroke="{INK}" stroke-width="3"/>'
        f'<text x="{x + w / 2}" y="{y + 28}" text-anchor="middle" {FONT} font-size="{size}" fill="#e8552f">{text}</text>'
    )


def ground(color="#9bd37a"):
    return f'<rect x="8" y="214" width="240" height="34" fill="{color}"/><rect x="8" y="214" width="240" height="3" fill="{INK}" opacity="0.25"/>'


def label(x, y, w, text, size=20):
    return (
        f'<rect x="{x}" y="{y}" width="{w}" height="36" rx="8" fill="#fff" stroke="{INK}" stroke-width="3"/>'
        f'<text x="{x + w / 2}" y="{y + 26}" text-anchor="middle" {FONT} font-size="{size}" fill="#e8552f">{text}</text>'
    )


def qmark(x, y, size):
    return f'<text x="{x}" y="{y}" text-anchor="middle" {FONT} font-size="{size}" fill="#e8552f" stroke="{INK}" stroke-width="3">?</text>'


W = {}
W["hello"] = svg(kid(110, arm="wave") + bubble(150, 30, 90, "Hello!", 22))
W["hi"] = svg(kid(110, color="#f28b82", arm="wave") + bubble(160, 30, 70, "Hi!", 24))
W["i"] = svg(kid(120, color="#7ccf7c", arm="self") + bubble(150, 40, 60, "I", 28))
W["am"] = svg(kid(120, color="#7ccf7c", arm="self") + bubble(140, 40, 90, "I am", 24))
W["im"] = svg(kid(120, color="#7ccf7c", arm="self") + bubble(140, 40, 90, "I'm", 24))
W["miss"] = svg(
    kid(110, color="#b48ad8", hair="#6b3f1d", girl=True)
    + f'<circle cx="101" cy="82" r="9" fill="none" stroke="{INK}" stroke-width="3"/>'
    + f'<circle cx="119" cy="82" r="9" fill="none" stroke="{INK}" stroke-width="3"/>'
    + label(150, 120, 80, "Miss")
)
W["what"] = svg(kid(100, color="#ffb347", arm="up") + qmark(190, 130, 110))
W["is"] = svg(
    f'<rect x="40" y="90" width="80" height="80" rx="14" fill="#7ec8e3" stroke="{INK}" stroke-width="4"/>'
    f'<rect x="136" y="90" width="80" height="80" rx="14" fill="#ffd166" stroke="{INK}" stroke-width="4"/>'
    f'<path d="M122 120 h12 M122 140 h12" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    f'<text x="80" y="150" text-anchor="middle" {FONT} font-size="44" fill="{INK}">A</text>'
    f'<text x="176" y="150" text-anchor="middle" {FONT} font-size="44" fill="{INK}">B</text>'
)
W["whats"] = svg(kid(100, color="#ffb347", arm="point") + qmark(200, 110, 90) + label(160, 150, 70, "?", 22))
W["your"] = svg(
    kid(80, color="#4aa3df", arm="point")
    + kid(190, color="#f28b82", girl=True, hair="#6b3f1d", s=0.9)
    + bubble(120, 24, 100, "your", 24)
)
W["name"] = svg(kid(128, color="#4aa3df", s=0.95) + label(98, 140, 60, "Amy", 18))
W["stand-up"] = svg(
    ground() + kid(110, color="#4aa3df", arm="up")
    + f'<path d="M200 190 V120 M200 120 l-12 14 M200 120 l12 14" stroke="{INK}" stroke-width="6" fill="none" stroke-linecap="round"/>'
)
W["sit-down"] = svg(
    ground()
    + f'<rect x="84" y="170" width="92" height="12" rx="4" fill="#c58b4b" stroke="{INK}" stroke-width="3"/>'
    + f'<rect x="88" y="182" width="8" height="32" fill="#c58b4b" stroke="{INK}" stroke-width="3"/>'
    + f'<rect x="164" y="182" width="8" height="32" fill="#c58b4b" stroke="{INK}" stroke-width="3"/>'
    + kid(124, color="#4aa3df", s=0.7, sit=True)
    + f'<path d="M210 90 V150 M210 150 l-12 -14 M210 150 l12 -14" stroke="{INK}" stroke-width="6" fill="none" stroke-linecap="round"/>'
)
W["boy"] = svg(kid(110, color="#4aa3df", arm="wave") + bubble(150, 30, 70, "boy", 24), bg="#e6f3ff")
W["girl"] = svg(kid(110, color="#f28b82", girl=True, hair="#6b3f1d", arm="wave") + bubble(150, 30, 80, "girl", 24), bg="#ffe9ef")
W["and"] = svg(
    kid(76, color="#4aa3df", s=0.85) + kid(180, color="#f28b82", girl=True, hair="#6b3f1d", s=0.85)
    + f'<text x="128" y="130" text-anchor="middle" {FONT} font-size="60" fill="#e8552f" stroke="{INK}" stroke-width="2">+</text>'
)
W["good-morning"] = svg(
    '<rect x="8" y="8" width="240" height="206" rx="28" fill="#bfe6ff"/>' + sun(200, 62) + ground()
    + kid(100, color="#ffb347", arm="wave") + bubble(20, 24, 120, "morning", 22)
)
W["good-afternoon"] = svg(
    '<rect x="8" y="8" width="240" height="206" rx="28" fill="#8fd0ff"/>' + sun(128, 52, 22, "#ffb300") + ground()
    + kid(100, color="#7ccf7c", arm="wave", s=0.9) + bubble(150, 110, 96, "afternoon", 18)
)
W["good-evening"] = svg(
    '<rect x="8" y="8" width="240" height="206" rx="28" fill="#ff9a6b"/>'
    + '<circle cx="190" cy="196" r="30" fill="#ffd166" stroke="#2b2118" stroke-width="3"/>'
    + '<rect x="8" y="204" width="240" height="44" fill="#7a5a8c"/>'
    + kid(90, color="#4aa3df", arm="wave", s=0.9) + bubble(130, 24, 100, "evening", 20)
)
W["mr"] = svg(
    kid(110, color="#6d7b8d", hair=INK)
    + '<path d="M110 116 l-7 10 7 8 7 -8 Z" fill="#e8552f" stroke="#2b2118" stroke-width="2"/>'
    + '<path d="M110 134 l-6 34 6 6 6 -6 Z" fill="#e8552f" stroke="#2b2118" stroke-width="2"/>'
    + label(150, 60, 70, "Mr", 22)
)
W["dad"] = svg(kid(96, color="#6d7b8d", arm="wave") + kid(180, color="#ffb347", s=0.6) + bubble(130, 24, 90, "dad", 24))
W["goodbye"] = svg(
    ground() + kid(100, color="#4aa3df", arm="wave")
    + f'<path d="M150 190 h56 M196 178 l12 12 -12 12" stroke="{INK}" stroke-width="6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
    + bubble(120, 24, 120, "Goodbye!", 20)
)
W["good-night"] = svg(
    '<rect x="8" y="8" width="240" height="240" rx="28" fill="#2f3a6b"/>' + moon(180, 70)
    + '<rect x="40" y="150" width="140" height="56" rx="14" fill="#f4a6b8" stroke="#2b2118" stroke-width="3"/>'
    + f'<circle cx="72" cy="150" r="24" fill="{SKIN}" stroke="#2b2118" stroke-width="3"/>'
    + '<path d="M60 152 q6 6 12 0 M78 152 q6 6 12 0" stroke="#2b2118" stroke-width="3" fill="none" stroke-linecap="round"/>'
    + f'<text x="100" y="120" {FONT} font-size="34" fill="#fff">z z z</text>'
)
W["bye"] = svg(kid(110, color="#f28b82", girl=True, hair="#6b3f1d", arm="wave") + bubble(150, 30, 80, "Bye!", 24))

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, text in W.items():
        with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8") as f:
            f.write(text)
    print(len(W), "svg written")
