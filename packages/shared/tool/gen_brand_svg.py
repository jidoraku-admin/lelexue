#!/usr/bin/env python3
"""生成乐乐学视觉 v2 的原创 SVG（S-58-d）。

用法：python3 -I packages/shared/tool/gen_brand_svg.py
输出到 packages/shared/assets/brand/。全部原创、静态（无动画，0043）。
"""
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "brand")
os.makedirs(OUT, exist_ok=True)

ORANGE = "#FF8A3D"
ORANGE_D = "#E8650F"
BELLY = "#FFE3C2"
GREEN = "#3DBE6B"
GREEN_D = "#23A055"
INK = "#1F2A44"
YELLOW = "#FFC83D"
CHEEK = "#FF9E9E"


def svg(w, h, body, vb=None):
    vb = vb or f"0 0 {w} {h}"
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
            f'viewBox="{vb}">\n{body}\n</svg>\n')


def write(name, text):
    with open(os.path.join(OUT, name), "w", encoding="utf-8") as f:
        f.write(text)


# ---------- 吉祥物「乐乐」：圆滚滚小橙鸟 + 头顶嫩芽（画布 200x200） ----------
def eyes(kind):
    if kind == "open":
        return (f'<circle cx="75" cy="98" r="9" fill="{INK}"/><circle cx="125" cy="98" r="9" fill="{INK}"/>'
                '<circle cx="78" cy="94" r="3" fill="#fff"/><circle cx="128" cy="94" r="3" fill="#fff"/>')
    if kind == "happy":  # 弯月笑眼
        return (f'<path d="M64 102 Q75 88 86 102" stroke="{INK}" stroke-width="5" fill="none" stroke-linecap="round"/>'
                f'<path d="M114 102 Q125 88 136 102" stroke="{INK}" stroke-width="5" fill="none" stroke-linecap="round"/>')
    if kind == "think":  # 眼睛看向右上
        return (f'<circle cx="75" cy="98" r="9" fill="{INK}"/><circle cx="125" cy="98" r="9" fill="{INK}"/>'
                '<circle cx="79" cy="94" r="3.5" fill="#fff"/><circle cx="129" cy="94" r="3.5" fill="#fff"/>')
    if kind == "sleep":
        return (f'<path d="M64 98 Q75 108 86 98" stroke="{INK}" stroke-width="5" fill="none" stroke-linecap="round"/>'
                f'<path d="M114 98 Q125 108 136 98" stroke="{INK}" stroke-width="5" fill="none" stroke-linecap="round"/>')
    if kind == "lost":
        return (f'<circle cx="75" cy="100" r="9" fill="{INK}"/><circle cx="125" cy="100" r="9" fill="{INK}"/>'
                '<circle cx="72" cy="97" r="3" fill="#fff"/><circle cx="122" cy="97" r="3" fill="#fff"/>')
    raise ValueError(kind)


def beak(kind):
    if kind == "smile":
        return f'<path d="M92 112 L108 112 L100 124 Z" fill="{YELLOW}"/>'
    if kind == "open":
        return (f'<path d="M90 112 L110 112 L100 128 Z" fill="{YELLOW}"/>'
                f'<path d="M95 120 Q100 126 105 120 Z" fill="{ORANGE_D}"/>')
    return f'<path d="M93 113 L107 113 L100 122 Z" fill="{YELLOW}"/>'


def sprout():
    return (f'<path d="M100 44 Q100 32 100 26" stroke="{GREEN_D}" stroke-width="5" fill="none" stroke-linecap="round"/>'
            f'<path d="M100 30 Q80 14 66 28 Q84 42 100 30 Z" fill="{GREEN}"/>'
            f'<path d="M100 30 Q120 10 138 22 Q122 42 100 30 Z" fill="{GREEN_D}"/>')


def body_base():
    return (f'<ellipse cx="100" cy="188" rx="48" ry="7" fill="#1F2A44" opacity=".08"/>'
            f'<ellipse cx="100" cy="124" rx="68" ry="64" fill="{ORANGE}"/>'
            f'<ellipse cx="100" cy="146" rx="42" ry="34" fill="{BELLY}"/>'
            f'<path d="M92 172 L92 184 M108 172 L108 184" stroke="{ORANGE_D}" stroke-width="6" stroke-linecap="round"/>'
            f'<ellipse cx="60" cy="116" rx="9" ry="6" fill="{CHEEK}" opacity=".7"/>'
            f'<ellipse cx="140" cy="116" rx="9" ry="6" fill="{CHEEK}" opacity=".7"/>')


