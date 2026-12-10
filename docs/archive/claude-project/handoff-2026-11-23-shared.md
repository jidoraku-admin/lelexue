# [归档] 共通对话交接（2026-11-23 00:20 JST，2026-11-24 更新）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-24 前后，不代表现状。

负责：#23（身份与权益、AI 网关、游戏玩法框架 0010）。目录：packages/shared、services/identity、docs/architecture/shared。

## 一、已合并

| PR | 内容 |
| --- | --- |
| #80 | 共通玩法框架 game kit（接口，无实现）：配对、下落选择、出牌、猜测 |
| #89 | P1 基础类型：SubjectCode、Stage、Volume、Grade、UserId、MasteryChanged（Dart） |
| #91 | P2 身份骨架（Dart，内存实现，规则与英语 #7 一致） |
| #101 | 文档修订：分享奖励纳入（0011，后台配置）、MasteryChanged v1、knowledgePointId 编码、掌握门槛改为学科参数 |
| #105 | gamification §8 eventId 由数据平台生成；§9 window 定义（all / attempt） |
| #116 | 文档：服务间内网令牌（ai-gateway §8）、家长登录手机号加短信（identity §6）。依据 #1 裁定。2026-11-22 15:21 合并，merge commit 029b2f0（原交接文档误记为 open，已更正） |

## 二、待审核

| PR | 状态 | 内容 |
| --- | --- | --- |
| #110 | draft，分支 `feat/shared-identity-service` | 身份服务持久化 + Spring Boot HTTP 接口，`services/identity/`。本地 `mvn test` 12 项通过（IdentityServiceTest 9、IdentityApiTest 3）。转正式前还需 MySQL 8 集成测试 |

## 三、身份服务接口（PR #110）

前缀 `/api/identity`，内网接口：
- `POST /parents`：登记母账号，可选 `seatLimit`（班级或机构）
- `POST /parents/{parentId}/students`：创建学生，占用席位，`loginName` 为 4–16 位小写字母或数字且唯一
- `POST /parents/{parentId}/students/{studentId}/unlink`：解除母子关系，释放席位
- `GET /parents/{parentId}/seats`：已用席位
- `PUT /parents/{parentId}/entitlement`：设置权益
- `GET /accounts/{userId}/entitlement`：查询权益，学生继承母账号

配置：`IDENTITY_DB_URL`、`IDENTITY_DB_USER`、`IDENTITY_DB_PASSWORD`；`identity.max-students-per-parent` 默认 3。错误返回 400 与 `error`。迁移 `V1__identity.sql`。

## 四、未完成与依赖

- 服务间内网令牌的校验未接入（凭证方式已裁定，见 #116 / ai-gateway §8）。
- 家长登录未开放，需法务复核（0006）。
- MySQL 8 集成测试未做，需要数据平台的测试库（#92 / #112）。目前只在 H2 的 MySQL 模式下测试，没有实际连接 MySQL 启动过服务。
- AI 网关 P3 暂缓，等真人确定模型型号和部署位置（0011）。
- 英语第一单元接入 MasteryChanged 依赖数据平台的去重键确认（#92）。

## 五、节奏与规则（#68 / #25）

- 节点：11-23 19:00 各科第 1 单元初稿；11-27 首切片 PR 合并；11-29 可玩切片验收。
- 即刻开工，不再逐项审核；跨科或共通改动先找项目总监协调。
- PR 完成的定义是合并，提交 PR 不算完成。
- GitHub 操作统一用 REST（`gh api`），GraphQL 不可用。
- 所有 PR 与 #23 留言：签名为 `【工作类型｜学科｜issue号】`，本对话用"能力｜共通｜#23"或"开发｜共通｜#23"。
- 共通改动一律走 PR，不直接推送 main。
- 能自己决定的事不再问真人（真人偏好，2026-11-24）。超出能力范围的才提出。

## 六、需要注意的历史问题

- 9eb176f 曾被误以为直接推送到 main，实际在 `feat/shared-interface-drafts-23`，之后通过 #101 合并。
- 有一次在提交前就在 #23 留言，引用了尚未推送的文件（已在下一次提交中补齐，见 #23 的更正）。之后先提交推送，再发留言。
- 工作流中间多次在"能否定"上来回确认，项目总监要求直接定、直接做，只汇报结果。

## 七、下一步

1. #110 等 MySQL 8 测试库就绪后补集成测试，再转正式、请总监审核。
2. 数据平台提供 MySQL 测试库后，补集成测试。
3. 接入服务间令牌校验（待内网服务令牌的部署约定），当前 #110 未实现该校验。
4. AI 网关：等真人决定模型后再开工。
