# S-73-c 第二轮试玩共通修补：各科接入说明

共通部分已全部合并（PR #5872、#5895、#5920、#6024），本文只写各科怎么接。需求登记在 #4255。

## ① 天平渐进倾斜
- 组件：`packages/shared/lib/widgets/balance_scale.dart` 的 `BalanceScale(left:, right:)`，只收两盘重量，不判对错。
- 每加一个砝码，横梁按重量差平滑倾斜（`balanceTiltAngle`，tanh 压缩，上限 0.35 弧度）；左右相等时回正并显示 `balancedHint`（默认「平衡了！」）。
- 各科（数学、物理的称一称）把自己的天平画面换成该组件，在自己目录接入。

## ② 每游戏最少题数
- 校验：`packages/shared/lib/game_kit/min_rounds.dart`，`validateMinGameRounds(Map<String,int>, min: kMinGameRounds)`，默认下限 4，建议 5（`kRecommendedGameRounds`）。
- `roundsOfConfig(config)` 按配置算题数：配对按对数、下落按目标数、出牌按手牌数，猜测、拖拽搭建、排序各算 1 题。
- 各科在自己测试里调用，返回清单为空才通过；不足的游戏由各科补题，补题以替换原选择题为准，不增加该课练习总量。

## ③ 空橙色胶囊按钮
- 根因：确认按钮文字色与底色相同。已在全局主题的 FilledButton 显式配色修复（PR #6024），各科不用再改。
- 各科自查：自己的 FilledButton 样式不要只设 backgroundColor 而不设 foregroundColor。
