# 共享身份 identity（接口草案 v0.3）

> 负责：共通对话（#23）。状态：v0.3 修订稿（家长登录按 0019 改版，新增第 9 节），stage:design，待项目总监定稿。
> 身份模型以英语设计为准（#7，2026-11-20 留言第 1、5 条；真人 #23 回复确认）。

## 1. 账号类型

| 类型 | 说明 | 付费 | 席位 |
| --- | --- | --- | --- |
| 家长账号（母账号） | 实名，完成监护身份核验，是付费与管理主体。收费权益挂在家长账号上 | 是 | 每位家长最多 3 名学生（英语设计） |
| 班级或机构账号（母账号） | 真人 2026-11-22 确认纳入：母账号可以是班级或机构，按席位计价 | 是 | 按购买席位，上限后台配置 |
| 学生账号（子账号） | 学习主体，从属于一个母账号，不单独付费 | 否 | 占用一个席位 |

- 学生账号不能独立注册、付费、开启推送（#7 第 1 条）。
- 学生使用字母账号登录：4–16 位小写字母与数字，不含姓名、生日、学校名。口令由家长设置。系统不收集学生手机号。

## 2. 核心对象

| 对象 | 说明 |
| --- | --- |
| `UserId` | 全局唯一、不复用。学科数据只引用它，不保存个人资料 |
| `Profile` | 昵称、头像、`stage`、`grade`、`volume`（见 README 第 1.2 节） |
| `Guardian` | 家长身份核验结果（实名状态、核验时间） |
| `Seat` | 席位：总数、已用、到期时间 |
| `Link` | 母子关系：`parentUserId` 与 `studentUserId`，一个学生同一时间只属于一个母账号 |
| `Entitlement` | 权益：挂在母账号上，包含付费状态与试用期状态，学生继承 |
| `SubjectCode` | `english`、`math`、`chinese`、`physics`、`chemistry` |

## 3. 接口草案（逻辑接口，不限定传输协议）

```text
Identity.registerParent(credential, guardianVerification) -> UserId
Identity.login(credential) -> Session                      // 家长与学生共用入口，凭证类型不同
Identity.refresh(session) -> Session
Identity.logout(session) -> void

Identity.createStudent(parentUserId, profile, loginName) -> UserId   // 占用一个席位，口令由家长设置
Identity.unlink(parentUserId, studentUserId) -> void

Identity.getProfile(userId) -> Profile
Identity.updateProfile(userId, patch) -> Profile           // stage、grade 等字段由此更新

Identity.getEntitlement(parentUserId) -> Entitlement       // 学生继承家长账号的权益
Identity.getSeats(accountUserId) -> SeatSummary            // 家长、班级或机构账号

Identity.resolveSubject(userId, subjectCode) -> SubjectRef // 学科服务用它定位自己的数据分区
```

说明：

- 学科服务只调用 `resolveSubject`、`getProfile`、`getEntitlement`，不直接读取身份库。
- 学生的 `login` 只接受字母账号；家长的 `login` 接受家长账号与口令（0019，见第 9 节）。
- `createStudent` 只能由母账号发起。学生账号不能调用注册或付费接口。

## 4. 未成年人与监护（待法务复核）

- 学生账号需要家长监护身份核验，依赖 `Guardian`。
- 数据最小化：学生账号不收集手机号、学校、联系方式。这些字段不进入任何模型（report-v3 第 6 节）。
- 未经法务复核，未成年人相关接口保持关闭。

## 5. 数据与存储

- 身份库只保存账号、资料、席位、母子关系与权益。
- 不保存学习进度、答题、掌握度；这些归各学科库。

## 6. 登录凭证与待确认（#1 裁定，2026-11-22 14:59）

