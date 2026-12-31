# 纠错评价入口与后台审核（共通，依据决定 0092）

## 1. 数据
表 feedback（identity 库迁移 V10__feedback.sql）：id、created_at、account_id（仅用于限频去重，审核接口不返回）、submitter_role（teacher/student/parent，服务端按会话账号类型判定：CLASS_OR_INSTITUTION=老师）、age_band（学生才有，小学/初中）、target_kind（video/game）、subject（english/math/chinese/physics/chemistry/shared）、unit、lesson、target_id（片名或玩法 id）、position_sec（视频，可空）、kind（correction 纠错/rating 评价）、wrong_target（错的地方：元素 id，点选得到）、wrong_kind（错在哪：枚举 wrong_answer、wrong_char_or_pinyin、wrong_picture_sound、unclear、other）、expected（应该是什么，必填：候选答案点选或短句≤100；学生可选 unsure=我不确定，后台标注「提交人不确定正确答案」；老师不可选 unsure）、textbook_page（可空，老师填）、reasons[]（评价理由枚举，评价至少 1 项）、rating（good/ok/bad，仅评价）、scene_id（视频当时画面标识或游戏状态标识）、recent_ops[]（游戏最近至多 5 步：类型与选项编号）、evidence_complete（服务端算：纠错有 wrong_target+wrong_kind+位置；评价有 reasons+位置）、category（枚举：content_error 内容错误、picture_sound 画面或声音问题、too_hard_easy 太难或太简单、not_fun 不好玩、bug 卡住或打不开、other 其他）、text（可选，≤200）、app_version、status（new/adopted/rejected/duplicate/done）、adopt_note、owner（科目或 shared）、reviewed_by、reviewed_at。
最小化：不存姓名、电话、照片、录音；text 含 11 位手机号、18 位证件号形态时拒收（400 pii_suspected）。rejected/duplicate 90 天后清理。

## 2. 接口（/api/identity，仍须服务密钥）
- POST /feedback：学生或家长会话令牌；body 同上字段；每账号每天 ≤10 条；同位置同类别同账号去重（返回 200 已收到，不新增）。成功回 {id}。
- GET /admin/feedback?status=&subject=&category=&submitter_role=&page=：运营令牌 X-Lelexue-Operator-Token；返回不含 account_id；默认排序：老师的 content_error 在前，其余按时间倒序。
- PUT /admin/feedback/{id}/decision：body {decision: adopted|rejected|duplicate, note, owner}；adopted 须有 note 与 owner。
- GET /admin/feedback/adopted?status=adopted：供导出脚本，运营令牌。
- PUT /admin/feedback/{id}/done：标已处理。
非运营会话一律 403（同 playtime-config）。

实现约定（S-72-a，services/identity，FeedbackService / FeedbackController）：
- JSON 字段用小驼峰：targetKind、subject、unit、lesson、targetId、positionSec、kind、wrongTarget、wrongKind、expected、textbookPage、reasons[]、rating、sceneId、recentOps[{type,option}]（≤5）、category、text、appVersion。请求体里没有身份字段，提交人身份按会话账号类型判定（STUDENT=student，PARENT=parent，CLASS_OR_INSTITUTION=teacher），运营会话提交回 403。学生的 ageBand 由其学段得出（primary=小学，其余=初中）。
- POST 新增回 201 {id}，同账号同目标同位置（positionSec 与 sceneId）同类别同种类重复回 200 {id}，重复不占每日额度；超每日 10 条（按 UTC 日）回 429 rate_limited。
- 错误码：pii_suspected（text、expected、textbookPage 含手机号或证件号形态，数字间的空格与横线先去掉再查）、evidence_missing（纠错缺 wrongTarget 或 expected，老师 expected=unsure；评价缺 rating、reasons 或位置）、其余格式错误回 400 bad_request。纠错缺 wrongKind 或位置时仍收下，evidenceComplete=false。textbookPage 只收老师的。
- GET /admin/feedback 回 {items,page,pageSize,total}，每页 50，筛选参数 status、subject、category、submitter_role，排序同第 6 节；条目不含账号；expected 为 unsure 时 expected 回空、expectedUnsure=true（后台标「提交人不确定正确答案」）。
- PUT decision 的 note ≤200 字；adopted 的 owner 必须是科目或 shared；done 之后不可再改判。GET /admin/feedback/adopted?status=adopted（默认；可写 adopted,done 供导出脚本把已处理移到文末）回 {items}。
- 运营令牌无效、缺失、非运营一律 403。rejected/duplicate 在审核列表读取时顺带清理满 90 天的。
- 老师会话此前签发失败（identity_session.kind 仅 VARCHAR(16)，放不下 CLASS_OR_INSTITUTION），V10 一并加宽到 32。

