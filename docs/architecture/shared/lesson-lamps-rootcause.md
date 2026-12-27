# 学练闯灯与进度不符：根因与接入点（S-81-b）

依据：#8148、WBS S-81-b。只读代码定位，无线上真机；标「待实测」的是推断，需各科复现确认。

## 统一判定
`packages/shared/lib/progress/lesson_lamps.dart`：`judgeLessonLamps` / `countDoneLessons` / `isServerAcceptableKnowledgePointId`。
口径：灯只由各自事实点亮；课「完成」＝本课存在的灯全亮；课卡状态、单元「学了 N/M」、「本课完成」按钮共用这一个口径。

## 四个现象
| # | 分段 | 根因 | 接入点（交各科行） |
| --- | --- | --- | --- |
| ① 数学只有「学」勾 | 前端判定 | `apps/math/lib/units/lesson_pages.dart:348` 练=`starsOf(lesson)≥1`、闯=`≥2`，只认 starsOf；基础练习/应用挑战若不写入该星数，灯不亮。待实测：两类关的结算是否写 starsOf | 数学：把基础练习、应用挑战的完成写入 starsOf（或单独事实），再经 `judgeLessonLamps` 出灯 |
| ② 物理「已完成」但闯不亮、单元不计 | 前端判定 | `apps/physics/lib/entry.dart:780` 状态=学∧练，`:757` 单元计数=学∧练∧闯，且闯=`bosses.contains(ch)`（整章，非本课）。两处口径本就不同 | 物理：状态与计数都用 `judgeLessonLamps`；闯按本课事实，或明确「整章闯」不进课完成 |
| ③ 英语没做小测三灯全亮 | 前端判定（疑）+ 取回合并 | `lesson_catalog.dart:320` 学=`lessonStars>0`；`:280 lessonStepStars` 会借同单元旧关（`_oldLevelFeeds`）题目重叠的星数，新课步骤因此被旧关星数点亮；刷新后经快照合并还会放大。待实测：用从没做过的课，对比旧关星数 | 英语：学灯只认 `hasLearned`，不由星数推断；旧关借星只用于解锁不用于灯；「本课完成」用 `allDone` |
| ④ 物理 events 400 | 上传请求字段 | 非后端旧版。`apps/physics/lib/growth/growth.dart` 的 `grantsForSlice/grantsForBoss` 发的 knowledgePointId 形如 `physics.<unit.code>.p2` / `.boss`；服务端 `KnowledgePointId.java` 要求 `^[a-z]+\.g\d{1,2}\.v[12]\.uNN\.kNNN$`，抛 IllegalArgumentException 即 400。progress/sync 不校验该字段所以 200 | 物理：授予用真实题库 knowledgePoint（`physics.g8.v1.uXX.kXXX`）；发送前用 `isServerAcceptableKnowledgePointId` 自检，不合格丢弃不重试 |

另记：`question_validator.dart:44` 接受 `g8a` 形式，服务端不接受，两边口径不一，另提需求统一，不在本行改。

## 后端
无需更新后端；400 是客户端字段不合格。

## 语文、化学核查（只读，S-81-b 收尾）
- 语文：`apps/chinese/lib/entry.dart:1049` 学=`lessonLearned`、练=六步任一步≥1★、闯=工坊通关，各灯只认自己的事实，不借别步或旧关星数；本次走查未见同类现象，暂无需接入行。
- 化学：`apps/chemistry/lib/entry.dart:847` 学=`_learn.isLearned`、练=星数≥1、闯=`_challenge.isCleared`；单元计数 `unit_lessons_done.dart` 的 `done` 与课卡口径一致。未见同类现象，暂无需接入行。
- 两科后续若要统一，可改走 `judgeLessonLamps`，属可选整理，不阻塞；由各科对话视需要自提。