- **家长登录**：已由真人确认（2026-12-02）改为家长账号加密码，本地运行，不走短信（0019）。原「手机号加短信验证码」已作废。家长账号属于个人信息，上线前须经法务复核（0006），且须对新方案重新复核。
- **开放时间**：家长登录与学生登录同日开放，2027 年 1 月 2 日（决定 0029 第 1 条）。法务复核通过前不对外提供。
- **学生登录**：仍为字母登录名加家长设置的口令，不收集手机号（见第 1 节）。
- **服务间调用**：身份服务的内部接口使用内网服务令牌，见 `ai-gateway.md` 第 8 节。

待确认：

1. 班级与机构的席位上限数值（真人）。
2. 英语本地用户标识到 `UserId` 的迁移方式（英语对话）。

## 7. 法务结论记录（2026-11-24，口头结论）

- B5 家长登录（手机号加短信验证码）：法务口头结论为通过，书面依据存公司档案，不在本仓库。
- 真人确认（2026-11-24）：B5 法务已通过，视为真人已通过，家长登录可以开放。接口开放按此执行，开放动作本身仍须在部署时留痕。
- 未成年人相关接口（第 4 节）：A1–A3 法务通过；真人确认（2026-11-24）视为已通过，未成年人功能可以开放。

## 8. 学生登录接口设计（草案，未启用）

- 状态：设计草案，开发中。法务结论在范围内；开放时间为 2027 年 1 月 2 日（真人 2026-12-03，见决定 0028）。上线前仍须法务复核未成年人与个人信息条款（CLAUDE.md）。
- 范围：本节只定接口形状与规则，不包含实现代码。

### 8.1 登录凭证

- 登录名：4–16 位小写字母与数字（第 1 节），在全系统内唯一。
- 口令：由家长设置（创建学生或重置口令时），6–32 位，不得与登录名相同。系统不收集学生手机号，学生不接收短信。
- 登录名与口令只在学生登录接口使用，不作为其他接口的标识。

### 8.2 接口

```text
Identity.login({type: "student", loginName, password}) -> Session   // 与家长共用 login 入口，凭证类型不同
Identity.resetStudentPassword(parentSession, studentUserId, newPassword) -> void   // 仅母账号会话可调用
```

- `login` 返回的 `Session` 携带角色 `student` 与所属 `parentUserId`。`refresh`、`logout` 与第 3 节相同。
- `resetStudentPassword` 只能由所属母账号的会话发起，学生会话不能调用。
- 学生会话不能调用 `registerParent`、`createStudent`、`unlink`、付费与推送相关接口（第 1 节：学生账号不能独立注册、付费、开启推送）。

### 8.3 失败与限制

- 登录名不存在与口令错误返回同一结果（`invalid_credentials`），不泄露登录名是否存在。
- 连续 5 次失败后锁定该登录名 15 分钟（返回 `locked`）。锁定期间的正确口令同样拒绝。
- 审计：记录每次登录成功与失败的时间、登录名对应的 `UserId`、来源 IP；不记录口令或口令的任何片段。

### 8.4 待决定（不阻塞设计评审，决定前按草案实现）

1. 学生是否可以自行修改口令。草案：不可以，只能由家长重置（小事，共通已按此写定；如总监另有决定，改此处）。
2. 班级或机构母账号下的学生登录名是否全局唯一。已定（真人 2026-12-03）：全局唯一，见决定 0028。
3. 第 6 节与第 7 节对家长登录是否对外开放的描述不一致（第 6 节写「不开放」，第 7 节写「可以开放」）。学生登录不依赖此结论，但需总监统一。

### 8.5 学生登录名与口令接口定义（S-17-a，共通-19，#520）

依据：WBS 行 S-17-a；决定 0028 第 3 条（登录名全局唯一）；对接 `services/identity` 已有的 `createStudent`、`resetStudentPassword`、`CredentialRules`。S-17-b（实现）、S-17-c（接入）、S-38-a、S-31-a 以此为依赖。

**登录名规则（判定函数 `isStudentLoginName`）**

- 正则：`^[a-z0-9]{4,16}$`。创建前按小写规范化（与 login 的 `normalise` 一致），规范化后再判定与比较。
- 不得包含姓名、生日、学校名（第 1 节）。系统无法判定语义，由家长创建时自行遵守；界面须提示。
- 保留词：`admin`、`root`、`system`、`support`、`test` 不可用（小事，共通写定；实现时加入判定，返回 `bad_request`）。

