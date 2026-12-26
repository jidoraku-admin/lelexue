# 个人数据清单与保留期配置（S-74-a）

> 依据：`docs/school-trial/legal-review-checklist.md` 第 1 节、`docs/school-trial/account-data-lifecycle-rows.md` 行 A（PR #6763）、决定 0077 第 4 条。
> 本文是机器可读清单：第 1 节的表由 `scripts/ops/check_data_inventory.py` 校验（CI：`.github/workflows/data-inventory.yml`）。新增迁移表而本清单没有时，CI 报错。
> 保留期规则：每项的「保留期配置项」是环境变量名；**未配置即不删**（缺省不删，不写死数值）。具体天数与删除后是否保留审计，一律【待律师定】。上线前仍须真人确认与法务复核（硬性规则 3），本文不进入上线开关。
> 个人信息标记：是＝含用户编号或可关联到学生；否＝全站配置或仅技术数据。

## 1. 数据库表（逐表对应迁移文件）

<!-- inventory:tables -->
| 表 | 服务 | 迁移 | 内容 | 用途 | 个人信息 | 保留期配置项 |
| --- | --- | --- | --- | --- | --- | --- |
| identity_account | identity | V1,V2,V3,V6,V8 | 账号类型、登录名、家长编号、席位、口令摘要、学段、出生年份 | 登录与身份、未成年人模式判定 | 是 | LELEXUE_RETENTION_IDENTITY_ACCOUNT_DAYS |
| identity_birth_year_audit | identity | V6 | 出生年份变更记录 | 变更留痕 | 是 | LELEXUE_RETENTION_IDENTITY_BIRTH_YEAR_AUDIT_DAYS |
| identity_login_audit | identity | V4 | 登录成败时间、用户编号、来源 IP | 安全审计 | 是 | LELEXUE_RETENTION_IDENTITY_LOGIN_AUDIT_DAYS |
| identity_session | identity | V5,V10 | 会话令牌与到期时间 | 保持登录 | 是 | LELEXUE_RETENTION_IDENTITY_SESSION_DAYS |
| identity_guardian_consent | identity | V7 | 家长、学生、事项、同意或撤回、时间（只追加） | 监护人同意证明 | 是 | LELEXUE_RETENTION_IDENTITY_GUARDIAN_CONSENT_DAYS |
| identity_password_reset_audit | identity | V8 | 家长口令重置记录 | 安全审计 | 是 | LELEXUE_RETENTION_IDENTITY_PASSWORD_RESET_AUDIT_DAYS |
| identity_playtime_config | identity | V9 | 全站每日时长上限与提醒提前量 | 防沉迷配置 | 否 | 无（全站配置，不是个人数据） |
| identity_entitlement | identity | V1 | 席位与权益 | 权益判定 | 是 | LELEXUE_RETENTION_IDENTITY_ENTITLEMENT_DAYS |
| identity_feedback | identity | V10 | 纠错与评价反馈、提交人身份、账号（限频去重） | 内容纠错 | 是 | LELEXUE_RETENTION_IDENTITY_FEEDBACK_DAYS（现有：不采用的 90 天后清理） |
| identity_account_deletion_audit | identity | V12 | 删除时间、操作者、目标用户编号（S-74-b，不记内容） | 删除留痕 | 是 | LELEXUE_RETENTION_IDENTITY_ACCOUNT_DELETION_AUDIT_DAYS（删除后是否保留【待律师定】） |
| mastery_attempt | data-platform | V1,V2 | 用户编号、科目、知识点、是否答对、题型、时间 | 掌握度计算 | 是 | LELEXUE_RETENTION_MASTERY_ATTEMPT_DAYS |
| mastery_published | data-platform | V2 | 掌握度事件（达到几星） | 发布给消费方 | 是 | LELEXUE_RETENTION_MASTERY_PUBLISHED_DAYS |
| outbox_event | data-platform | V1,V2,V4 | 待投递事件 | 可靠投递 | 是 | 现有 RetentionPolicy（消息保留期由后台配置） |
| consumer_processed_event | data-platform | V1,V2 | 已处理事件编号 | 幂等去重 | 否 | 随 outbox_event |
| consumer_grant | data-platform | V1,V2 | 事件消费授予记录 | 幂等与对账 | 是 | LELEXUE_RETENTION_CONSUMER_GRANT_DAYS |
| analytics_event | data-platform | V3 | 事件类型、单元、白名单属性、用户编号（目前仅英语） | 学习分析 | 是 | LELEXUE_RETENTION_ANALYTICS_EVENT_DAYS |
| progress_snapshot | data-platform | V6 | 学习进度快照（换设备恢复） | 进度取回 | 是 | LELEXUE_RETENTION_PROGRESS_SNAPSHOT_DAYS |
| referral_reward | data-platform | V5 | 推荐奖励记录 | 推荐奖励 | 是 | LELEXUE_RETENTION_REFERRAL_REWARD_DAYS |
| account_deletion_audit | data-platform | V7 | 删除时间、操作者、目标用户编号、删除行数（D-32，不记内容） | 删除留痕 | 是 | LELEXUE_RETENTION_ACCOUNT_DELETION_AUDIT_DAYS（删除后是否保留【待律师定】） |
<!-- /inventory:tables -->

