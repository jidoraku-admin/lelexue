#!/usr/bin/env python3
"""念法规则的基本用例。运行：python3 scripts/narration/test_reading_rules.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import export_narration as E  # noqa: E402
import reading_rules as R  # noqa: E402

CASES = {
    "36−12 等于多少": "三十六减十二 等于多少",
    "6 × 7 = 42": "六 乘 七 等于 四十二",
    "1/4": "四分之一",
    "量得 15 ℃": "量得 十五摄氏度",
    "速度 v = 340 m/s": "速度 v 等于 三百四十米每秒",
    "光速约 3×10⁸ m/s": "光速约 三乘十的八次方 米每秒",
    "水 H₂O 的质量": "水 H 二 O 的质量",
    "v = s / t": "v 等于 s 除以 t",
    "ρ = m / V": "柔 等于 m 除以 V",
    "m = ρV": "m 等于 柔 V",
    "密度（ρ）= 质量 m / 体积 V": "密度，柔，等于 质量 m 除以 体积 V",
    "单位是赫兹（Hz）": "单位是赫兹",
    "20～20000 Hz": "二十到两万赫兹",
    "走了 2 m，用了 2 s": "走了 两米，用了 两秒",
    "2 倍": "两倍",
    "150 + 120 = 270": "一百五十 加 一百二十 等于 二百七十",
    "走了 200 m": "走了 两百米",
    "18 + 2 = 20（支）": "十八 加 二 等于 二十支",
    "用 ∠ 写出角的名字": "用 角符号 写出角的名字",
    "∠1 和 ∠B": "角一 和 角B",
    "24 ÷ 4 + 3 ○ 5 × 2": "二十四 除以 四 加 三 ，和 五 乘 二，比一比",
    "-5 ℃": "零下五摄氏度",
    "旋转 30°": "旋转 三十度",
    "（m₁ − m₂）/ V": "括号 m 一 减 m 二 括号 除以 V",
    "m-V 图像": "m V 图像",
    "同种物质的 m-V 图像": "同种物质的 m V 图像",
    "画 m−V 图像": "画 m V 图像",
    "（课本 P30）：先": "课本 第三十页：先",
    "Al₂O₃ 中 Al 为 +3、O 为 −2": "A L 二 O 三 中 A L 为正三价、O 为负二价",
    "NaCl": "N A C L",
    "含量 × 100%": "含量 乘 百分之百",
    "空气质量指数（AQI）": "空气质量指数",
    "课本 P139-140": "课本 第一百三十九到一百四十页",
    "实验 1-1 看变化": "实验 一杠一 看变化",
    "9 - 3": "九 减 三",
    "见 P14": "见 第十四页",
    "空气中氧气约占 21%": "空气中氧气约占 百分之二十一",
    # 2026-12-31 读法修正（物理、化学学页配音）
    "（m1 − m2）/ V": "括号 m一 减 m二 括号 除以 V",
    "氮 N、氧 O、钠 Na": "氮 N、氧 O、钠 N A",
    "A 杯里的酚酞溶液变红": "A 杯里的酚酞溶液变红",
    "B 超": "B 超",
    "汞 Hg": "汞 H G",
    "15 N 的力": "十五牛 的力",
    "2 A 的电流": "两安 的电流",
    "力的单位是 N": "力的单位是 N",
    "4P＋5O₂ 点燃→ 2P₂O₅": "四P 加 五O 二 点燃，生成 二P 二 O 五",
    "CO₂＋C 高温→2CO": "C O 二 加 C 高温，生成 二C O",
    "高锰酸钾 → 锰酸钾 + 二氧化锰 + 氧气": "高锰酸钾 生成 锰酸钾 加 二氧化锰 加 氧气",
    "过氧化氢 二氧化锰→ 水＋氧气": "过氧化氢 二氧化锰作催化剂，生成 水 加 氧气",
    "以 P＋O₂ → P₂O₅ 为例": "以 P 加 O 二 生成 P 二 O 五 为例",
    "所以 3 千米 = 3000 米，2 千克 = 2000 克": "所以 三公里等于三千米，二公斤等于二千克",
    "长度单位要会换：1 km = 1000 m，1 m = 10 dm": "长度单位要会换：一公里等于一千米，一米 等于 十分米",
}
MATH_CASES = {
    "2 米比 25 分米短": "两米比 二十五分米短",
    "买 2 盒，每盒 12 支": "买 两盒，每盒 十二支",
    "红花 2 行，黄花 3 行": "红花 两行，黄花 三行",
    "2 千克 = 2000 克": "两公斤等于两千克",
    "到学校 2 千米，跑 5 圈是 400 × 5 = 2000 米，也就是 2 千米": "到学校 两公里，跑 五 圈是 四百 乘 五 等于 两千米，也就是 两公里",
    "2 千米等于多少米？": "两公里等于多少米？",
    "只说 3 千米，不涉及整千的米": "只说 三千米，不涉及整千的米",
    "第 2 课，12 × 3，20 + 2，1/2": "第 二 课，十二 乘 三，二十 加 二，二分之一",
    "例：(2 + 3 × 4) ÷ 7，再算 2 + 12": "例： 二 加 三 乘 四的和，除以 七，再算 二 加 十二",
    "赛 2 场，写成 (25 + 15) × 2 = 80": "赛 两场，写成 二十五 加 十五的和，乘 二 等于 八十",
    "小检查。算 (7 + 5) × 2，第一步先算什么？": "小检查。看一看屏幕上的算式，第一步先算什么？",
    "第 2 个和第 1 个相对，有 2 个": "第 二个和第 一个相对，有 两个",
}
for src, want in MATH_CASES.items():
    got = E.Reader(math=True).spoken(src)
    if got != want:
        bad_math = globals().get("bad_math", 0) + 1
        globals()["bad_math"] = bad_math
        print("数学不一致：%r → %r，期望 %r" % (src, got, want))
bad = globals().get("bad_math", 0)
for src, want in CASES.items():
    got = E.Reader().spoken(src)
    if got != want:
        bad += 1
        print("不一致：%r → %r，期望 %r" % (src, got, want))
for n, w in {12: "十二", 110: "一百一十", 2000: "两千", 20000: "两万", 1005: "一千零五"}.items():
    if R.cn_int(n, True) != w:
        bad += 1
        print("数字：%d → %s，期望 %s" % (n, R.cn_int(n, True), w))
for src in ["同种物质的 m-V 图像", "画 m−V 图像", "v = s / t", "ρ = m / V", "m = ρV", "（m₁ − m₂）/ V", "已知 s = 6 m，t = 2 s，求 v = s / t"]:
    got = E.Reader().spoken(src)
    v = E.variable_unit_violations(got)
    if v:
        bad += 1
        print("公式变量被读成单位：%r → %r（%s）" % (src, got, v))
# 反例：检查本身要能抓到错误读法
assert E.variable_unit_violations("v 等于 秒 除以 t"), "检查没抓到 s 被读成秒"
assert E.variable_unit_violations("柔 等于 米 除以 伏"), "检查没抓到 m、V 被读成单位"
assert E.variable_unit_violations("同种物质的 米 V 图像"), "检查没抓到 m-V 写成米 V"
assert not E.variable_unit_violations("v 等于 六米 除以 两秒")
assert E.fingerprint("a") == E.fingerprint("a") and E.fingerprint("a") != E.fingerprint("b")
sys.exit(1 if bad else 0)