**全局唯一判定**

- 唯一范围：家长与学生共用同一登录名空间，规范化后全系统唯一（存储层 `uq_identity_login` 对 `login_name` 唯一，不分账号类型；家长名 6–20 位，学生名 4–16 位，6–16 位的重叠区间也不可重复）。
- 判定以存储层唯一约束为准，不先查后写：撞约束即返回 `login_name_taken`（HTTP 409）。不提供「登录名是否可用」的独立查询接口，避免被用来枚举账号。
- 登录名创建后不可修改；学生解除关联（`unlink`）后登录名仍占用，不释放（避免被他人抢注后冒充）。

**口令由家长设置**

```text
Identity.createStudent(parentSession, {studentUserId, loginName, password?}) -> UserId
Identity.resetStudentPassword(parentSession, studentUserId, newPassword) -> void
POST /parents/{parentId}/students                         body {studentId, loginName, password?}  -> 201 {userId}
GET  /parents/{parentId}/students                         header 会话令牌（须为该母账号本人）  -> 200 [{userId, loginName}]（S-51-b，成长一页家长视图；他人 403，无令牌 401）
POST /parents/{parentId}/students/{studentId}/password    body {password}                         -> 200 {studentId}
```

- 口令 6–32 位，不得与该学生登录名相同（`isValidStudentPassword`）。只保存哈希（9.5 第 4 条：PBKDF2-HMAC-SHA256，600,000 次，16 字节盐）。
- `password` 缺省时只建账号，口令未设置前该学生不能登录（返回 `invalid_credentials`）。
- 只有归属该学生的母账号会话可调用；学生不能自改口令（8.4 第 1 条）。归属校验在服务端做，不信任调用方传入的 `parentId`；会话校验由 S-31 提供。
- 重置口令不清零失败计数，也不解除已有锁定。重置成功后撤销该学生所有会话（S-31 接入时实现）。
- 创建占用一个席位；无席位返回 `no_seat`（HTTP 409）。

**错误码（在 9.7 基础上增补）**

| code | HTTP | 触发 |
| --- | --- | --- |
| `bad_request` | 400 | 登录名或口令格式非法、保留词 |
| `login_name_taken` | 409 | 登录名已被占用（含家长名） |
| `no_seat` | 409 | 席位已满 |
| `forbidden` | 403 | 调用者不是所属母账号（含学生会话） |
| `not_found` | 404 | 学生不存在或不属于该母账号（两种情形同一返回，不暴露他人账号） |

**实现状态（S-17-b，#522）**：错误码细分、保留词与登录名小写规范化已实现（`IdentityException.code`，响应体 `{error: code, message}`）。`forbidden`（调用者非所属母账号）的会话校验与重置口令后的会话撤销待 S-31；服务层目前仅对「学生账号作为母账号创建学生」返回 `forbidden`。

**实现状态（S-17-c，#23）**：学生经 `POST /login`（`type=student`）用登录名与口令登录，签发 STUDENT 会话、写登录审计；已由 `StudentLoginApiTest` 覆盖（登录名大小写规范化、类型不符与错口令同返 `invalid_credentials`、未设口令不能登录、家长重置后旧口令失效、审计不含口令）。

## 9. 家长登录设计（草案，未启用）

- 状态：设计草案，stage:design，不启用。依据：0019（家长账号加密码，本地运行，不走短信）。家长登录排在 P3 之后开发（0015 第二条 (a)）；开放前须按第 4 节与第 7 节重新确认法务结论，并由真人确认开放时间。定稿前不开发。
- 范围：本节只定接口形状与规则，不包含实现代码。

### 9.1 登录凭证

