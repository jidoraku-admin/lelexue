# R7 三态传送带（升华凝华，模板 T4 变体）

依据：`../assessment.md` R7（升华凝华排序 2.5）。通用约定见 [README.md](README.md)。样板：现有 `lib/ch03_sublimation_page.dart`、`lib/ch03_sublimation_questions.dart`（数据 `ch03-sublimation-concept.json`，`s4` 类题）。同时作 3-4 学习屏只读版（配 `explain-videos.md` 的短片）。

## 1. 玩法与动手
状态图：固、液、气三个站，站间有六条路径（熔化、凝固、汽化、液化、升华、凝华）。一团「物质」停在某态；手牌是「加热」「冷却」「加压」卡（加压只作可选扩展，首版不做）。学生出牌让物质走到目标态，限步数；**限的是步数不是时间**。画面里分子间距随态变化（固紧密、液较松、气很散）。学会：六种物态变化的名称与吸放热方向；升华、凝华是固↔气的直达路径。

## 2. 文件结构与类名
- 纯逻辑 `lib/templates/t4_curve/t4_state.dart`：`enum Matter { solid, liquid, gas }`、`enum StateCard { heat, cool }`、`Matter? nextState(Matter m, StateCard c, {required bool direct})`（`direct` 表示该物质可否直达升华/凝华，数据给定）、`String changeName(Matter from, Matter to)`（熔化…凝华）、`bool reachable(Matter from, Matter to, int maxSteps, bool direct)`。
- 页面 `lib/templates/t4_curve/state_conveyor_page.dart`：`class StateConveyorPage extends StatefulWidget`（构造同 r1 骨架）；私有 `_MolecularPainter`（点阵间距随态）。
- 数据 `state_conveyor.json`：`scenes[{id, start, target, maxSteps, direct, material}]`，每个场景保证 `reachable == true`（测试校验）。

## 3. 状态管理
`_matter`、`_steps`、`_history`（可撤回上一步）、`_tier`、`_misses`；步数用完未到→提示并**回到起点重来，不扣已得**。

## 4. 共通组件与接口
`LxButton`；题库 `ch03-sublimation-concept.json` 的循环排序题保留进 R10「过关考验」，不在本页判分。

## 5. 单元测试
`nextState` 全表（含 direct 为真/假）；`changeName` 六种；`reachable` 对每个场景为真；步数耗尽的重来；撤回；数据缺键；`testWidgets`：出牌→画面分子间距 painter 参数变→到达目标→出现物态变化名称；readOnly 无步数限制。

## 6. 不累七条
①5 局可停；②一屏一团；③无计时；④同目标类型连续 ≤3；⑤连错降档（增步数）；⑥通过先肯定；⑦无社交。

## 7. 来源与许可证
玩法类型：卡牌＋路径拼接（只借类型）；原创；不新增依赖。
