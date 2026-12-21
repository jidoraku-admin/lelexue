# R4 窗外列车（P4 参照物，模板 T1）

依据：`../assessment.md` R4（P4 2.5）；同时作 1-2 学习屏只读版。通用约定见 [README.md](README.md)。

## 1. 玩法与动手
车窗里能看到站台、另一列车和树。学生点选参照物（站台／本车厢／对面列车），画面中被观察物体的相对运动方向与快慢随之变化；每个场景给目标「让红色行李看起来不动」或「让对面列车看起来向后退」，学生选对参照物完成。学会：运动是相对于参照物的，同一物体选不同参照物结论不同。错了只提示「以本车厢为参照时它是静止的」之类原因。

## 2. 文件结构与类名
- `lib/templates/t1_param/frame_window_page.dart`：`class FrameWindowPage extends StatefulWidget`，构造 `({super.key, this.sceneId, this.mode = TemplateMode.practice, this.onDone, this.source})`；私有 `_WindowPainter`。
- 纯逻辑 `lib/templates/t1_param/t1_frame.dart`：`double relativeVelocity(double objV, double refV)`（= objV − refV）、`String motionWord(double rel, {double eps = 0.01})`（返回 `still/forward/backward`）、`bool frameHit(FrameScene s, String chosenRef)`。
- 数据 `assets/pep/g8a/data/frame_window.json`：`scenes[{id, objects[{id,label,velocity}], refs[{id,label,velocity}], target{objectId, expect:still/forward/backward}, explain}]`；场景由 `ch01-p4-frame.json` 的题改写（该文件含 `FrameQuestion(prompt,options,correctIndex)` 选择题，**仅作场景素材参考**）。

## 3. 状态管理
`_refId`（当前选的参照物）、`_tier`、`_misses`、`_solved`；画面速度由纯逻辑算，动画用 `AnimationController` 循环位移（只读，不累计）。

## 4. 共通组件与接口
`LxButton`、`LxEmptyState`；题库：不新增接口，旧 `P4FramePage({required questions, source})`（`lib/p4_frame_page.dart:60`）保留到验收通过。

## 5. 样板
`Ch01LabPuzzlePage` 的 source 注入与降档；画面反馈即知识，同 `ch01_observation_page` 的调档对照。

## 6. 单元测试
`relativeVelocity`/`motionWord` 边界（同速度→still）；`frameHit` 对每个场景至少有一个正确参照物（数据校验）；数据缺键；`testWidgets`：切换参照物→画面文字提示变化→命中→`onDone` 一次；错选有原因提示可再试；readOnly 无目标文案、`onDone` 零调用；降档。

## 7. 不累七条
①5 场景可停；②一屏一窗；③无计时扣分；④同一场景模板连续 ≤3，数据 `order` 校验；⑤连错降档；⑥通过先肯定；⑦无社交。

## 8. 来源与许可证
玩法类型：视角切换类解谜（只借类型）；原创；不新增依赖。
