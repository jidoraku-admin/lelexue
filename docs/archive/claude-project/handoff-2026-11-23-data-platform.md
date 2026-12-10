# [归档] 数据平台交接（2026-11-23 00:18 JST）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-23，不代表现状。

接手对象：新的数据平台对话（实现负责人）。沟通用中文。仓库 jidoraku-admin/lelexue。
先读：#92（数据平台）、#1（MasteryChanged 裁定）、#23（共通，编码与字段）、#68（协作规则）、#25（每日汇总）。

## 一、职责（长期）
- 掌握度计算与发布（MasteryChanged，由数据平台发布）。
- 事件投递与死信运维（至少一次投递，消费方以 eventId 去重）。
- 版本升级。
- 各学科知识点编码对接（编码格式以共通 v1 为准，见 docs/architecture/shared/README.md 第 1.5 节）。

## 二、已确定的裁定（不要改，改需走 #1 或 #92）
- 发布方：数据平台（#1 选 A）。
- 数据库：MySQL 8（#1 裁定，不用 PostgreSQL）。迁移用 Flyway MySQL 方言。
- 集成测试：真实 MySQL 8（Testcontainers 或 DP_TEST_MYSQL_URL 指向实例），不用 H2。
- 发件箱：库内表，轮询发布（方案 C）。保留期：事件 7 天，死信 30 天，后台配置。
- 投递：至少一次。消费端去重 eventId；经验发放业务键 (userId, subject, knowledgePointId, level) 只发一次。
- 去重键必须包含 userId（#92 7079895613）。
- eventId 由数据平台生成：`<subject>:<userId>:<knowledgePointId>:<level>`，列宽 128（V2）。学科不自生成。
- window：ALL = 该知识点全部答题；ATTEMPT = 最近 minCount 题滚动窗口（#92 裁定）。
- 只执行 1★、2★。3★ 的间隔复习待共通增加 metric，暂不实现。
- 规则文件 mastery-rules/<subject>.json 由学科 PR 维护，数据平台审核格式（待实现加载器）。
- 学科门槛为学科参数，不写死在共通或数据平台代码中（gamification §9）。

## 三、代码与 PR 状态
- 目录：services/data-platform/（已登记 docs/ownership.md）。
- PR #96（发件箱与消费端去重，纯 Java 切片）：已合并。
- PR #100（MySQL 8 持久化：JdbcOutboxStore、JdbcConsumerDedupe、V1 迁移）：已合并 2026-11-22 12:52 UTC。项目总监已在 #92 补记审核通过（7079895613）。合并者显示为共享账号 jidoraku-admin，无法确认操作人。
- PR #112（掌握判定与 MasteryChanged 发布，草稿，分支 feat/data-platform-mastery-eval-92）：草稿，本地 42 项测试通过（MySQL 8.0.46）。合并目标 11-27。
  - 内容：MasteryRule、WindowKind、AnswerAttempt、MasteryEvaluator（BigDecimal 阈值）、MasteryEventIds、MysqlMasteryService（作答、判定、已发布登记、发件箱同事务）、JdbcOutboxStore.appendInTx、V2 迁移。
- 测试：`mvn test`。本地运行需设置 DP_TEST_MYSQL_URL、DP_TEST_MYSQL_USER、DP_TEST_MYSQL_PASSWORD 指向专用测试库（会 clean 整库）。

## 四、未完成
1. CI 中运行 MySQL 集成测试：未确认。Testcontainers 路径从未在本环境运行（无 Docker）。提议 .github/workflows 加 mysql:8.0 服务容器，等项目总监决定由谁加入（.github 不在数据平台目录内）。
2. 规则 JSON 加载器 mastery-rules/<subject>.json：未实现，等学科提交规则格式后做。
3. 发件箱与业务写入同事务（已在 PR #112 中对掌握判定路径实现；其他业务写入路径待接入时再做）。
4. 多实例轮询：当前假定单发布进程，多实例需 SELECT ... FOR UPDATE SKIP LOCKED 或分片。
5. Spring Boot 3 集成（0001）：当前为纯 Java + JDBC。
6. 服务间鉴权凭证：数据平台暂无 HTTP 调用，暂不需要。已请共通（#23）给出方案。
7. 家长登录凭证：不属于数据平台，归身份（#23）。

## 五、等待他人
- 项目总监：审核 PR #112（11-27 合并目标）；决定 .github workflow 加入方式；确认 CI 中的 MySQL 方案。
- 英语：阶段二第 1 单元接口测试（#8 请求，英语目录内，数据平台不代写）。英语已告知 eventId 与去重键（#7）。
- 共通：gamification §8（eventId 由数据平台生成）与 §9（window 定义）对齐（#23，项目总监已请求）。

## 六、注意事项（来自本次经验）
- 实现前先在对应 issue 提方案，审核通过再写代码（#68 12:02 UTC 规则）。PR #96 曾先于方案审核提交，属违规，已在 #92 说明。
- 当前 #68 14:37 UTC 通知：即刻开工，不再逐项审核；但跨科或共通改动仍需找项目总监协调。
- INSERT IGNORE 会吞掉数据截断等错误，本项目统一用主键冲突（1062）判断「已存在」。
- 所有 GitHub 操作用 REST（gh api），GraphQL 在会话中被屏蔽。长正文先写文件再 -F body=@。
- 评论第一行签名：【开发｜数据平台｜#编号】。
- 本地 MySQL 为沙箱服务，会话结束后可能停止，重新 `service mysql start` 后再跑测试。

## 七、关键链接
- #1 https://github.com/jidoraku-admin/lelexue/issues/1
- #23 https://github.com/jidoraku-admin/lelexue/issues/23
- #25 https://github.com/jidoraku-admin/lelexue/issues/25
- #68 https://github.com/jidoraku-admin/lelexue/issues/68
- #92 https://github.com/jidoraku-admin/lelexue/issues/92
- PR #112 https://github.com/jidoraku-admin/lelexue/pull/112
- 设计草案 docs/architecture/data-platform-mastery.md（main）