def wing(side, up=False, wave=False):
    # 左右小翅膀
    if side == "L":
        if up:
            return f'<path d="M44 130 Q20 100 30 78 Q50 96 58 124 Z" fill="{ORANGE_D}"/>'
        return f'<path d="M40 128 Q22 144 34 160 Q54 152 58 130 Z" fill="{ORANGE_D}"/>'
    if up:
        return f'<path d="M156 130 Q180 100 170 78 Q150 96 142 124 Z" fill="{ORANGE_D}"/>'
    return f'<path d="M160 128 Q178 144 166 160 Q146 152 142 130 Z" fill="{ORANGE_D}"/>'


POSES = {
    "hello": dict(eye="open", beak="smile", L=False, R=True,
                  extra=f'<path d="M176 62 Q184 70 176 78 M186 56 Q198 70 186 84" stroke="{YELLOW}" stroke-width="4" fill="none" stroke-linecap="round"/>'),
    "happy": dict(eye="happy", beak="open", L=True, R=True,
                  extra=f'<path d="M30 40 l4 10 10 4 -10 4 -4 10 -4 -10 -10 -4 10 -4z" fill="{YELLOW}"/>'
                        f'<path d="M168 36 l3 8 8 3 -8 3 -3 8 -3 -8 -8 -3 8 -3z" fill="{YELLOW}"/>'),
    "think": dict(eye="think", beak="smile", L=False, R=False,
                  extra=f'<circle cx="160" cy="44" r="5" fill="#C9D2E6"/><circle cx="172" cy="28" r="8" fill="#C9D2E6"/>'
                        f'<path d="M150 134 Q142 150 128 150" stroke="{ORANGE_D}" stroke-width="7" fill="none" stroke-linecap="round"/>'),
    "cheer": dict(eye="open", beak="open", L=True, R=False,
                  extra=f'<path d="M28 60 L16 52 M24 74 L10 74 M32 46 L28 32" stroke="{YELLOW}" stroke-width="4" stroke-linecap="round"/>'),
    "sleep": dict(eye="sleep", beak="smile", L=False, R=False,
                  extra=f'<path d="M142 40 H162 L142 62 H164" stroke="#8A97B8" stroke-width="6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
                        f'<path d="M168 18 H180 L168 32 H182" stroke="#8A97B8" stroke-width="4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'),
    "lost": dict(eye="lost", beak="smile", L=False, R=False,
                 extra=f'<path d="M146 34 Q146 18 160 18 Q174 18 174 32 Q174 42 160 48 V54" stroke="#8A97B8" stroke-width="7" fill="none" stroke-linecap="round"/><circle cx="160" cy="68" r="4.5" fill="#8A97B8"/>'
                       f'<path d="M52 72 Q60 62 70 66" stroke="{INK}" stroke-width="4" fill="none" stroke-linecap="round"/>'),
}


def mascot_body(pose, scale_id=""):
    p = POSES[pose]
    parts = [body_base(), wing("L", up=p["L"]), wing("R", up=p["R"]), sprout(),
             eyes(p["eye"]), beak(p["beak"]), p["extra"]]
    return "\n".join(parts)


for pose in POSES:
    write(f"mascot_{pose}.svg", svg(200, 200, mascot_body(pose)))

# ---------- 标志：头像 + 字标 ----------
head = mascot_body("hello")
# 字标「乐乐学」由 Flutter Text 绘制（flutter_svg 不渲染 <text>），SVG 只出头像
write("logo_avatar.svg", svg(96, 96, f'<circle cx="48" cy="48" r="48" fill="#FFF1E3"/>'
                                      f'<g transform="translate(6 8) scale(.42)">{head}</g>'))

# ---------- 学科主插画（160x160，学科渐变底圆 + 图形） ----------
SUBJ = {
    "english": ("#6C5CE7", "#4B7BEC"),
    "math": ("#0E9F87", "#0B8496"),
    "chinese": ("#EB5E3B", "#D9434E"),
    "physics": ("#2D86EE", "#2F5FD8"),
    "chemistry": ("#23A055", "#128A5E"),
}


