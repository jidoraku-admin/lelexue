# MA-12-c 跨会话保存自测记录（2026-12-06，Refs #3 #1186）

范围：数学进度（经验、等级、岛屿解锁）按 UserId 存取，数据来自 MA-12-a/b 的实现与测试。

| 验收项 | 对应测试 | 结果 |
| --- | --- | --- |
| 空存储得到空进度 | math_progress_test「空存储返回空进度」 | 通过 |
| 重开后恢复经验、等级、解锁，已发经验不重复发 | math_progress_test「跨会话…」、sessions「重开后重复掌握…」 | 通过 |
| 多会话累计经验只增不减 | sessions「四个会话累计…」 | 通过 |
| 已解锁第 2 岛重开后保持 | sessions「已解锁的第 2 岛…」 | 通过 |
| 不同学生互不串 | math_progress_test「不同 UserId…」、sessions「两个学生交替…」 | 通过 |
| 其他学科写同一 UserId 不影响数学 | sessions「同一 UserId 写其他学科的键…」 | 通过 |
| 损坏值、读写失败不崩溃，保存后恢复 | math_progress_test 损坏/失败用例、sessions「读取失败…」「损坏值…」 | 通过 |

结果：flutter analyze 无问题；flutter test 92 项全部通过。
未覆盖：真机真实存储后端（依共通 S-38 落地）与真人试玩（MA-11，放在上线前测试阶段 #191）。
