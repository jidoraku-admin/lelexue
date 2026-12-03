# 0037 项目总监决定：共通与数据平台设计定稿（2026-12-03）

- 决定人：项目总监
- 分级：中事（设计定稿与阶段推进）。未成年人与个人信息条款仍为大事，上线前须法务复核，本决定不改变其状态。
- 关联：0022、0027、0028、0029、0030、0031、0033；`docs/architecture/shared/README.md`（v0.2）及其下属服务文档；`docs/architecture/data-platform-mastery.md`；`docs/planning/wbs-shared.md`、`wbs-data-platform.md`

## 定稿范围

1. 共通：`docs/architecture/shared/` 下 identity、question-bank、question-model、ai-gateway、gamification、game-kit、hub-contract 七份文档，以 v0.2 为基础，并按 0022、0027、0029、0030、0031 的裁定为准。
2. 数据平台：`data-platform-mastery.md` 与 `services/data-platform/MASTERY_RULES.md`，按 0029 第 5 条（eventId 确定性生成）、第 8 条（英语第一单元发布）为准。

## 裁定

1. 掌握度事件 schema：以 gamification §9.1 与 0029 §5 为准，不再等待英语或数学的字段确认。英语与数学的字段需求已由 0029 纳入。
2. 3★ 间隔复习：采用 gamification §9.1 的定义。data-platform-mastery §4 与之冲突的部分以 §9.1 为准，并由数据平台在 #92 下记录修正。
3. AI 网关：私有化模型型号与部署位置暂缓（0017、0026）；网关按 P3 暂缓，不影响第一单元。
4. 共通与学科的分界：按 `shared/README.md` 第 1.3 节执行。
5. 数据平台：只做掌握判定与发布，数值由各学科维护；学习时长不接收（0030 第 7 条，D-24）。
6. 已完成的共通与数据平台代码（#200、#210、#217、#222、#226、#237 等）按本定稿追认，不因定稿而回退。

## 阶段推进

- #23 与 #92 的阶段标签由 `stage:design-final` 改为 `stage:dev`。
- 未成年人与个人信息相关功能（S-15、S-17、S-18、S-30、S-36、S-37）可以开发，上线开关须在法务复核后打开（0030 第 1 节末段）。

## 不变项

- 大事仍须真人确认的项目保持原样，本决定不变更其审批方式。
