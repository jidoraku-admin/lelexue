# 物理成长主线数据（PH-IN-37，格式见 docs/architecture/shared/growth-spine.md）

只放数据，不含界面与代码。第一章（u01 机械运动）已落完整样例；`rank-ladder.json` 的 `unitGains` 与 `exam-rules.json` 已覆盖六章；第二至六章的装备、能力、古籍页按同格式追加（只增不改已发布条目）。

- 物理的「单元」即章：`u01`＝ch01，知识点编号沿用 `physics.g8.v1.uNN.kMMM`。
- 册预算：秀才 `powerPerSegment` 120 × 4 段 = 480 = 70+70+75+75+75+70（六章）+ 结业 45。
- `art` 暂为 null：装备图待出图后填，出图前不影响数据读取。
- `unlock-table.json` 暂空：新增解锁会改变学习路径，属中事，评估后另行追加。
- 古籍页摘要取自 `learn/ch01.json` 各课「本节要点」，不含课本原文。
- `theme-physics.json`：本科院名「格物院」、六章场景名、考官；外壳叫法可换，只改此文件。
