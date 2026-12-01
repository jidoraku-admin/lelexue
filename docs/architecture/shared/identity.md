# 共享身份 identity（接口草案 v0.2）

> 负责：共通对话（#23）。状态：修订稿，待项目总监复审。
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
- 学生的 `login` 只接受字母账号；家长的 `login` 接受手机号等凭证（具体方式待定）。
- `createStudent` 只能由母账号发起。学生账号不能调用注册或付费接口。

## 4. 未成年人与监护（待法务复核）

- 学生账号需要家长监护身份核验，依赖 `Guardian`。
- 数据最小化：学生账号不收集手机号、学校、联系方式。这些字段不进入任何模型（report-v3 第 6 节）。
- 未经法务复核，未成年人相关接口保持关闭。

## 5. 数据与存储

- 身份库只保存账号、资料、席位、母子关系与权益。
- 不保存学习进度、答题、掌握度；这些归各学科库。

## 6. 登录凭证与待确认（#1 裁定，2026-11-22 14:59）

- **家长登录**：暂定手机号加短信验证码。家长账号属于个人信息，上线前须经法务复核（0006）。
- **复核前的限制**：身份服务只在内网使用，不开放家长登录。未经复核，家长登录接口不对外提供。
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

- 状态：设计草案，不启用。学生登录排在 P3 之后（0015 第二条）。启用前须：按第 4 节与第 7 节确认未成年人功能的法务结论已留痕，并由真人确认开放时间。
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
2. 班级或机构母账号下的学生登录名是否全局唯一。草案：全局唯一（建议，需总监确认，属中事）。
3. 第 6 节与第 7 节对家长登录是否对外开放的描述不一致（第 6 节写「不开放」，第 7 节写「可以开放」）。学生登录不依赖此结论，但需总监统一。
