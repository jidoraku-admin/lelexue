# 英语 Boss 装饰与宝箱（14.4、14.5）产出审核（EN-T-160，英语-63）

- 关联：#2、#1629；依据：0032、0027、WBS EN-T-076/077（PR #777、#779）；审核对象：apps/english/lib/domain/boss_decoration.dart、chest.dart

## 检查项与结论
| 检查项 | 结果 |
|---|---|
| 装饰只由已通过 Boss 的单元决定，不付费、不随机 | 通过：`unlocksForPassedBosses` 为纯函数，同输入同输出 |
| 重复通过不重复提示 | 通过：`newlyUnlockedByBoss` 取前后差集 |
| 宝箱只掉装饰类，不掉学习能力类奖励 | 通过：`ChestEntry` 仅含 decorationId |
| 概率公开且与实际抽取同源 | 通过：`publicOdds` 与 `openChest` 使用同一份权重，和为 1 |
| 无保底、不付费、不用积分 | 通过：已拥有只标记 `isNew=false`，无补偿 |
| 随机源注入、越界保护 | 通过：`roll` 由调用方提供，越界抛 RangeError |
| 宝箱每单元只给一次 | 通过：`chestGranted` 检查 alreadyOpened |
| 测试 | `flutter test test/boss_decoration_test.dart test/chest_test.dart`：9 个用例全部通过 |
| 静态检查 | `flutter analyze`：No issues found（main @ ef2f3d2b） |

## 备注（不阻塞）
页面接入与装饰内容配置不在本两行范围，由后续泳道负责；上线前须按 0027 在界面展示概率表，并经法务复核未成年人条款。

## 结论
EN-T-076、EN-T-077 产出审核通过。
