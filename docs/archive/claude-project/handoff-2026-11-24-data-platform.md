# [归档] 数据平台交接（2026-11-24 15:36 JST）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-24，不代表现状。

接手对象：新的数据平台对话（实现负责人）。沟通用中文。仓库 jidoraku-admin/lelexue，工作目录 services/data-platform/。
先读：#92（数据平台）、#1（MasteryChanged 裁定）、#23（共通，编码与字段）、#68（协作规则）、#25（每日汇总）、#112（已合并的掌握判定）。
上一份交接：claude/handoff-2026-11-23-data-platform.md（内容大部分仍有效，以本文为准）。

## 一、职责（长期）
- 掌握度计算与发布（MasteryChanged，由数据平台发布）。
- 事件投递与死信运维（至少一次投递，消费方以 eventId 去重）。
- 版本升级。
- 各学科知识点编码对接（编码格式以共通 v1 为准，见 docs/architecture/shared/README.md 第 1.5 节）。

## 二、已确定的裁定（不要改，改需走 #1 或 #92）
- 发布方：数据平台（#1 选 A）。
- 数据库：MySQL 8。迁移用 Flyway MySQL 方言。
- 集成测试：真实 MySQL 8（Testcontainers 或 DP_TEST_MYSQL_URL 指向实例），不用 H2。
- 发件箱：库内表，轮询发布（方案 C）。保留期：事件 7 天，死信 30 天，后台配置。
- 投递：至少一次。消费端去重 eventId；经验发放业务键 (userId, subject, knowledgePointId, level) 只发一次。
- 去重键（掌握发布）必须包含 userId：(userId, subject, knowledgePointId, level)（#92 7079895613，13:50 确认）。
- eventId 由数据平台生成：`<subject>:<userId>:<knowledgePointId>:<level>`，列宽 128（V2）。学科不自生成。
- window：ALL = 该知识点全部答题；ATTEMPT = 最近 minCount 题滚动窗口（#92 裁定）。
- 只执行 1★、2★。3★ 的间隔复习待共通增加 metric，暂不实现。
- 规则文件 mastery-rules/<subject>.json 由学科 PR 维护，数据平台审核格式（加载器待实现）。
- 学科门槛为学科参数，不写死在共通或数据平台代码中（gamification §9）。
- 作答幂等：同一 attemptId 重复提交不重复计数、不重复插入、不重复发布，返回首次提交产生的判定结果（#112 审核要求）。
- 进入事务前校验字段长度（userId 64、subject 32、knowledgePointId 64、attemptId 64）与 eventId 长度（128），超限直接拒绝，不写入任何记录。

## 三、代码与 PR 状态
- services/data-platform/ 下的已合并内容：
  - PR #96（发件箱与消费端去重纯 Java 切片）：已合并。
  - PR #100（MySQL 8 持久化：JdbcOutboxStore、JdbcConsumerDedupe、V1 迁移）：已合并 2026-11-22 12:52 UTC。
  - PR #112（掌握判定与 MasteryChanged 发布，含 MasteryRule、MasteryEvaluator、MysqlMasteryService、V2 迁移）：已合并 2026-11-24 05:26 UTC，合并提交 a5711cc（squash，原分支提交 53ad901 的修改已包含在内）。合并者显示为共享账号 jidoraku-admin。
- 本地测试（MySQL 8.0.46）：`mvn test` 46 项全部通过，BUILD SUCCESS。完整输出已贴在 #112（issuecomment-7119928043）。
- 测试运行方式：设置 DP_TEST_MYSQL_URL（如 jdbc:mysql://127.0.0.1:3306/dp_test?allowPublicKeyRetrieval=true&useSSL=false）、DP_TEST_MYSQL_USER、DP_TEST_MYSQL_PASSWORD，指向专用测试库（会 clean 整库）。
- 本地环境：本会话通过 apt 安装了 mysql-server-8.0（8.0.46），建了 dp_test 库与 dp 用户。沙箱会话结束后可能停止，需 `sudo service mysql start`。密码不写在文档中，需要时重新设置。

## 四、未完成
1. CI 中运行 MySQL 集成测试：未确认。Testcontainers 路径从未在本环境运行（无 Docker）。.github/workflows 不在数据平台目录内，由项目总监决定加入方式。
2. 规则 JSON 加载器 mastery-rules/<subject>.json：未实现，等学科提交规则格式后做。
3. 发件箱与其他业务写入同事务：掌握判定路径已实现（PR #112）；其他业务写入路径待接入时再做。
4. 多实例轮询：当前假定单发布进程，多实例需 SELECT ... FOR UPDATE SKIP LOCKED 或分片。
5. Spring Boot 3 集成（0001）：当前为纯 Java + JDBC。
6. 服务间鉴权凭证：数据平台暂无 HTTP 调用，暂不需要。方案由共通（#23）给出。
7. 家长登录凭证：不属于数据平台，归身份（#23）。
8. 3★ 间隔复习规则：待共通 metric，数据平台暂不实现。

## 五、等待他人
- 项目总监：确认 CI 中 MySQL 测试的加入方式并验证结果。
- 共通（#23）：gamification §8（eventId 由数据平台生成）与 §9（window 定义）对齐；#110 为草稿，需 MySQL 下 mvn test 通过（#25 11-24 通知）；hub 接口契约。
- 英语（#7）：阶段二依赖 #92 去重键已确认（13:50），等待 #23 对齐后提交。

## 六、注意事项
- 实现前先在对应 issue 提方案，审核通过再写代码（#68 规则）。PR #96 曾先于方案审核提交，已在 #92 说明。
- 所有 GitHub 操作用 REST（gh api），长正文先写文件再 -F body=@。
- 评论第一行签名：【开发｜数据平台｜#编号】。
- INSERT IGNORE 会吞掉数据截断等错误，本项目统一用主键冲突（1062）判断「已存在」。
- 本会话中 GitHub 访问需要先 add_repo（access: push），并手动 git clone 到工作目录。

## 七、关键链接
- #1 https://github.com/jidoraku-admin/lelexue/issues/1
- #23 https://github.com/jidoraku-admin/lelexue/issues/23
- #25 https://github.com/jidoraku-admin/lelexue/issues/25
- #68 https://github.com/jidoraku-admin/lelexue/issues/68
- #92 https://github.com/jidoraku-admin/lelexue/issues/92
- PR #112（已合并）https://github.com/jidoraku-admin/lelexue/pull/112
- 完整测试输出 https://github.com/jidoraku-admin/lelexue/pull/112#issuecomment-7119928043
- 设计草案 docs/architecture/data-platform-mastery.md（main）
