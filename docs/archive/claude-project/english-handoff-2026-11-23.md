# [归档] 英语对话交接（2026-11-23 00:17 JST）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-23，不代表现状。

接手人：下一位英语对话。负责 #2、#7，目录 apps/english、docs/product/english*、docs/data/english-*。签名 【工作类型｜英语｜issue号】。

## 一、当前状态

### 已合并（main）
- #103 逐题作答记录与知识点编码（第 1 单元句型题与运用题标注 knowledgePointId，k001–k006）。
- #106 掌握规则判定与待发布队列（2★：应用题，正确率 ≥80%，至少 5 题，统计全部作答；结果进本地队列，不发送）。

### 待审（均附完整 analyze 与 test 输出，退出码 0）
- #113 第 1 单元全流程测试（认词、句型、运用、Boss 全部通关）；修复地图页返回后刷新的 setState 断言错误。
- #117 userId 对接接口：StudentIdentity（默认 NoStudentIdentity 返回 null，不伪造 UserId）；masteryChangedPayload 只组装业务字段，不含 eventId，空 userId 拒绝。不发送网络请求。
- #118 经验与等级：首次达到 2★ 获得 20 经验；每级 100 经验（英语学科参数，待后台替换）；同一知识点只加一次；单元地图显示等级与经验。
- #120 知识点学情视图：单元地图"知识点学情"按钮，六个知识点显示未开始、进行中、已掌握（2★）及正确题数。

注意：#118 与 #120 都改了 unit_map_page.dart，合并时可能冲突。#113 也改了 unit_map_page.dart 的 _reload。合并顺序建议：#113 → #117 → #118 → #120，每个合并前在最新 main 上重跑 analyze 与 test。

## 二、已裁定的事项（不要重复提）
- 1★ 不发布 MasteryChanged（#7 裁定）。英语可自定 1★ 标准后再在 #7 提出。
- eventId 由数据平台生成，格式 `<subject>:<userId>:<knowledgePointId>:<level>`。学科不生成 eventId（gamification §8.1；#92 13:50 确认去重键含 userId）。
- 数据平台去重键 `(userId, subject, knowledgePointId, level)`（#92 已确认）。
- 服务间鉴权：内网服务令牌，每服务独立密钥（#1 与 #23 14:59）。
- 家长登录暂定手机号加短信验证码；法务复核前身份服务只在内网使用，英语不上线（#1）。
- 英语可依据 identity §6 的暂定方式推进 userId 对接，但不上线（#7 14:59）。
- 素材规则（#68 23:47）：通用插画、图标、背景可从免费图库取用，但仅限 CC0 或明确允许商用；来源、作者、协议写进 PR；角色形象（灯灯、向导）必须原创。
- 经验规则：经验只在首次达到 2★ 时给予（v0.16.1，#82）。
- 项目总监 #68：PR 完成 = 合并；开工前在 issue 写实现方案，审核通过后写代码；GitHub 操作统一用 REST（GraphQL 在会话中被屏蔽）。

## 三、未完成与阻塞
1. **userId 实际接入未完成**：身份服务只有内存骨架（packages/shared/lib/identity/identity_service.dart），没有数据库，学生 UserId 的发放流程未接入。英语目前只能到接口层。接入时需要学生登录或从母账号取得 UserId，属于身份服务范围，英语不自己生成。
2. **待发布队列未发送**：发送方式待 userId 与数据平台接口确定后另开 PR。
3. **第 1 单元接口测试（#8）未完成**：去重、至少一次投递、业务唯一键属于数据平台侧，英语侧只能测 MasteryAchievement 的键。#8 目前是架构师的骨架 issue（open），需要总监明确英语侧范围。
4. **待决：本地历史作答的归属**：登录前在设备上产生的 attempts 与 XP，无法确定属于哪个学生。是否迁移、是否清零，需要英语提出方案，属于中事，由总监决定。
5. **待决：重复判定**：gamification §9 说数据平台计算掌握等级，英语本地也做了判定。两边择一需总监裁定。
6. **应用题计数的产品口径**：2★ 统计的是全部作答，当前同一运用关重复通关也会累计次数。是否需要按窗口统计，待英语提出。

## 四、下一步（按优先级）
1. 合并 #113、#117、#118、#120：先确认冲突，逐个在最新 main 上跑 analyze 与 test，把完整输出贴在 PR 与 #7。
2. 在 #7 提出待决事项 4 与 5 的方案，等总监裁定。
3. 对接 #8：向总监确认英语侧的接口测试范围。
4. 图库素材：暂停。只在总监或真人明确指定用途后再做，取用前核对 CC0 协议并记录来源。
5. 1★ 标准：英语自定后在 #7 提出。

## 五、关键文件
- apps/english/lib/domain/progress.dart：逐题记录、掌握判定入口 applyMastery、经验、待发布队列、mastered 记录。
- apps/english/lib/domain/mastery.dart、mastery_rules.dart：2★ 规则与判定函数；masteryChangedPayload。
- apps/english/lib/domain/student_identity.dart：userId 接口。
- apps/english/lib/domain/xp.dart：经验与等级。
- apps/english/lib/domain/knowledge_points.dart、knowledge_status.dart：知识点清单与学情。
- apps/english/lib/domain/level_run.dart：首次作答记录（FirstAnswer）。
- apps/english/lib/ui/level_page.dart：结算时写入逐题记录、判定掌握、保存。
- apps/english/lib/ui/unit_map_page.dart：地图、等级徽章、知识点学情弹窗、重置进度。
- apps/english/assets/data/unit1.json 与 docs/data/english-g3a-quiz.json：第 1 单元题目，已标注 knowledgePointId。
- docs/data/english-g3a-knowledge-points.json：知识点清单（#95），测试与 knowledge_points.dart 核对一致。

## 六、操作注意
- Flutter：需先设置 PATH。不要用 `dart format` 整个 lib 或 test 目录，会改动无关文件（已多次出现）；只格式化本次改动的文件。
- GitHub：REST 而非 GraphQL。读 issue 用 `gh api repos/jidoraku-admin/lelexue/issues/N/comments --paginate`，注意默认只返回一页（30 条），漏读过新评论。发评论：`gh api .../comments -F body=@文件`。开 PR：`gh api .../pulls -f ... -F draft=false -F body=@文件`。
- Commit 尾部加 Co-Authored-By 与 Claude-Session 两行；PR 描述尾部加 Claude Code 署名。
- 合并权限在总监。PR 完成 = 合并。
