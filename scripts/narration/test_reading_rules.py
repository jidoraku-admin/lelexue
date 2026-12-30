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
    "水 H₂O 的质量": "水 水 的质量",
    "实验 1-1 看变化": "实验 一杠一 看变化",
    "9 - 3": "九 减 三",
    "见 P14": "见 第十四页",
    "空气中氧气约占 21%": "空气中氧气约占 百分之二十一",
}
bad = 0
for src, want in CASES.items():
    got = E.Reader().spoken(src)
    if got != want:
        bad += 1
        print("不一致：%r → %r，期望 %r" % (src, got, want))
for n, w in {12: "十二", 110: "一百一十", 2000: "两千", 20000: "两万", 1005: "一千零五"}.items():
    if R.cn_int(n) != w:
        bad += 1
        print("数字：%d → %s，期望 %s" % (n, R.cn_int(n), w))
assert E.fingerprint("a") == E.fingerprint("a") and E.fingerprint("a") != E.fingerprint("b")
sys.exit(1 if bad else 0)
