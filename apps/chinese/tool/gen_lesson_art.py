#!/usr/bin/env python3
"""CH-71：生成每课学习页配图（扁平矢量 SVG，原创，不搬课本插图 0003/0012）。
用法：在 apps/chinese 下运行 python3 tool/gen_lesson_art.py"""
import os

OUT = 'assets/tongbian/g3a/lesson'
BG = {1: '#FDE8E3', 2: '#FFF1D6', 3: '#E6F3FF', 4: '#EFE8FF',
      5: '#E3F6EA', 6: '#DDF1F7', 7: '#FCEBD9', 8: '#EEF0F6'}


def sun(x=170, y=24, r=11):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="#FFC83D"/>'


def tree(x, y, s=1):
    return (f'<rect x="{x-3*s}" y="{y}" width="{6*s}" height="{22*s}" rx="2" fill="#B5703A"/>'
            f'<circle cx="{x}" cy="{y-4*s}" r="{18*s}" fill="#4FB477"/>'
            f'<circle cx="{x-9*s}" cy="{y+2*s}" r="{11*s}" fill="#6CC68E"/>')


def ground(c='#8FD19E'):
    return f'<rect y="92" width="200" height="28" fill="{c}"/>'


def cloud(x, y, c='#fff'):
    return (f'<g fill="{c}"><circle cx="{x}" cy="{y}" r="11"/><circle cx="{x+13}" cy="{y-5}" r="13"/>'
            f'<circle cx="{x+27}" cy="{y}" r="10"/><rect x="{x-9}" y="{y}" width="46" height="10" rx="5"/></g>')


def rain(x, y, n=5):
    return ''.join(f'<rect x="{x+i*12}" y="{y+(i%2)*8}" width="3" height="12" rx="1.5" fill="#4B8BE8"/>' for i in range(n))


def house(x, y, w=50, c='#EB5E3B', r='#D9434E'):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{w*0.7}" rx="3" fill="{c}"/>'
            f'<path d="M{x-6} {y+2} L{x+w/2} {y-w*0.4} L{x+w+6} {y+2} Z" fill="{r}"/>'
            f'<rect x="{x+w/2-6}" y="{y+w*0.7-20}" width="12" height="20" fill="#FFF3D6"/>')


def leaf(x, y, c='#F5A623', s=1):
    return f'<path d="M{x} {y} q{14*s} {-18*s} {28*s} 0 q{-14*s} {18*s} {-28*s} 0 Z" fill="{c}"/>'


def book(x, y, w=80, h=50, c='#EB5E3B'):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="5" fill="{c}"/>'
            f'<rect x="{x+5}" y="{y+5}" width="{w/2-7}" height="{h-10}" rx="3" fill="#FFF8EA"/>'
            f'<rect x="{x+w/2+2}" y="{y+5}" width="{w/2-7}" height="{h-10}" rx="3" fill="#FFF8EA"/>')


def mount(x, w, h, c):
    return f'<path d="M{x} 92 L{x+w/2} {92-h} L{x+w} 92 Z" fill="{c}"/>'


SCROLL = ('<rect x="60" y="30" width="80" height="56" rx="4" fill="#FFF3D6"/>'
          '<rect x="54" y="26" width="8" height="64" rx="4" fill="#B5703A"/>'
          '<rect x="138" y="26" width="8" height="64" rx="4" fill="#B5703A"/>'
          '<path d="M70 74 L86 52 L98 68 L110 56 L128 74 Z" fill="#6CC68E"/>'
          '<circle cx="116" cy="44" r="6" fill="#EB5E3B"/>')
SEA = ('<rect y="70" width="200" height="50" fill="#4FA3E0"/>'
       '<path d="M0 78 q12 -8 24 0 t24 0 t24 0 t24 0 t24 0 t24 0 t24 0 t24 0 v6 h-192 Z" fill="#7CC1F0"/>')


def fish(x, y, c='#FF8A3D'):
    return (f'<ellipse cx="{x}" cy="{y}" rx="12" ry="7" fill="{c}"/><path d="M{x+10} {y} l11 -7 v14 Z" fill="{c}"/>'
            f'<circle cx="{x-6}" cy="{y-2}" r="1.8" fill="#1F2A44"/>')


