# 英语 Boss 解锁条件（12.1）产出审核（EN-T-152，英语-55）

- 关联：#2、#1617；依据：0032、WBS EN-T-064；审核对象：apps/english/lib/domain/acceptance_gate.dart 及 unit_map_page.dart 的接入

## 检查项与结论
| 检查项 | 结果 |
|---|---|
| 规则与设计一致（english-game-design.md：单元内所有知识点达 2★） | 通过：`acceptanceUnlocked` 对每个知识点要求 `<id>#2` 在 mastered 中 |
| 空单元不放行 | 通过：知识点为空返回 false |
| 界面提示还差哪些知识点 | 通过：`pointsBelowTwoStars` 按单元顺序返回，unit_map_page 已使用 |
| 口径与 2★ 判定一致（应用题为准，≥80%，≥5 题，提示不计） | 通过：沿用 knowledge_status 的 `#2` 口径 |
| 测试 | `flutter test test/acceptance_gate_test.dart`：4 个用例全部通过 |
| 静态检查 | `flutter analyze`：No issues found（main @ 30d7df89） |

## 备注（不阻塞）
关卡路径内的 `Progress.isUnlocked` 仍只检查前一关通过与补救状态，2★ 门槛在单元地图层生效；若后续出现绕过地图直接进关卡的入口，需补同一门槛（交开发泳道评估，未新增依赖）。

## 结论
EN-T-064 产出审核通过。
