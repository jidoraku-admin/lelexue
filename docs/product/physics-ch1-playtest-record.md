# 第一章 机械运动 整体试玩记录（PH-115-a，#1518）

签名：【开发｜物理｜#5】，日期：2026-12-07，基线：origin/main b86dc1df

## 说明（如实声明）
本记录由无人值守的物理对话生成，**不是真人计时试玩**。依据为 `apps/physics` 全量 widget/单元测试对完整流程的逐段走查（239 项全部通过），以及对 WBS 各行产物的核对。首关 8–10 分钟的真实计时、真实学生反馈无法由本对话取得，列为遗留项，交总监在 PH-115-b 验收时判断是否需要真人补测。

## 走查结果
| 环节 | 对应测试 | 结论 |
|---|---|---|
| 首关第 1 分钟：灯灯引导，点「知道了」收起；第一题答对给出首次成功反馈；答错灯灯追问分度值（§7.1） | p1_intro_test | 通过 |
| P1–P4 数据化读取（无 Dart 常量题） | ch01_p1_data / p2_p4_boss_data / question_mapping | 通过 |
| 应用关流程（情境小任务） | ch01_application_flow / data | 通过 |
| 观测关：先预测再对照，含 PoC 不通过的回退 | ch01_observation_* | 通过 |
| 复习关：3 个知识点 × 2 题 | ch01_review_test / 3star | 通过 |
| Boss：全对击败；失败显示薄弱点，补救后可再战 | ch01_boss_test / remediation | 通过 |
| 概念动画 K1–K6 与灯灯状态机 | k1–k6 shots / concept_player / lamp_* | 通过（K1、K5、灯灯验收各有独立 issue，不在本行结论内） |
| 首通特效、动画故事章节线索 | first_clear_effect / story_chain / race_story | 通过 |

## 静态检查
`flutter analyze`：17 条 info（均为 deprecated_member_use，无 error/warning）；`flutter test`：239 项全部通过。

## 遗留项
1. 首关 8–10 分钟时长仅由题量与流程推算，未真人计时。
2. 视觉健康（0043）与动画观感需真人或总监验收，测试不覆盖。
3. K1、K5、灯灯验收（#1506、#1492、#1514）若未关闭，PH-115-b 前需关闭。
