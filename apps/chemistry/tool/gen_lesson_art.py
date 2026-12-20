"""生成每课学习页配图（C-IN-24，视觉 v2 §4）。原创扁平矢量，无文字、无外链（0003/0012）。
用法：在 apps/chemistry 下运行 python3 -I tool/gen_lesson_art.py。"""
import os

T, L, Y, O, W, B, G, D = '#2FB5A0', '#7ED8C8', '#FFC83D', '#EC6A16', '#FFFFFF', '#5B8DEF', '#8FA3B8', '#4A5568'


def flask(x, y, c=L, s=1.0):
    return (f'<g transform="translate({x} {y}) scale({s})"><rect x="-6" y="0" width="12" height="5" rx="2.5" fill="{T}"/>'
            f'<path d="M-4 5h8v14l12 22a5 5 0 0 1-4.5 7h-23a5 5 0 0 1-4.5-7l12-22z" fill="{W}" fill-opacity=".92"/>'
            f'<path d="M-9 34h18l7 13a3 3 0 0 1-2.7 4h-26.6a3 3 0 0 1-2.7-4z" fill="{c}"/></g>')


def tube(x, y, c=L):
    return (f'<g transform="translate({x} {y})"><rect x="-6" y="0" width="12" height="40" rx="6" fill="{W}" fill-opacity=".92"/>'
            f'<rect x="-6" y="18" width="12" height="22" rx="6" fill="{c}"/></g>')


def flame(x, y, s=1.0):
    return (f'<g transform="translate({x} {y}) scale({s})"><path d="M0 0c8 9 12 15 12 22a12 12 0 0 1-24 0c0-5 3-8 5-11 1 3 3 4 4 4 0-5-1-9 3-15z" fill="{O}"/>'
            f'<path d="M0 12c4 5 6 8 6 12a6 6 0 0 1-12 0c0-4 3-7 6-12z" fill="{Y}"/></g>')


def drop(x, y, c=B, s=1.0):
    return f'<path transform="translate({x} {y}) scale({s})" d="M0 0c7 9 11 15 11 21a11 11 0 0 1-22 0c0-6 4-12 11-21z" fill="{c}"/>'


def dot(x, y, r, c):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'


def ring(x, y, r, c, w=3):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{c}" stroke-width="{w}"/>'


def atom(x, y, s=1.0):
    return (f'<g transform="translate({x} {y}) scale({s})"><ellipse rx="26" ry="10" fill="none" stroke="{T}" stroke-width="3"/>'
            f'<ellipse rx="26" ry="10" fill="none" stroke="{L}" stroke-width="3" transform="rotate(60)"/>'
            f'<ellipse rx="26" ry="10" fill="none" stroke="{L}" stroke-width="3" transform="rotate(120)"/>'
            f'<circle r="6" fill="{Y}"/></g>')


def cloud(x, y, c=W, s=1.0):
    return (f'<g transform="translate({x} {y}) scale({s})" fill="{c}"><circle cx="-12" cy="4" r="10"/><circle cx="2" cy="-3" r="13"/>'
            f'<circle cx="16" cy="5" r="9"/><rect x="-22" y="4" width="48" height="10" rx="5"/></g>')


def bar(x, y, w, h, c, r=4):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>'


def line(x1, y1, x2, y2, c, w=3):
    return f'<path d="M{x1} {y1}L{x2} {y2}" stroke="{c}" stroke-width="{w}" stroke-linecap="round"/>'


def candle(x, y):
    return bar(x - 7, y, 14, 34, W, 3) + bar(x - 7, y, 14, 8, Y, 3) + flame(x, y - 24, 0.8)


def bubbles(x, y):
    return dot(x, y, 4, W) + dot(x + 9, y - 10, 3, W) + dot(x - 6, y - 16, 2.5, W)


def leaf(x, y, c=T):
    return f'<path transform="translate({x} {y})" d="M0 0c0-16 14-26 28-26 0 16-10 28-28 26z" fill="{c}"/>'


