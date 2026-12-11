# 物理对 S-20 / S-21 框架第二批的需求确认（PH-X03，物理-47）

> 状态：物理侧确认稿。依据：WBS PH-X03；决定 0010、0075；`docs/architecture/shared/game-kit.md` 第 9 节（SortOrder v0.3）、第 10 节（DragBuild v0.3）。
> 结论：物理的六项需求用现有接口即可覆盖，不向 #23 追加字段需求。框架实现（S-20、S-21）完成前，物理只准备题目数据与适配层，不自造拖拽或排序控件。

## 1. 需求与接口对照

| 物理需求 | 机制 | 配置要点 | 物理自管 |
| --- | --- | --- | --- |
| PH-305 三态循环排序 | SortOrder | `mode = cyclic`，4 至 6 项，`lockCorrect = false` | 题目数据、`hint` 文案 |
| PH-603 测量步骤排序 | SortOrder | `linear`，互不依赖的步骤用 `groups` | 步骤顺序与分组 |
| PH-405 拖拽光路 | DragBuild | `layout = free`，`checkMode = onPlace`（即时反馈），`judge` 由物理提供 | 光路判定函数、部件标签 |
| PH-W2 / PH-W3 / PH-W5 工坊 | DragBuild | 工坊玩法归类由 PH-WD 定稿后确认，预期 `free` 或 `grid` | 各工坊判定函数 |

物理不使用 `critical`（物理无安全红线步骤）。PH-W2/W3/W5 的具体配置待 PH-WD 设计稿，届时如超出接口再在 #23 提需求。

## 2. 适配层要求（物理侧）

1. 题目 `itemType = sequence`（排序）或 `build`（搭建），`mode`、`groups`、`layout` 放题目 `extra`；`build` 需随 S-14 校验器登记，物理题目数据在其登记后再入库。
2. 光路 `judge` 为纯函数：输入 `Placements`，输出 `JudgeResult`；`perSlot` 尽量给出，以便逐槽标记；不读取 `label`。
3. 所有部件与条目带文字标签，不只靠颜色或形状区分（0043）。
4. 星级由适配层按 `attempt` 决定，框架不计分；物理沿用「答错不扣经验、可立即再挑战」。
5. 初始乱序固定 `shuffleSeed`，保证可复现；循环排序题的初始顺序不得等于任一旋转（框架已保证，物理测试再核对一次）。
6. 点选与键盘操作为框架内置，物理验收时必测。

## 3. 与已提交设计的差异核对

- PH-3D（PR #2271）与 PH-305 用法一致。
- PH-4D（PR #2272）第 5 节写「每次放置返回 GameAnswer」，按 §10.4 实际为「每次判定上报一个 GameAnswer」，`checkMode = onPlace` 时即每次放置判定一次；语义一致，定稿时以 §10.4 为准。

## 4. 后续

- S-20、S-21 实现后，物理写适配层与题目数据的单元测试（只覆盖数据与适配层，见 game-kit §9.6）。
- 本稿经总监定稿后 PH-X03 方可转为开发行；未定稿前不动代码。