def pine(x, y, s=1):
    return (f'<rect x="{x-2}" y="{y+22*s}" width="4" height="10" fill="#8A5A2B"/>'
            f'<path d="M{x} {y-14*s} L{x-14*s} {y+6*s} H{x+14*s} Z M{x} {y-2*s} L{x-17*s} {y+20*s} H{x+17*s} Z" fill="#2E8B57"/>')


def boat(x, y):
    return (f'<path d="M{x} {y} h60 l-9 14 h-42 Z" fill="#B5703A"/><rect x="{x+28}" y="{y-26}" width="3" height="26" fill="#8A5A2B"/>'
            f'<path d="M{x+31} {y-26} l18 18 h-18 Z" fill="#FFF8EA"/>')


def bird(x, y, c='#2D86EE'):
    return (f'<ellipse cx="{x}" cy="{y}" rx="14" ry="9" fill="{c}"/><circle cx="{x-12}" cy="{y-6}" r="7" fill="{c}"/>'
            f'<path d="M{x-18} {y-6} l-14 3 l14 3 Z" fill="#FF8A3D"/><circle cx="{x-13}" cy="{y-7}" r="1.6" fill="#fff"/>'
            f'<path d="M{x+12} {y} l12 6 l-12 -2 Z" fill="#1F5FD8"/>')


def stars():
    return ''.join(
        f'<path d="M{x} {y-5} l1.6 3.6 l3.9 .4 l-3 2.6 l.9 3.8 l-3.4 -2 l-3.4 2 l.9 -3.8 l-3 -2.6 l3.9 -.4 Z" fill="#FFC83D"/>'
        for x, y in [(30, 26), (170, 30), (150, 14), (46, 60)])


def flowers():
    return ''.join(
        f'<rect x="{x}" y="72" width="3" height="22" fill="#2E8B57"/><circle cx="{x+1.5}" cy="68" r="8" fill="{c}"/>'
        f'<circle cx="{x+1.5}" cy="68" r="3" fill="#FFC83D"/>'
        for x, c in [(90, '#F36B8E'), (120, '#B26CF0'), (150, '#FF8A3D')])


def waves(cols):
    return ''.join(
        f'<path d="M20 {30+i*16} q20 -14 40 0 t40 0 t40 0" fill="none" stroke="{c}" stroke-width="5" stroke-linecap="round"/>'
        for i, c in enumerate(cols))


def sound_arcs():
    return ''.join(
        f'<path d="M{110+i*18} {40-i*6} q{8+i*4} {20+i*6} 0 {40+i*12}" fill="none" stroke="#EB5E3B" stroke-width="4" stroke-linecap="round"/>'
        for i in range(3))


def grass_flowers():
    return ''.join(
        f'<rect x="{x}" y="{y}" width="2.5" height="{104-y}" fill="#2E8B57"/><circle cx="{x+1}" cy="{y}" r="7" fill="#FFC83D"/>'
        for x, y in [(50, 70), (80, 60), (110, 72), (140, 62), (165, 74)])


def night_city():
    s = '<rect width="200" height="120" fill="#2B3A67"/><circle cx="160" cy="26" r="12" fill="#FFF3C4"/><rect y="96" width="200" height="24" fill="#3B5BA5"/>'
    for x, w, h in [(20, 24, 50), (50, 20, 70), (76, 26, 44), (108, 22, 62), (136, 24, 40)]:
        s += f'<rect x="{x}" y="{96-h}" width="{w}" height="{h}" fill="#4B6CB7"/>'
        s += ''.join(f'<rect x="{x+3}" y="{96-h+6+k*12}" width="4" height="5" fill="#FFC83D"/>' for k in range(int(h / 12) - 1))
    return s


def steam():
    return ''.join(
        f'<path d="M{x} 44 q-8 -10 0 -20 q8 -10 0 -20" fill="none" stroke="#C9D2E6" stroke-width="4" stroke-linecap="round"/>'
        for x in (84, 100, 116))


