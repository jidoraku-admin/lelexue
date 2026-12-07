# 展示组件：英语 B-7 接入说明（S-23-d 共通侧）

> 负责：共通对话（#23）。依据：决定 0027 第 1、4 条；gamification.md 第 7 节；英语 WBS B-7、EN-T-074、EN-T-075。
> 英语侧改动在 `apps/english/`，由英语对话完成；本文只给出共通提供的接口与接入约定。

## 1. 共通已提供（S-23-b PR #404，S-23-c PR #743）

| 组件 | 构造参数 | 约束 |
| --- | --- | --- |
| `XpBar` | `current`、`total`、`label`（默认「经验」） | `total > 0`，`current >= 0`；超出按满格 |
| `LevelBadge` | `level` | `level >= 1` |
| `BadgeWall` | `badges: List<BadgeView>`、`crossAxisCount` | `BadgeView(id, name, unlocked)` |
| `CoinCounter` | `amount` | `amount >= 0` |
| `RewardToast` | `message`、`duration`（默认 3 秒）、`onDismissed` | 到时淡出后回调，由父组件移除 |

统一入口：`import 'package:shared/widgets/widgets.dart';`。`apps/english/pubspec.yaml` 已依赖 `shared`（path）。

## 2. 接入约定

1. 组件只接收数据，不调用接口；经验、等级数值由英语自己计算（0022 第 3 条），徽章与积分数据来自共通 GM（`getProgress`、`listBadges`）。
2. 英语 14.2 词卡图鉴（EN-T-074）用 `BadgeWall` 与 `BadgeView` 展示解锁状态；14.3 徽章与称号（EN-T-075）用 `BadgeWall`、`RewardToast`。
3. 14.4 装饰与 14.5 宝箱不使用积分，不接 `CoinCounter`。
4. 文案不得出现考试成绩或保证提分的表述（gamification.md 第 7 节）。
5. 英语 Boss 战组件留在英语内，不进共享层。
6. 需要新增参数或组件，先在 #23 提需求，不在英语目录内复制或改写共通组件。

## 3. 验收要点（S-23-e，总监）

- 英语至少在一个页面使用五个组件中的相关组件，且均从 `package:shared/widgets/widgets.dart` 引入。
- 英语目录内无复制的同名组件。
- 英语侧 `flutter analyze` 与 `flutter test` 通过。

## 4. 范围说明

S-23-d 的英语侧页面接入属学科内改动，随英语 EN-T-074、EN-T-075 完成；共通侧只提供本说明。因此 WBS 状态记为「进行中」，不记「已完成」。