## 3. 客户端
- packages/shared/lib/feedback/：FeedbackButton 与 FeedbackSheet（类别下拉、一句话、隐私提示、提交成功/失败/超限提示）、FeedbackContext（科目、单元、课、目标 id、片内秒数）、FeedbackClient（走 Identity 客户端，接口可替换为测试用假实现）。视频页入口取当前播放秒数；提交时不中断播放（先暂停，关闭后可继续）。
- 挂载：共通先挂 story_film 页与 game_kit 壳；各科把 context 传入（科目、单元、课、玩法 id）。
- apps/hub 运营审核页：运营登录（沿用 registerOperator 建立的账号）后进入；列表、按科目/类别/状态筛选、采用/不采用/重复三个按钮、导出按钮。学生与家长界面无入口；列表显示提交人身份并可筛选，老师的内容错误置顶。

## 4. 导出与改进
scripts/feedback/export_adopted.py：读 GET /admin/feedback/adopted，按 owner 写 docs/feedback/adopted/<科目>.md（条目：id、位置、类别、原文、怎么改），不含账号；已处理条目移到文末「已处理」。各科开发泳道每轮先读本科清单。

## 5. 隐私与可迁移
不公开展示；不发给 AI 网关或外部服务；存储走 identity 现有数据库配置（0077）；学校试用开始前文案与条款法务复核（0048、0092 第 9 条）。

## 7. 模板提示（决定 0092 第 15 条）
- FeedbackSheet 用填空句模板，空格为点选（下拉或按钮），不提供空白输入框；纠错句「这里的＿＿错了，应该是＿＿」、评价句「我觉得这一段＿＿，因为＿＿」；学生版短句加图标，老师版多「依据：教材第＿＿页」。
- 各科通过 FeedbackTemplatePack（共通定接口，数据由各科提供）给出本科常见错误项：语文字/拼音，英语发音/拼写，数学算式/得数，物理化学实验步骤/单位；换版本只换数据。
- 每种模板带一个好例子，点开查看，以浮层展示，不遮操作区与字卡。

## 6. 依据与自动位置（决定 0092 第 10～14 条）
- 自动带：视频=暂停秒数+画面标识；游戏=课、题或关卡 id、状态标识、最近至多 5 步操作（只记类型与选项编号）。不存截图、不存自由文字操作。
- 纠错：必填 wrong_target（点选）、wrong_kind 与 expected（或学生的 unsure）；评价：必填至少 1 个 reasons 且有位置，不能只打星。缺则界面先提示，服务端仍缺则 400 evidence_missing。
- 低年级以点选完成，文字可选；老师可填 textbook_page。
- 后台列表显示依据是否齐全；排序：老师内容错误 > 依据齐全 > 其他，同级按时间倒序。

## 8. 联调记录（S-72-e，2026-12-24，部分完成）
- 云端槽没有可用的 MySQL（本机 mysqld 初始化需审批，docker 不可用），未能起本地 identity 服务跑「学生提交→运营审核采用→导出清单」「老师提交内容错误置顶」两条真实路径；这两条仍待在装有 MySQL 的机器上按 services/identity/LOCAL.md 跑，S-72-e 因此只算部分完成。
- 按接口代码逐项核对导出链路，发现缺陷并已修（scripts/feedback/export_adopted.py）：
  1. 服务 GET /admin/feedback/adopted 回小驼峰（targetId、positionSec、sceneId、submitterRole、adoptNote），脚本只认下划线，导出清单的位置、身份、怎么改会全空；现 unwrap 时统一转成下划线，并加了按服务实际字段形状的测试。
  2. 脚本请求不带服务密钥头，会被 identity 拒绝 401；现读环境变量 LELEXUE_CALLER、LELEXUE_SERVICE_KEY 带上 X-Lelexue-Caller / X-Lelexue-Service-Key。

## 9. 联调记录（S-72-e，2026-12-30，补完）
- 本轮云端槽的 identity 测试库（MySQL，Flyway V1～V12）可用，`mvn -o test -Dtest=FeedbackApiTest` 14 项全过（真库，非内存假实现）。
- 路径一「学生提交→运营审核采用→导出清单」：`studentSubmitsAndRoleIsDecidedByServer`、`decisionFlowAdoptedThenDoneAndExportList` 覆盖提交、采用（须填怎么改与归属）、/adopted 列表、标已处理后从列表移走。导出脚本侧用服务实际小驼峰字段形状的样例 JSON 测试（scripts/feedback 下测试通过），不含账号。
- 路径二「老师提交内容错误置顶」：`adminViewHasNoAccountAndTeacherContentErrorComesFirst` 通过：老师内容错误排第一，依据齐全排在不齐全前，审核接口无账号字段。
- 未做：脚本直连真实运行中的 identity 进程（需起服务与运营令牌），留给有常驻服务的机器顺带验证；未发现新缺陷。