def gem(x, y, c=B):
    return (f'<path transform="translate({x} {y})" d="M-14 0l8-10h12l8 10-14 16z" fill="{c}"/>'
            f'<path transform="translate({x} {y})" d="M-6-10l-2 10 8 16 8-16-2-10z" fill="{W}" fill-opacity=".35"/>')


def balance(x, y):
    return (bar(x - 2, y, 4, 40, T, 2) + bar(x - 18, y + 38, 36, 6, T) + line(x - 34, y + 6, x + 34, y + 6, T, 4)
            + f'<path d="M{x-44} {y+20}h20a10 10 0 0 1-20 0z" fill="{L}"/><path d="M{x+24} {y+20}h20a10 10 0 0 1-20 0z" fill="{L}"/>'
            + line(x - 34, y + 6, x - 34, y + 20, T, 2) + line(x + 34, y + 6, x + 34, y + 20, T, 2))


def mol(x, y):
    return (line(x - 14, y + 8, x, y - 6, T) + line(x, y - 6, x + 14, y + 8, T)
            + dot(x, y - 6, 9, B) + dot(x - 14, y + 8, 7, W) + dot(x + 14, y + 8, 7, W))


def sun(x, y):
    rays = [(14, 0), (-14, 0), (0, 14), (0, -14), (10, 10), (-10, -10), (10, -10), (-10, 10)]
    return dot(x, y, 10, Y) + ''.join(line(x + dx, y + dy, x + dx * 1.5, y + dy * 1.5, Y, 3) for dx, dy in rays)


def tree(x, y):
    return bar(x - 3, y + 14, 6, 18, '#B07A4A', 2) + dot(x, y + 6, 16, T) + dot(x - 8, y + 12, 9, L)


def house(x, y):
    return bar(x - 18, y, 36, 26, W, 3) + f'<path d="M{x-24} {y}L{x} {y-18}L{x+24} {y}z" fill="{O}"/>' + bar(x - 4, y + 10, 8, 16, T, 2)


def gauge(x, y):
    return ring(x, y, 17, T, 5) + line(x, y, x + 9, y - 8, O, 4) + dot(x, y, 3, O)


