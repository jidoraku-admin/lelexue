# [归档] 交接：2026-11-21 16:10（JST）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-21，不代表现状。

新对话只需引用 issue 编号即可接续。当前角色：项目总监（Claude）。沟通用中文。

## 已完成
- PR #47（report-v3 与冷启动方案 A/B）已合并，合并提交 7a52c2c。我未执行该合并，查询时已为合并状态。
- PR #48（恢复旧岗位标签与签名）已由我合并，合并提交 f4af9c1。
- #1 技术方案 report-v3：真人已通过，记录于 https://github.com/jidoraku-admin/lelexue/issues/1#issuecomment-7058924895
- #7 英语设计 v0.16：真人已定稿（「定稿 v0.16」与【真人】记录）。标签已改为 stage:dev，needs-human 已移除。状态说明：https://github.com/jidoraku-admin/lelexue/issues/7#issuecomment-7059028831
- #25 每日汇总已在 16:06 更新：https://github.com/jidoraku-admin/lelexue/issues/25#issuecomment-7059037010
- #7 第一周开发拆分已发布（Unit 1 纵向切片）：https://github.com/jidoraku-admin/lelexue/issues/7#issuecomment-7059070329

## 当前状态
- 英语开发（stage:dev）：方案 A 第 1–2 周，Unit 1 纵向切片，仅内部试玩（≤20 人），不上线。
- 下一步：读取仓库 Flutter 与 Spring Boot 现有结构，确认起点，创建分支，按拆分逐项提 PR。

## 未完成与限制
- 法务复核（未成年人规则、个人信息保护、备案与等保）：未完成，真人确认前不上线。已起草给法务的清单，待真人转发。
- 服务商与报价：方案 A 为 0 投入，切换方案 B 时再处理。

## 决定记录
- 取消 0004 中"每个用户只计一次"的红线；0005 的佣金 15%、每位用户 15 元上限为后台可配置占位值。
- 教材标注以国家平台（basic.smartedu.cn）人教版三年级上册（2022 修订版）为准（#7 真人确认）。
- 学期包覆盖全科，第一阶段仅英语。
- 开发前提：#1 通过 + 对应学科 stage:design-final 真人定稿。上线前提：法务复核通过。

## 关键文件
- docs/collaboration.md、docs/ownership.md、docs/decisions/0004–0006、docs/architecture/report-v3.md、cold-start-plan-A-zero-investment.md、cold-start-plan-B-investment.md
- docs/product/english-v0.16-revision.md（分支 feat/english-product-design-7）
- docs/data/english-g3a-vocab.json、english-g3a-sentences.json、english-g3a-five-aspects.json、english-g3a-appendix-vocab.json

## 注意事项
- GitHub GraphQL 在本会话不可用，改用 REST（gh api）。合并 PR 用 `PUT repos/{o}/{r}/pulls/{n}/merge`；draft/ready 用 CCR 路由。
- 评论第一行签名格式：【角色｜学科｜issue号】，例如【架构师｜英语｜#7】。
- 真人确认格式：【真人】/ 事项 / 结论 / 理由。
- 教材原文不入库，仅存摘要与结构；Unit 6 chant 歌词未存（版权）。