def subj_svg(code, art):
    a, b = SUBJ[code]
    return svg(160, 160,
               f'<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
               f'<stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient></defs>'
               f'<circle cx="80" cy="80" r="76" fill="#fff" opacity=".18"/>' + art)


ART = {
    # 对话框 + ABC
    "english": (f'<path d="M26 40 h84 a14 14 0 0 1 14 14 v36 a14 14 0 0 1 -14 14 h-46 l-20 18 v-18 h-18 a14 14 0 0 1 -14 -14 v-36 a14 14 0 0 1 14 -14z" fill="#fff"/>'
                f'<path d="M38 94 L48 62 L58 94 M42 84 H54 M66 62 V94 H76 Q84 94 84 86 Q84 78 76 78 H66 M76 78 Q82 78 82 70 Q82 62 74 62 H66" stroke="#4B7BEC" stroke-width="6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<path d="M96 108 h40 a10 10 0 0 1 10 10 v20 a10 10 0 0 1 -10 10 h-10 v12 l-14 -12 h-16 a10 10 0 0 1 -10 -10 v-20 a10 10 0 0 1 10 -10z" fill="{YELLOW}"/>'),
    # 计算器 + 圆点
    "math": (f'<rect x="38" y="24" width="84" height="112" rx="14" fill="#fff"/>'
             f'<rect x="48" y="34" width="64" height="26" rx="6" fill="#BFEAE2"/>'
             + "".join(f'<circle cx="{58+i*22}" cy="{80+j*22}" r="7" fill="{"#0E9F87" if (i+j)%2 else YELLOW}"/>'
                       for i in range(3) for j in range(3))),
    # 翻开的书
    "chinese": (f'<path d="M80 44 Q56 32 24 40 V122 Q56 114 80 128 Z" fill="#fff"/>'
                f'<path d="M80 44 Q104 32 136 40 V122 Q104 114 80 128 Z" fill="#FFE3DD"/>'
                f'<path d="M80 44 V128" stroke="#D9434E" stroke-width="4"/>'
                f'<path d="M36 62 Q56 58 68 64 M36 78 Q56 74 68 80 M36 94 Q56 90 68 96" stroke="#EB5E3B" stroke-width="5" fill="none" stroke-linecap="round"/>'
                f'<path d="M110 14 l4 10 10 4 -10 4 -4 10 -4 -10 -10 -4 10 -4z" fill="{YELLOW}"/>'),
    # 灯泡 + 闪电
    "physics": (f'<circle cx="80" cy="66" r="38" fill="{YELLOW}"/>'
                f'<rect x="64" y="100" width="32" height="26" rx="8" fill="#fff"/>'
                f'<rect x="68" y="130" width="24" height="10" rx="5" fill="#C9D2E6"/>'
                f'<path d="M86 40 L70 70 H82 L74 94 L96 60 H84 Z" fill="#fff"/>'),
    # 烧瓶
    "chemistry": (f'<path d="M64 24 h32 v8 h-6 v28 L122 118 a16 16 0 0 1 -14 24 H52 a16 16 0 0 1 -14 -24 L70 60 V32 h-6z" fill="#fff"/>'
                  f'<path d="M50 104 H110 L118 118 a12 12 0 0 1 -10 18 H52 a12 12 0 0 1 -10 -18 Z" fill="#7FE0A6"/>'
                  f'<circle cx="74" cy="118" r="5" fill="#fff" opacity=".8"/><circle cx="92" cy="110" r="4" fill="#fff" opacity=".8"/>'
                  f'<circle cx="104" cy="16" r="6" fill="{YELLOW}"/><circle cx="118" cy="32" r="4" fill="#fff"/>'),
}
for code, art in ART.items():
    write(f"subject_{code}.svg", subj_svg(code, art))

# ---------- 空状态插画（240x160）：吉祥物 + 空盒子 ----------
write("empty_state.svg", svg(
    240, 160,
    f'<ellipse cx="120" cy="146" rx="80" ry="8" fill="#1F2A44" opacity=".07"/>'
    f'<path d="M60 90 L120 112 L180 90 L180 130 L120 148 L60 130 Z" fill="#DCE2F0"/>'
    f'<path d="M60 90 L120 68 L180 90 L120 112 Z" fill="#EEF2FB"/>'
    f'<g transform="translate(78 -6) scale(.42)">{mascot_body("lost")}</g>'))

print("ok:", len(os.listdir(OUT)), "files")