- 家长账号（登录名）：6–20 位小写字母与数字，且至少含一个字母，在全系统内唯一。不使用手机号或邮箱作为登录名：本阶段不接入外部服务（0017），也不把联系方式变成登录标识。（小事，共通按此写定。）
- 口令：8–32 位，不得与家长账号相同。（小事，共通按此写定。）
- 口令存储：只保存慢速自适应哈希（如 argon2id 或 bcrypt）的结果，哈希自带随机盐。不明文保存，不可逆加密，不写入日志或审计。
- 不强制符号组合，设置时给出强度提示；不做定期过期。

### 9.2 接口

```text
Identity.registerParent(loginName, password, guardianVerification) -> UserId   // 实名核验方式见 9.5
Identity.login({type: "parent", loginName, password}) -> Session               // 与学生共用 login 入口，凭证类型不同
Identity.changePassword(parentSession, oldPassword, newPassword) -> void
```

- `login` 返回的 `Session` 携带角色 `parent`。`refresh`、`logout` 与第 3 节相同。
- `changePassword` 必须提供旧口令。修改成功后，撤销该账号除当前会话外的所有会话（建议，实现时确认）。
- 学生会话不能调用上述任何接口（第 8.2 节）。

### 9.3 忘记口令（待决定）

- 本阶段无短信、无邮箱，没有自助找回通道。草案：不做自助找回；忘记口令由运营人工核验身份后在后台重置，并写入审计（不记录新口令）。
- 人工核验的标准涉及个人信息处理，须经法务复核后才能开放。见 9.5 第 2 条。

### 9.4 失败与限制

- 与第 8.3 节一致：账号不存在与口令错误返回同一结果（`invalid_credentials`），不泄露账号是否存在。
- 连续 5 次失败后锁定该登录名 15 分钟（返回 `locked`）。锁定期间的正确口令同样拒绝。
- 失败计数对所有登录名生效，包括不存在的登录名。否则 `locked` 只会出现在真实账号上，等于泄露账号是否存在。
- 锁定以登录名为键。代价是攻击者可借此让某个家长账号暂时无法登录。草案接受这一代价（本地运行、无外部通道）；如需减轻，可增加按来源 IP 的限流（实现时决定，小事）。
- 审计：同第 8.3 节，记录时间、登录名对应的 `UserId`、来源 IP；不记录口令或口令的任何片段。

### 9.5 未决事项

1. 家长实名核验：第一版不做，列为下一阶段（决定 0029 第 2 条）。
2. 忘记口令：采用人工重置（9.3），核验标准随法务复核确认（决定 0029 第 2 条）。
3. 家长登录开放时间已统一为 2027 年 1 月 2 日，见决定 0029 第 1 条。
4. 法务对「账号加密码」方案的确认已完成（2026-12-03，真人转达，见决定 0029 第三节）。口令哈希：PBKDF2-HMAC-SHA256，600,000 次迭代，16 字节随机盐，不明文、不可逆、不写日志。

### 9.8 人工重置口令流程与审计定义（S-16-a，共通-60）

依据：决定 0029 第 2 条（不做自助找回、不做实名核验）、0049（核验标准不阻塞开发）、9.3。本节为 S-16-b 的实现契约；核验标准的最终措辞随上线前法务复核（S-28）确认。

**范围**：仅家长账号的忘记口令。学生口令仍由归属家长重置（第 8 节），不走本流程。

**流程**

1. 家长通过公众号或客服渠道提交申请（线下通道，系统内不收集手机号、邮箱）。
2. 运营人工核验：登录名、账号下任一学生登录名、创建日期大致范围，任意两项一致方可通过。核验失败只回复「无法核验」，不透露账号是否存在。
3. 通过后运营在后台发起重置，系统生成一次性临时口令（12 位随机），只在后台显示一次，由运营经原渠道转交。
4. 家长用临时口令登录后必须立即 `changePassword`（账号标记 `mustChangePassword`，未改前其他接口返回 `password_change_required`）。
5. 重置成功后撤销该账号所有会话（`SessionService.revokeAll`），并解除该登录名的失败锁定、清零失败计数（家长本人已核验，与学生重置不同）。

**后台接口（运营角色）**

