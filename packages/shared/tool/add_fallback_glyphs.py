#!/usr/bin/env python3
"""S-56-b：把 DejaVu Sans（Bitstream Vera 许可，可再分发）里的音标、上标、下标字形
缩放到 1000 upem 后并入 Noto Sans SC 子集，补网页版不渲染的字符（如化学式下标 ₂₃₄）。

用法（需 pip install fonttools）：
  python3 tool/add_fallback_glyphs.py /usr/share/fonts/truetype/dejavu
会原地改写 assets/fonts/NotoSansSC-{Regular,Bold}-subset.ttf。已有的字符不会覆盖。
"""
import sys
from pathlib import Path

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

# 音标、上标、下标（化学式、物理单位指数）
CODEPOINTS = [0x0252, 0x0261, 0x026A, 0x028C, 0x0292] + list(
    range(0x2070, 0x2080)
) + list(range(0x2080, 0x208F)) + [
    0x2194, 0x2195, 0x2B06, 0x2B07, 0x23E9, 0x20E3,  # 箭头与键帽符号
    # S-81-c：触发 Symbols2 回退的文本符号
    0x2600, 0x2601, 0x2620, 0x2668, 0x267B, 0x2696, 0x269B, 0x26CF, 0x26F0,
    0x2702, 0x2708, 0x270C, 0x270D, 0x270F, 0x2715, 0x2717, 0x2726, 0x2727,
    0x2744, 0x2754, 0x2764,
    # 科目页教材横幅胶囊「▾」触发 Symbols2 回退（英语、化学），及化学配对数据的几个符号
    0x25BE, 0x230A, 0x230B, 0x26A1, 0x26AA, 0x26AB,
]

FONTS = [
    ("NotoSansSC-Regular-subset.ttf", "DejaVuSans.ttf"),
    ("NotoSansSC-Bold-subset.ttf", "DejaVuSans-Bold.ttf"),
]


def merge(target_path: Path, source_path: Path) -> list[int]:
    tgt = TTFont(target_path)
    src = TTFont(source_path)
    scale = tgt["head"].unitsPerEm / src["head"].unitsPerEm
    scmap = src.getBestCmap()
    sset = src.getGlyphSet()
    order = list(tgt.getGlyphOrder())
    added = []
    for cp in CODEPOINTS:
        if cp not in scmap:
            continue
        if cp in tgt.getBestCmap():
            continue
        sname = scmap[cp]
        name = "uni%04X" % cp
        rec = DecomposingRecordingPen(sset)  # 展开复合字形，避免引用源字体部件
        sset[sname].draw(rec)
        pen = TTGlyphPen(None)
        rec.replay(TransformPen(pen, (scale, 0, 0, scale, 0, 0)))
        glyph = pen.glyph()
        tgt["glyf"][name] = glyph
        order.append(name)
        adv = round(src["hmtx"][sname][0] * scale)
        tgt["hmtx"][name] = (adv, 0)
        if "vmtx" in tgt:
            tgt["vmtx"][name] = (tgt["head"].unitsPerEm, 0)
        for table in tgt["cmap"].tables:
            if table.isUnicode() and (cp <= 0xFFFF or table.format == 12):
                table.cmap[cp] = name
        added.append(cp)
    tgt.setGlyphOrder(order)
    tgt["glyf"].glyphOrder = order
    tgt["maxp"].numGlyphs = len(order)
    tgt.save(target_path)
    return added


def main() -> None:
    src_dir = Path(sys.argv[1])
    fonts_dir = Path(__file__).resolve().parent.parent / "assets" / "fonts"
    for tname, sname in FONTS:
        added = merge(fonts_dir / tname, src_dir / sname)
        print(tname, "added", " ".join("U+%04X" % c for c in added))


if __name__ == "__main__":
    main()