MOTIFS = {
    'u01.l1': candle(62, 34) + flame(112, 34, 0.6) + bar(96, 62, 36, 8, W, 4) + drop(104, 50, Y, 0.5) + bubbles(126, 34),
    'u01.l2': flask(54, 20) + tube(100, 22) + flame(100, 62, 0.55) + dot(122, 30, 4, Y),
    'u02.l1': cloud(50, 32) + cloud(104, 50, W, 0.8) + dot(70, 62, 5, T) + dot(85, 70, 4, L) + dot(124, 24, 5, B) + dot(110, 30, 3, L),
    'u02.l2': flask(80, 16, L, 1.1) + bubbles(60, 54) + bubbles(106, 44) + dot(116, 62, 6, B) + dot(128, 62, 6, B),
    'u02.l3': flask(52, 18) + line(66, 32, 112, 32, G, 4) + tube(116, 36) + bubbles(118, 28) + flame(52, 62, 0.5),
    'u02.a1': tube(48, 24) + tube(80, 24, Y) + tube(112, 24, B) + bar(36, 68, 88, 6, T, 3) + bubbles(80, 20),
    'u02.x1': house(50, 42) + cloud(112, 28, W, 0.9) + gauge(110, 64) + dot(70, 24, 4, Y),
    'u03.l1': dot(50, 38, 11, B) + dot(66, 52, 9, L) + dot(86, 36, 11, T) + dot(104, 52, 9, B) + dot(122, 34, 11, L) + dot(92, 62, 7, Y),
    'u03.l2': atom(80, 42, 1.25) + dot(80, 42, 6, O),
    'u03.l3': bar(40, 22, 28, 28, T, 6) + bar(72, 22, 28, 28, L, 6) + bar(104, 22, 28, 28, Y, 6) + bar(40, 54, 28, 22, B, 6) + bar(72, 54, 28, 22, W, 6) + bar(104, 54, 28, 22, O, 6),
    'u03.x2': atom(54, 40, 0.8) + mol(110, 46) + sun(128, 18) + dot(84, 72, 4, Y),
    'u04.l1': drop(60, 14, B, 1.5) + drop(100, 34, L, 1.0) + bar(34, 66, 110, 8, B, 4) + dot(90, 20, 3, W),
    'u04.l2': mol(60, 40) + mol(110, 40) + line(80, 66, 90, 66, B, 4) + drop(80, 58, B, 0.4),
    'u04.l3': bar(38, 24, 36, 22, T, 6) + bar(80, 24, 36, 22, L, 6) + bar(38, 52, 36, 22, Y, 6) + bar(80, 52, 36, 22, B, 6) + dot(126, 38, 7, O),
    'u04.a2': tube(54, 22, B) + tube(94, 22, L) + bar(40, 66, 66, 6, T, 3) + bubbles(54, 20) + bubbles(94, 20) + flame(122, 40, 0.5),
    'u04.x3': drop(60, 18, B, 1.0) + bar(86, 20, 34, 46, W, 6) + bar(90, 46, 26, 20, L, 5) + bar(90, 36, 26, 6, B, 3) + drop(110, 62, B, 0.3) + gauge(36, 62),
    'u05.l1': balance(82, 22) + dot(48, 28, 6, T) + dot(116, 28, 6, T) + dot(116, 18, 4, Y),
    'u05.l2': mol(48, 42) + line(66, 42, 84, 42, T, 4) + line(76, 34, 84, 42, T, 4) + line(76, 50, 84, 42, T, 4) + mol(112, 42) + dot(126, 62, 5, Y),
    'u05.x4': bar(46, 26, 44, 44, W, 10) + bar(52, 44, 32, 20, L, 6) + bubbles(66, 36) + line(90, 40, 120, 40, G, 5) + cloud(126, 28, W, 0.6) + dot(120, 62, 5, Y),
    'u06.l1': gem(50, 40, B) + dot(100, 36, 14, D) + dot(96, 32, 4, '#718096') + bar(120, 56, 20, 6, D, 3) + bar(120, 66, 14, 6, D, 3),
    'u06.l2': dot(48, 42, 8, D) + dot(66, 42, 8, O) + dot(84, 42, 8, D) + dot(102, 42, 8, O) + dot(120, 42, 8, O) + dot(66, 62, 4, W) + dot(102, 62, 4, W),
    'u06.l3': flask(56, 20) + line(70, 34, 110, 34, G, 4) + tube(116, 34, L) + bubbles(56, 56) + bubbles(120, 26) + dot(36, 66, 4, Y),
    'u06.a3': tube(48, 22) + tube(80, 22, L) + flame(112, 40, 0.8) + bar(36, 68, 90, 6, T, 3) + bubbles(48, 18),
    'u06.x5': tree(54, 22) + tree(90, 30) + cloud(120, 24, W, 0.7) + leaf(100, 70) + sun(30, 22),
    'u07.l1': flame(80, 8, 2.0) + bar(52, 66, 56, 8, T, 4),
    'u07.l2': bar(44, 54, 72, 20, D, 6) + bar(56, 42, 44, 16, '#718096', 6) + flame(122, 28, 0.9) + drop(46, 32, D, 0.7) + cloud(100, 24, G, 0.7),
    'u07.a4': candle(52, 34) + bar(36, 70, 32, 6, T, 3) + flask(106, 22, L, 0.9) + flame(132, 56, 0.4) + dot(80, 20, 4, Y),
    'u07.x6': house(46, 38) + flame(96, 22, 0.9) + bar(108, 56, 28, 18, D, 5) + cloud(122, 22, G, 0.6) + line(70, 70, 100, 70, T, 3),
}


def svg(body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 90" width="160" height="90">'
            f'<rect width="160" height="90" rx="16" fill="#E3F6F2"/>{body}</svg>')


if __name__ == '__main__':
    out = os.path.join('assets', 'rj', 'g9a', 'images', 'lessons')
    os.makedirs(out, exist_ok=True)
    for k, v in MOTIFS.items():
        with open(os.path.join(out, f'{k}.svg'), 'w', encoding='utf-8') as f:
            f.write(svg(v))
    print(len(MOTIFS))