```text
POST /admin/parents/{parentId}/password-reset   body {ticketId, verifiedItems[]}  -> 200 {temporaryPassword}
```

- 仅运营角色会话可调用；家长、学生会话一律 `forbidden`。
- `ticketId` 必填；`verifiedItems` 至少两项，否则 `verification_insufficient`（400）。
- 同一账号 24 小时内最多重置 3 次，超出 `reset_rate_limited`（429），转人工升级。
- 临时口令只在响应中出现一次，库中只存 PBKDF2 哈希（参数同 9.5 第 4 条），不写日志。

**审计记录**（追加写、不可改）：time、operatorId、targetParentId、ticketId、verifiedItems（只记项目名，不记取值）、result（`ok` / `verification_insufficient` / `reset_rate_limited` / `forbidden`）。

- 不记录：新口令、临时口令及其任何片段、家长提供的核验信息原文。
- 失败尝试同样写审计。保留期随隐私政策上线版本确定，默认不少于 180 天。

**S-16-b 实现说明**（services/identity，迁移 V8）

- 运营角色为独立账号类型 `OPERATOR`，经 `registerOperator` 内部建立（不开放 HTTP），用 `/login`（不带 type）取得会话；后台接口路径为 `/api/identity/admin/parents/{parentId}/password-reset`，运营会话令牌放请求头 `X-Lelexue-Operator-Token`（仍须服务密钥）。无有效会话或非运营会话一律 `forbidden`（403）。
- 家长不存在或无口令时返回 `not_found` 并写审计（result=`not_found`）。
- `password_change_required`（403）守卫目前覆盖：创建学生、重置学生口令、解除关联、设置出生年份、监护人同意；`/login` 与刷新响应带 `mustChangePassword`。`changePassword` 成功后清除标记。
- 审计表 `identity_password_reset_audit` 无任何口令字段；频率限制按 24 小时内 result=`ok` 的条数计。

**S-16-b 测试要点**：非运营角色拒绝；核验项不足拒绝；频率限制；重置后旧口令失效、旧会话撤销、锁定解除；审计无口令字段；临时口令首次登录后必须改口令。

### 9.7 login 接口定义（S-15-c，共通-18，#513）

依据：WBS 行 S-15-c；对接 #322 已合并的凭证实现（`services/identity`，S-15-a）。本节把 9.2 的签名固定为可实现的契约，S-17-a、S-15-g、S-36-a 以此为依赖。

**签名**

```text
Identity.login({type: "parent" | "student", loginName, password}) -> Session
POST /login  body {loginName, password}  ->  200 {userId, kind}      // #322 当前形态，kind 为 PARENT 或 STUDENT
```

- 规范层（客户端可见）返回 `Session`；#322 的 HTTP 层先返回 `{userId, kind}`，由会话服务（S-31）在其上签发 `Session`。两者字段对应：`userId`→`Session.userId`，`kind`→角色。
- `type` 只是调用方意图。服务端以登录名所属账号类型为准；类型不符按 `invalid_credentials` 处理，不暴露账号类型。
- 登录名按小写规范化后比较（与 #322 `normalise` 一致）。

**错误码**

| code | HTTP | 触发 | 说明 |
| --- | --- | --- | --- |
| `invalid_credentials` | 401 | 账号不存在、口令错误、类型不符 | 三种情形返回体与耗时接近（账号不存在时做一次假哈希校验） |
| `locked` | 423 | 连续 5 次失败后 15 分钟内 | 锁定期间正确口令同样拒绝；失败计数对不存在的登录名同样生效 |
| `bad_request` | 400 | 缺字段或格式非法 | 其他 `IdentityException` |

响应体统一为 `{"error": "<code>"}`，不带口令、哈希或账号是否存在的信息。

**副作用与审计**

- 成功：清零该登录名失败计数；写审计（时间、`UserId`、来源 IP）。
- 失败：计数加一；写审计（时间、登录名对应的 `UserId`（不存在则空）、来源 IP）。任何情形不记录口令。

