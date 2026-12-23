# 语文字点覆盖重跑（CH-120，0087 补充口径）

基线：main e6624914f（CH-115 厉已由 #5655 补第二道练；CH-116、117、118、119、121 已合并）。口径同 recount-4 chinese-chars.md：字点＝字卡≥1＋有效练≥2。

## 结果：字点 527 中 522 全覆盖，仍缺第二道练 5 字（螺瞅怒眶睹）
| 字 | 课 | 现有有效练 | 原因 | 归属行 |
|---|---|---|---|---|
| ~~厉~~ | 第3课（识字） | 已补（#5655，句选 2 道） | CH-115 只完成第 1 课 6 字，第 3 课「厉」配对未补；厉在第 3 课 headerChars，可进 unit1 配对（lesson:3） | CH-115 |
| 螺 | 园地七（迁移字） | 1（句选 tr28） | 不在 docs/data/chinese-g3a-unit-chars.json 字表，配对会违反 lesson_item_counts_test（#5629 已说明） | CH-118 遗留 |
| 瞅 怒 眶 睹 | 园地八（迁移字） | 各 1（句选 tr35/36/37/39） | 同上 | CH-118 遗留 |

已补并核对：飘闹粗壮洁热（第1课）、润狂功互碰黄急（第2课）、屋板准备等暴漂（第8课）、芦葫（第11课）、夺（第25课）各已有字音配对对子（stepA_match.pairs，字取自字卡），加原有听写/句选，≥2。词语炎热、救命见 CH-119（已合并）。

## 测试核对（head e6624914f）
- flutter analyze：No issues found
- match_session_test、unit_data_test、knowledge_points_test、match_items_contract_test：23 tests passed

## 剩余缺口处理建议
1. 厉：已由 #5655 补齐。
2. 螺瞅怒眶睹：这 5 字是词语表词内的迁移字，不属识字/写字表，不能走字音配对。要么补 1 道考查字音/字形的句选（选项集与现有 tr28、tr35～39 不同），要么由总监裁定这 5 点不计入字点 527 的分母。需新开行或并入 CH-118，不在本行自行改排期。

## 补齐（本轮）
螺瞅怒眶睹 5 字各补 1 道形近字句选（选项集与原 tr 题不同）：unit7 sfx30（螺，第 22 课）、unit8 sfx43–46（瞅怒眶睹，第 25 课）；已写入 lesson-kp-map 的 sentenceFillIds。重跑：527/527 全部「字卡≥1＋有效练≥2」。flutter analyze：No issues found；match_session_test、unit_data_test、knowledge_points_test、match_items_contract_test 等 43 tests passed（另 word_tile_test、unit_progression_playtest_test 14 passed）。

CH-120 状态：已完成。