M = {
    'u1-l1': lambda: sun() + tree(70, 52, 1.6) + house(120, 60, 44) + ground(),
    'u1-l2': lambda: cloud(40, 28, '#DCE7F7') + rain(36, 44, 4) + ground() + flowers(),
    'u1-l3': lambda: book(60, 60, 80, 40) + '<rect x="78" y="14" width="44" height="38" rx="12" fill="#fff"/><path d="M92 52 l-6 12 l16 -12 Z" fill="#fff"/><path d="M92 28 q0 -8 8 -8 q8 0 8 7 q0 5 -8 9 v4" fill="none" stroke="#EB5E3B" stroke-width="4" stroke-linecap="round"/><circle cx="100" cy="46" r="2.5" fill="#EB5E3B"/>',
    'u2-l4': lambda: sun(160, 24) + mount(20, 100, 50, '#6CC68E') + SCROLL,
    'u2-l5': lambda: '<rect y="84" width="200" height="36" fill="#B8BDC9"/>' + leaf(86, 60, '#FFC83D', 2.2) + leaf(30, 98, '#F5A623', 1.2) + leaf(140, 100, '#FFC83D', 1.1) + '<rect x="98" y="62" width="3" height="26" fill="#B5703A"/>',
    'u2-l6': lambda: cloud(60, 30, '#C8D3E6') + cloud(110, 40, '#DCE4F2') + rain(50, 56, 8) + leaf(40, 100, '#F5A623') + leaf(120, 104, '#EB5E3B') + leaf(160, 98, '#FFC83D'),
    'u2-l7': lambda: leaf(40, 86, '#F5A623', 1.6) + sound_arcs() + '<circle cx="104" cy="60" r="8" fill="#EB5E3B"/>',
    'u3-l8': lambda: ground() + '<rect x="60" y="50" width="80" height="44" fill="#C98F5A"/><path d="M52 52 L100 18 L148 52 Z" fill="#8A5A2B"/><rect x="92" y="66" width="16" height="28" fill="#FFF3D6"/><rect x="146" y="40" width="5" height="54" fill="#B5703A" transform="rotate(18 148 94)"/><rect x="46" y="40" width="5" height="54" fill="#B5703A" transform="rotate(-18 48 94)"/>',
    'u3-l9': lambda: ground('#CDE9A9') + '<ellipse cx="100" cy="76" rx="40" ry="26" fill="#4FB477"/><path d="M70 72 q30 -22 60 0" fill="#6CC68E"/><circle cx="148" cy="70" r="11" fill="#9BD18A"/><circle cx="152" cy="68" r="2" fill="#1F2A44"/><rect x="70" y="94" width="12" height="8" rx="3" fill="#9BD18A"/><rect x="118" y="94" width="12" height="8" rx="3" fill="#9BD18A"/>',
    'u3-l10': lambda: ground() + '<ellipse cx="80" cy="76" rx="26" ry="16" fill="#D9A066"/><circle cx="108" cy="62" r="14" fill="#D9A066"/><ellipse cx="118" cy="52" rx="5" ry="10" fill="#8A5A2B"/><circle cx="111" cy="60" r="2" fill="#1F2A44"/><rect x="132" y="12" width="46" height="26" rx="10" fill="#fff"/><circle cx="146" cy="25" r="3" fill="#EB5E3B"/><circle cx="155" cy="25" r="3" fill="#EB5E3B"/><circle cx="164" cy="25" r="3" fill="#EB5E3B"/>',
    'u4-l11': lambda: '<circle cx="100" cy="82" r="22" fill="#F0A93A"/><circle cx="100" cy="46" r="14" fill="#F0A93A"/><rect x="97" y="22" width="6" height="10" fill="#8A5A2B"/><path d="M103 24 q16 -12 24 2" fill="none" stroke="#2E8B57" stroke-width="3"/>' + stars(),
    'u4-l12': lambda: ground('#CDE9A9') + '<ellipse cx="100" cy="68" rx="48" ry="26" fill="#fff"/><circle cx="84" cy="64" r="9" fill="#3A3F52"/><circle cx="118" cy="74" r="10" fill="#3A3F52"/><rect x="62" y="86" width="9" height="14" fill="#fff"/><rect x="128" y="86" width="9" height="14" fill="#fff"/><circle cx="150" cy="56" r="13" fill="#fff"/><circle cx="154" cy="54" r="2" fill="#1F2A44"/><circle cx="100" cy="72" r="5" fill="#EB5E3B"/>',
    'u4-l13': lambda: ground('#F5E3C0') + '<path d="M50 94 L130 94 L130 60 Z" fill="#FFC83D"/><circle cx="108" cy="84" r="4" fill="#F0A93A"/><circle cx="90" cy="88" r="3" fill="#F0A93A"/><ellipse cx="156" cy="86" rx="14" ry="9" fill="#B9B9C6"/><circle cx="168" cy="80" r="5" fill="#B9B9C6"/><circle cx="165" cy="76" r="5" fill="#F7B6C8"/>',
    'u5-l14': lambda: SEA + boat(40, 70) + bird(140, 48),
    'u5-l15': lambda: ground('#9BD18A') + sun(30, 24) + grass_flowers(),
    'u6-l16': lambda: sun(160, 22) + SEA + '<path d="M50 84 q30 -34 60 0 Z" fill="#E8D08A"/><path d="M62 70 q8 -20 22 -4" fill="#4FB477"/>' + fish(40, 104) + fish(150, 100, '#FFC83D'),
    'u6-l17': lambda: SEA + house(30, 40, 36, '#F5E0B8', '#EB5E3B') + house(80, 36, 40, '#E3F0FF', '#2D86EE') + boat(130, 76) + sun(170, 20),
    'u6-l18': lambda: mount(10, 120, 50, '#9BD18A') + ground('#4FB477') + pine(40, 60, 1.2) + pine(80, 56, 1.5) + pine(125, 62, 1.2) + pine(160, 58, 1.3) + sun(168, 22),
    'u6-l19': night_city,
    'u7-l20': lambda: '<circle cx="150" cy="30" r="14" fill="#FFF3C4"/>' + SCROLL + '<rect y="100" width="200" height="20" fill="#C9D8EE"/>',
    'u7-l21': lambda: waves(['#9BB8E8', '#6CC68E', '#F5A623']) + bird(150, 88),
    'u7-l22': lambda: book(40, 36, 120, 64, '#2D86EE') + stars(),
    'u8-l23': lambda: ground('#D9C9A8') + '<path d="M64 36 h72 l-8 62 h-56 Z" fill="#8F7358"/><rect x="58" y="30" width="84" height="10" rx="5" fill="#A88B6A"/><path d="M70 50 h60" stroke="#7BC4F0" stroke-width="10"/><circle cx="168" cy="86" r="9" fill="#9AA0AD"/>',
    'u8-l24': lambda: '<path d="M20 100 h40 v-18 h40 v-18 h40 v-18 h40 V100 Z" fill="#B7C0D6"/><rect x="156" y="20" width="3" height="28" fill="#8A5A2B"/><path d="M159 20 l22 8 l-22 8 Z" fill="#EB5E3B"/>' + stars(),
    'u8-l25': lambda: '<rect x="30" y="76" width="140" height="14" rx="4" fill="#C9D2E6"/><rect x="40" y="90" width="6" height="22" fill="#9AA0AD"/><rect x="154" y="90" width="6" height="22" fill="#9AA0AD"/><rect x="96" y="14" width="8" height="30" fill="#9AA0AD"/><ellipse cx="100" cy="48" rx="26" ry="9" fill="#FFF3C4"/><rect x="172" y="30" width="18" height="18" rx="4" fill="#fff"/><path d="M178 39 h6 M181 36 v6" stroke="#D9434E" stroke-width="3"/>',
    'u8-l26': lambda: '<path d="M60 56 h80 q0 44 -40 44 q-40 0 -40 -44 Z" fill="#fff" stroke="#9BB8E8" stroke-width="3"/><path d="M60 56 h80" stroke="#4B8BE8" stroke-width="5"/><rect x="82" y="100" width="36" height="6" rx="3" fill="#C9D2E6"/>' + steam(),
}

os.makedirs(OUT, exist_ok=True)
for k, f in M.items():
    u = int(k[1:k.index('-')])
    with open(f'{OUT}/{k}.svg', 'w', encoding='utf-8') as fh:
        fh.write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 120" width="200" height="120">'
                 f'<rect width="200" height="120" rx="14" fill="{BG[u]}"/>{f()}</svg>\n')
print(len(M))