**实现状态（S-31-a，#527）**：`login` 响应追加 `sessionToken`、`expiresAt`；`POST /api/identity/sessions/refresh`（轮换，旧令牌作废，无效返回 401 `invalid_session`）与 `/sessions/logout`（幂等）已实现。令牌为 32 字节随机数，库中只存 SHA-256；有效期 `identity.session-ttl-minutes`（默认 120）。`SessionService.revokeAll` 供 S-15-e 与重置口令接入，尚未接入。

**不在本接口范围**：会话校验接入各接口（S-31 后续）、changePassword（S-15-e）、监护人同意（S-15-g）、未成年人模式（S-36-a）。

**与实现的差距（交 S-15-d 处理）**：审计写入与 `type` 校验在 #322 中未见，S-15-d 补齐。

### 9.6 四维自审（stage:design）

- 技术：与第 3、5、7、8 节一致；不引入外部服务（0014、0017）；口令哈希、失败锁定与防枚举规则均可测试。通过。待决定事项见 9.5，不阻塞定稿。
- 趣味：不适用。家长登录不属于学习环节，不设游戏化要求。
- 故事：不适用。
- 吸引性：目标是尽快完成登录，减少摩擦。账号与口令一次输入，不设验证码步骤，不增加额外确认。通过（仅就登录流程而言）。

## 10. 未成年人模式状态：年龄段判定接口（S-36-a，#534）

依据：0006 A1；0030 第 10 条（16 周岁以下启用未成年人模式）；WBS S-36-a。本节只定义接口，实现为 S-36-b。上线前仍须法务复核（CLAUDE.md）。

### 10.1 判定规则

- 学生账号：由家长在 `createStudent` 或 `updateProfile` 时填写学生的出生年份 `birthYear`（只存年份，不存月日，不进入任何模型；符合数据最小化）。
- 判定用年份差保守计算：`yearsUpperBound = 当前年份 − birthYear`；`yearsUpperBound ≤ 16` 即视为 16 周岁以下，启用未成年人模式。宁可多判，不少判。
- 未填写 `birthYear` 的学生账号：按未成年人处理（`minor = true`，`source = "default"`）。
- 家长账号：视为成年人，`minor = false`。
- 判定只在服务端完成，客户端不得自行改写。

### 10.2 接口

```text
Identity.getMinorState(userId) -> MinorState

MinorState {
  userId: string
  minor: boolean              // 是否启用未成年人模式
  source: "birthYear" | "default" | "adult"
  restrictions: string[]      // 取值见 10.3，minor=false 时为空
}
```

- 调用方只调用本接口，不自行判断年龄。
- 错误码：`not_found`（UserId 不存在）、`unauthorized`（无有效会话）、`forbidden`（读取他人状态，且非其母账号）。
- 母账号可通过 `updateProfile(studentUserId, {birthYear})` 更正出生年份；变更写审计（时间、操作者 `UserId`、目标 `UserId`）。
- `birthYear` 合法范围：当前年份 − 100 至当前年份；超出返回 `bad_request`。

### 10.3 限制项（restrictions）

按 0030 第 10 条：`no_social`（关闭社交入口与陌生人互动）、`no_purchase`（关闭消费入口）、`push_night_quiet`（推送与夜间规则同英语 17.3）、`playtime_limit`（每日时长上限与提醒；数值由后台配置，不写入本仓库）。各学科界面接入见 S-36-e，时长实现见 S-37-b。

### 10.4 不在本节范围

模式开关的存储与实现（S-36-b）、测试（S-36-c）、防沉迷时长（S-37）。

### 10.5 四维自审

- 技术：只增加一个读取接口与一个资料字段，与第 3、5 节一致；规则可测试（边界年份、缺省、家长账号）。通过。
- 趣味、故事：不适用。
- 吸引性：对孩子无感，不增加输入步骤（家长建号时一次填写）。通过。

## 11. 未成年人模式：学科接入说明（S-36-e，#23）

