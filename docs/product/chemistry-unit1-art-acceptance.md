# 化学第一单元美术与动画上线前验收清单（C1-08-o，化学-69，issue #1458，隶属 #6）

> 依据：决定 0026 第 5 条（AI 生产的美术、配音素材上线前由总监验收）、0043（视觉健康）、0052（本期占位）、`docs/product/chemistry-unit1-animation-scripts.md`。
> 本文件只是验收清单，验收结论由项目总监写在 #1458，不由化学对话自评。

## 一、验收对象（本期均为占位，0052）

| 编号 | 素材 | 代码位置 | 脚本节 |
| --- | --- | --- | --- |
| C1-03-g | 仪器用途动画 | apps/chemistry/lib/slices/u1_match/instrument_use_animation.dart | 第 1 节 |
| C1-04-i | 物理变化与化学变化动画 | apps/chemistry/lib/slices/u1_drop_select/change_animation.dart | 第 2 节 |
| C1-04-l | 物质的性质动画 | apps/chemistry/lib/slices/u1_drop_select/property_animation.dart | 第 3 节 |
| C1-08-f | 烧杯固定动画 | apps/chemistry/lib/slices/u1_safety/beaker_fix_animation.dart | 第 4 节 |
| C1-08-i | 加热试管安全动画 | apps/chemistry/lib/slices/u1_safety/heat_tube_animation.dart | 第 5 节 |
| C1-08-l | 向导烧杯四状态 | apps/chemistry/lib/slices/u1_safety/guide_beaker_states.dart | 第 6 节 |

## 二、验收项（每个动画逐项勾选）

1. 视觉健康（0043）：无每秒超过 3 次的闪烁；对比与字幕可读；单段约 30–60 秒、可跳过、可重看；约 20 分钟休息提示可关闭。
2. 安全红线：无火焰特写、烟雾、爆炸与危险动作；出现热源时安全提示条常驻；加热试管液体不超过容积三分之一。
3. 与脚本一致：分镜状态与字幕对应脚本；知识点与题库一致。
4. 引擎回退：经 S-12 封装播放，引擎缺失或加载失败时回退 widget，不崩溃。
5. 来源：占位须在 PR 描述标明「占位」；若换为 AI 生产的正式美术、配音，须重新按本清单验收。

## 三、门槛说明

- 0052 第 5、6 条：本期占位不以 S-41 为门槛；正式素材替换后须总监验收。
- 未成年人相关内容的法务复核不在本清单内，另行进行。

## 四、结论（总监填写）

| 编号 | 结论（通过/修改） | 备注 |
| --- | --- | --- |
| C1-03-g |  |  |
| C1-04-i |  |  |
| C1-04-l |  |  |
| C1-08-f |  |  |
| C1-08-i |  |  |
| C1-08-l |  |  |
