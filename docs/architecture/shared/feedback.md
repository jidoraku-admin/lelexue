# 纠错评价入口与后台审核（共通，依据决定 0092）

## 1. 数据
表 feedback（identity 库迁移 V10__feedback.sql）：id、created_at、account_id（仅用于限频去重，审核接口不返回）、submitter_role（teacher/student/parent，服务端按会话账号类型判定：CLASS_OR_INSTITUTION=老师）、age_band（学生才有，小学/初中）、target_kind（video/game）、subject（english/math/chinese/physics/chemistry/shared）、unit、lesson、target_id（片名或玩法 id）、position_sec（视频，可空）、category（枚举：content_error 内容错误、picture_sound 画面或声音问题、too_hard_easy 太难或太简单、not_fun 不好玩、bug 卡住或打不开、other 其他）、text（≤200）、app_version、status（new/adopted/rejected/duplicate/done）、adopt_note、owner（科目或 shared）、reviewed_by、reviewed_at。
最小化：不存姓名、电话、照片、录音；text 含 11 位手机号、18 位证件号形态时拒收（400 pii_suspected）。rejected/duplicate 90 天后清理。

## 2. 接口（/api/identity，仍须服务密钥）
- POST /feedback：学生或家长会话令牌；body 同上字段；每账号每天 ≤10 条；同位置同类别同账号去重（返回 200 已收到，不新增）。成功回 {id}。
- GET /admin/feedback?status=&subject=&category=&submitter_role=&page=：运营令牌 X-Lelexue-Operator-Token；返回不含 account_id；默认排序：老师的 content_error 在前，其余按时间倒序。
- PUT /admin/feedback/{id}/decision：body {decision: adopted|rejected|duplicate, note, owner}；adopted 须有 note 与 owner。
- GET /admin/feedback/adopted?status=adopted：供导出脚本，运营令牌。
- PUT /admin/feedback/{id}/done：标已处理。
非运营会话一律 403（同 playtime-config）。

## 3. 客户端
- packages/shared/lib/feedback/：FeedbackButton 与 FeedbackSheet（类别下拉、一句话、隐私提示、提交成功/失败/超限提示）、FeedbackContext（科目、单元、课、目标 id、片内秒数）、FeedbackClient（走 Identity 客户端，接口可替换为测试用假实现）。视频页入口取当前播放秒数；提交时不中断播放（先暂停，关闭后可继续）。
- 挂载：共通先挂 story_film 页与 game_kit 壳；各科把 context 传入（科目、单元、课、玩法 id）。
- apps/hub 运营审核页：运营登录（沿用 registerOperator 建立的账号）后进入；列表、按科目/类别/状态筛选、采用/不采用/重复三个按钮、导出按钮。学生与家长界面无入口；列表显示提交人身份并可筛选，老师的内容错误置顶。

## 4. 导出与改进
scripts/feedback/export_adopted.py：读 GET /admin/feedback/adopted，按 owner 写 docs/feedback/adopted/<科目>.md（条目：id、位置、类别、原文、怎么改），不含账号；已处理条目移到文末「已处理」。各科开发泳道每轮先读本科清单。

## 5. 隐私与可迁移
不公开展示；不发给 AI 网关或外部服务；存储走 identity 现有数据库配置（0077）；学校试用开始前文案与条款法务复核（0048、0092 第 9 条）。
