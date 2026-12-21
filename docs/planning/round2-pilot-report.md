# 第二轮练习游戏试点报告（S-64-a）

2026-12-22。试点对象：数学第 4 单元 R1「数位竖式十换一」（要求页 `apps/math/docs/round2/briefs/r01-digit-place-regroup.md`）。

## 1. 做法

- 执行环境：jidoraku03（私有库所在电脑，经本机地址调用；WBS 原写 jidoraku02/Lisa，因私有库与那两台不在同一网内，改在 jidoraku03，由对话项目总监安排）。密钥只在本机环境，不进仓库与聊天。
- 模型：私有库写程序模型 `qwen3-coder:30b`，上下文 32768。
- 输入：要求页 r01、要求页 README 通用要求 A–F、样板 `length_judge.dart`／`length_page.dart` 及两份测试、共通 `DragSlot`／`DragPart`／`Placements` 签名、休息提示构造函数、第 4 单元知识点 id。约 6,900 token，没有学生数据。
- 输出：一次生成 5 个文件（判定、页面、题库、两份测试），约 5,200 token，用时 194 秒，零费用。

## 2. 初稿质量

| 项 | 初稿情况 | 能否用 |
| --- | --- | --- |
| 判定 `judgePlaceValue` | 进位位的推算只数积有几位，不是逐位算进位；`needMergeAt` 只回第一个缺的位 | 不能，重写 |
| 页面 | 套用 `DragBuildEngine`，判定函数写死 `false`，任何题都无法完成；没有「合成」操作，玩法核心缺失 | 不能，重写（样板式的加载器、题号、题干保留） |
| 题库 | 8 题中 2 题积写错（25×4、36×7 的位序）、5 题进位位写错；题面写成测试说明（如「连续进位题可解。」）；`knowledgePoint` 用了不存在的含义 | 不能，重写 |
| 判定测试 | 只覆盖要求页⑦的一半；按错的数据写，跑起来会失败 | 重写 |
| 页面测试 | 只测能渲染；断言「判定永远为 false」 | 重写 |

返工量：终稿 605 行有效代码，与初稿相同的行 176 行（29%），基本是导入、括号、加载器样板；**判定逻辑、合成玩法、题库、测试全部重写**。审核与重写约 1.5 小时。

## 3. 结论

- **不批量交私有库写游戏。** 按 WBS 各科「练习游戏重做实现」行的约定，走「不合格则本泳道自写」。依据：质量第一，初稿的玩法核心（十换一的合成）没写出来，数据算错，审核成本高于自写。
- 私有库可用于：按样板生成加载器、题号与题干等样板代码，及测试文件骨架；生成后须逐行审核。
- 题库中的数字类数据（积、进位位）不交模型生成，用脚本算或人工写，并由解析函数校验（本次 `parsePlaceValueItems` 已校验被乘数各位、积、进位位三项）。
- 与要求页的差异：要求页③写每题新建 `DragBuildEngine`，但它是「一槽一件」，表示不了「一位上 18 块、拿十块换一块」，本页改用 Flutter 自带的 `Draggable`／`DragTarget`，合成记录仍放在页面 State。其他科做合成、计数类玩法时可参照。

## 4. 交付

- 代码：`apps/math/lib/build/place_value_judge.dart`、`place_value_page.dart`，题库 `assets/pep/g3a/data/math-g3-unit04-place-value-items.json`（8 题，状态 draft，发布需题库审核），测试 `test/place_value_judge_test.dart`、`test/place_value_test.dart`。
- 尚未接入单元页面入口，接入与真机试玩由数学泳道按 MA-61 安排。
- 本机没有 Flutter，`flutter analyze`／`flutter test` 以 PR 上的自动检查结果为准：重写后又修了 2 处才全部通过（`Draggable` 默认一按下就拖、点一下不生效，改为只认上下拖；`LxButton` 默认铺满宽度，并排时要各包 `Expanded`），最终 495 个测试全部通过。这两点各科写拖拽类游戏时都会碰到。
- 本报告写出后，按 `docs/automation/claim-gates.json` 的说明删除了 S-64-a 门槛条目。
