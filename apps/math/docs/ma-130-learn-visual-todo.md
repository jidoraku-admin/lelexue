# MA-130 学页配图「待补」清单（其余单元）

第一单元 3 课 18 屏已全部有 visual（配图或可拖演示），纯文字屏数 0。
第二至第七单元的 `unit02`～`unit07.json` 还没有 `visual` 字段，共 203 屏，**目前仍是纯文字屏，不算已有**。

| 单元 | 课数 | 屏数 | 现有 demoKind（只换数据可复用的通用演示） |
|---|---|---|---|
| 2 | 7 | 38 | steps、brackets |
| 3 | 6 | 33 | ruler、steps、scale、weigh |
| 4 | 8 | 43 | blocks、vertical、estimate、code |
| 5 | 5 | 29 | line、compass、angle |
| 6 | 6 | 34 | fraction |
| 7 | 5 | 26 | steps、fraction、angle、code |

做法：沿用 `lib/learn/learn_visual.dart` 的编号机制，往数据里填 `visual`，缺的画法在该文件补；
`test/learn_visual_test.dart` 末尾的「待补单元」用例按本表锁定现状，补一个单元就把对应单元从列表里移除。