## 2. 本地存储键（设备上，`shared_preferences` 或系统安全存储）

学科进度键统一为 `lelexue.progress.<科目>.<用户编号>.<范围>`（`packages/shared/lib/progress/persistent_progress_storage.dart`）。本地数据留在设备上，随退出登录、卸载或 S-74-b 的「下次登录清除」处理；不设服务端保留期。

| 键或范围 | 位置 | 用途 | 个人信息 | 清除时机 |
| --- | --- | --- | --- | --- |
| lelexue.session.token | apps/hub/lib/session_store.dart | 会话令牌（Web 本地存储，移动端系统安全存储） | 是 | 退出登录 |
| lelexue.session.expiresAt | apps/hub/lib/session_store.dart | 会话到期时间 | 是 | 退出登录 |
| lelexue.session.userId | apps/hub/lib/session_store.dart | 登录用户编号（不透明编号），账号被删后据此清除本机数据（S-74-b） | 是 | 退出登录；账号删除后 |
| lelexue.edition.`<用户>`\|`<科目>` | apps/hub/lib/edition_store.dart | 教材版本选择 | 是 | 退出登录或删除账号后 |
| lelexue.progress.*.edition | apps/hub/lib/edition_store.dart | 教材版本选择（进度存储副本） | 是 | 同上 |
| lelexue.progress.*.hub.daily-task | apps/hub/lib/daily_task_card.dart | 每日任务完成记录 | 是 | 同上 |
| lelexue.progress.*.growth | packages/shared、apps/chinese、apps/physics | 成长记录（经验、徽章） | 是 | 同上 |
| lelexue.progress.chemistry.*.learn | apps/chemistry/lib/learn/learn_progress.dart | 化学学习进度 | 是 | 同上 |
| lelexue.progress.chemistry.*.challenge | apps/chemistry/lib/learn/challenge_progress.dart | 化学挑战进度 | 是 | 同上 |
| lelexue.progress.chinese.*.review-book | apps/chinese/lib/domain/review_book.dart | 语文错题本 | 是 | 同上 |
| lelexue.progress.physics.*.review-book | apps/physics/lib/review/review_loader.dart | 物理错题本 | 是 | 同上 |
| lelexue.progress.physics.*.chapters | apps/physics/lib/core/chapter_progress.dart | 物理章节进度 | 是 | 同上 |
| lelexue.progress.english.*.english.read_along_score | apps/english/lib/ui/read_along_score_page.dart | 跟读得分（只存分数，不存录音） | 是 | 同上 |
| english.feedback.queue | apps/english/lib/data/feedback_queue.dart | 待上传的反馈队列 | 是 | 上传成功后；退出登录 |
| english.collection.chestOpened.v1 | apps/english/lib/data/collection_store.dart | 宝箱开启记录 | 否 | 卸载 |
| english.collection.chestDecorations.v1 | apps/english/lib/data/collection_store.dart | 装饰收集 | 否 | 卸载 |
| english.dailyplan.v1 | apps/english/lib/data/daily_plan_store.dart | 每日计划 | 否 | 卸载 |
| english.analytics.pending | apps/english/lib/data/analytics_recorder.dart | 待上报的埋点队列 | 是 | 上报成功后；撤回同意时清空（行 D） |
| english.firstExperience.done.v1 | apps/english/lib/data/first_launch_store.dart | 首次体验已完成标记 | 否 | 卸载 |
| english.screen_time_usage | apps/english/lib/domain/screen_time_usage_store.dart | 本机使用时长 | 否 | 卸载 |

## 3. 缺省与待办

- 保留期配置项本次只登记名称，identity 侧的登录审计、已处理反馈（rejected/duplicate/done）、过期会话已由 S-74-e 的 `RetentionService` 读取并每日清理（cron 可用 `LELEXUE_RETENTION_CRON` 覆盖）；未配置或非正整数的项不清理并告警。其余 identity 表尚未接线。
- 账号数据删除（S-74-b，`DELETE /api/identity/students/{id}/data`，运营令牌或母账号会话加口令二次确认）与导出（S-74-c）以本清单为范围；删除一次事务内清理 identity 侧该学生的账号、会话、登录审计、监护人同意、出生年份变更、反馈，只留删除审计。同意证明是否保留【待律师定】。学科本地存储「下次登录清除并提示」已接线：身份服务 `GET /api/identity/students/{id}/deleted`（无需登录，只返回布尔值）告知账号是否已删；hub 启动恢复会话时若会话失效且账号已删，由 `LocalDataEraser`（packages/shared/lib/identity/local_data_eraser.dart）清除该用户的 `lelexue.progress.*.<用户>.*`、`lelexue.edition.<用户>|*` 与 `english.feedback.queue`、`english.analytics.pending`，并在登录页提示。查询失败时保留令牌与用户编号，下次启动再查。
- 本地键以各科代码为准（本次逐文件核对，未做自动扫描）；新增键须同步登记第 2 节，CI 只校验第 1 节的表。