依据：0006 A1；0030 第 10 条；WBS S-36-e。共通只提供开关与状态（§10，实现与测试见 S-36-b、S-36-c）；界面与提示在各学科负责范围内完成（英语 17.7、化学 F-05、语文 CH-19-a）。上线前仍须法务复核（S-36-d）。

### 11.1 共通提供

- 读取：`GET /api/identity/accounts/{userId}/minor-state` → `MinorState{userId, minor, source, restrictions[]}`（§10.2）。
- 更正：`PUT /api/identity/parents/{parentId}/students/{studentId}/profile`，请求体 `{birthYear}`，仅母账号可调用，写审计。
- 限制项取值固定为 `no_social`、`no_purchase`、`push_night_quiet`、`playtime_limit`（§10.3）。

### 11.2 学科必须遵守

1. 年龄判定只用服务端结果，客户端不自行算年龄。
2. 读取失败、超时或响应畸形：按未成年人处理，四项限制全部生效（英语、语文已按此实现）。
3. 未知的限制项编码：忽略，不报错。
4. 限制项与学科入口的对应：`no_social` → 学科内社交、向陌生人分享、好友排行入口；`no_purchase` → 学科内任何付费入口；`push_night_quiet` → 学科发起的推送（规则同英语 17.3）；`playtime_limit` → 时长提醒界面（数值与计时见 S-37，不写入学科代码）。
5. 提示文案在学科目录内维护，对孩子友好，不出现年龄、出生年份等个人信息。

### 11.3 各学科状态

| 学科 | 对应行 | 状态 |
|---|---|---|
| 英语 | 17.7（#907） | 领域逻辑已合并；界面接入由英语对话完成 |
| 语文 | CH-19-a（#1056） | 已合并（PR #1059） |
| 化学 | F-05 | 上线前 gate；由化学对话按 11.2 接入，不属共通范围 |
| 数学、物理 | 无独立行 | 按 11.2 接入，需要时在 #23 提需求 |

### 11.4 验收（S-36-f）

总监按 11.2 逐条核对各学科实现：服务端判定、失败按未成年人、四项限制项对应入口、文案无个人信息。

## 12. 账号查询接口的会话校验（S-48-a，#3293）

依据：测试环境联调发现 `accounts/{userId}/` 查询接口只校验服务密钥，不核对用户本人；真人 2026-12-16 同意新增本行。涉及未成年人信息，正式上线前法务复核不变。

### 12.1 规则

- 适用：`GET /api/identity/accounts/{userId}/minor-state`、`playtime-config`、`entitlement`。
- 请求头 `X-Lelexue-Session-Token` 必填，值为登录或刷新签发的会话令牌；服务密钥头照旧（服务密钥只证明调用方是哪个服务，不代表用户本人）。
- 无令牌、令牌无效、过期或已撤销：401 `invalid_session`。
- 令牌有效但其 UserId 与路径 `{userId}` 不一致：403 `forbidden`。
- 默认不放行任何例外：家长令牌不能读孩子，服务间调用也不能免令牌。确需放行（如家长查看孩子）须另行写明范围并单独校验，再改本节。

### 12.2 供 data-platform 复用的会话核对方式（D-28）

数据平台接收端不得只信请求体中的 UserId。核对步骤：
1. 取请求头 `X-Lelexue-Session-Token`；
2. 在身份服务侧做会话校验（内部为 `SessionService.validate(token)`，返回 `userId`、`kind`、`expiresAt`；无效、过期或已撤销抛 `invalid_session`）；
3. 比对会话 `userId` 与请求中的 UserId，不一致拒绝（403 `forbidden`），无效会话拒绝（401）；
4. 只保留校验结论，不记录令牌明文。

身份服务暂无独立的「校验令牌」HTTP 接口；data-platform 如需要，在 #3293 提需求，由共通另派行。

### 12.3 客户端

调用处须带 `X-Lelexue-Session-Token`：共通 `identityPlaytimeConfigFetcher` 已支持经 `headers` 传入令牌；学科 apps/* 内的 minor-state、playtime-config 抓取由各学科对话同步（见 #3293 留言）。
