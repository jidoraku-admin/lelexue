# S-27-d 验收：经验发放幂等键与消费端

范围：`docs/architecture/shared/gamification.md` §3.1（S-27-a）、`InMemoryGM.consume`（S-27-b）、`gm_impl_test.dart` 中 S-27-b / S-27-c 用例。基线 main@9550655。

| 验收项 | 依据 | 结果 |
| --- | --- | --- |
| 事件层：同一 eventId 重复投递不产生增量（`duplicate = true`） | 用例 `duplicate eventId grants nothing twice`、`S-27-b concurrent same eventId`、`S-27-c same eventId with different payload` | 通过 |
| 业务层：`(userId, subject, knowledgePointId, level)` 经验只给一次，积分仍按事件计 | 用例 `xp given once per dedupeKey, points still per event`、`S-27-c replayed batch` | 通过 |
| 更高层级给新经验；乱序层级各给一次 | 用例 `higher level ... grants new xp`、`out-of-order levels` | 通过 |
| 不同用户同一知识点各自发放 | 用例 `same knowledge point for two users` | 通过 |
| 负经验不占用 dedupeKey | 用例 `negative xp does not burn the dedupeKey` | 通过 |
| 接口字段与 §3.1 一致，未新增字段 | 文档与 `MasteryChanged.dedupeKey` 对照 | 通过 |

测试：`flutter test test/gamification` 21 项全部通过；`flutter analyze lib test` 无问题。

遗留：经验发放规则（英语首次 2★）与 D-14 接入不在本行范围，D-14 后续只引用 §3.1。
