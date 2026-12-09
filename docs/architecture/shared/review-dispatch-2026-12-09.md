# 共通审核与验收行执行记录（决定 0063，2026-12-09）

执行：审核泳道（共通对话代行派发）｜基线 main@65649a39｜依据：决定 0053（验收按功能核对）、0063。

本地验证（完整输出见 PR 描述）：

- `packages/shared`：`flutter test` 350 项全部通过。
- `apps/hub`：`flutter test` 26 项全部通过。
- `services/identity`：`mvn test` 18 个测试类共 115 项，0 失败、0 错误。

| 行 | 核对对象 | 结论 |
| --- | --- | --- |
| S-14-b | `review-publish-spec.md` 与 `question_validator.dart`、四科审核走查测试 | 通过：规范定稿 v1，开放项 1、2 已裁定（见该文档第 5、6 节） |
| S-23-e | 五个组件接口与实现（`reward_widgets_test`）、英语接入 | 共通侧通过；英语页面未使用五个组件（`apps/english` 无引用），英语接入未通过，待 EN-T-074、EN-T-075 |
| S-19-d | hub 登录解析 stage、`SubjectModule.build` 传递 stage（`hub_test`）；身份服务 stage 字段 | hub 与身份服务一侧通过；五科均未导出 `stagedEntry`，贯通到学科入口未通过，待各科 S-19-c |
| S-15-i | 家长登录、改口令、监护人同意记录（`CredentialApiTest`、`CredentialLoginTest`、`GuardianConsentApiTest`）；hub 家长入口 | 通过；上线开关仍待法务（S-28） |
| S-38-d | 进度键为 UserId、按学科分库存取（`progress_store_test`、`progress_store_subjects_test`） | 通过；各科接入属 S-38-c，不在本行 |
| S-31-d | 刷新、登出、审计（`SessionApiTest`）；hub 状态条联调（`hub_e2e_test`：登录后进五科、退出后恢复未登录） | 通过 |
| S-14-i | 四科审核落地 | 校验器与流程走查通过；物理、化学、英语真实题库未迁到契约 v1 原生格式（S-14-e、S-14-f、S-14-g 注记），未通过 |
| S-12-f | 动画封装测试（`test/animation`）与各科接入 | 封装通过；数学、化学、物理已接入，英语、语文未接入，未通过 |
| S-24-e | 奖励发放与幂等边界（`referral_reward_*_test`） | 通过 |
| S-33-e | 兑换规则与并发边界（`exchange_*_test`） | 通过 |
| S-16-c | 运营人工重置、审计不记录新口令（`ParentPasswordResetApiTest`，6 项） | 通过；上线前 gate 的法务部分不在本行 |

未执行：S-36-d 为法务复核，不在本派发范围（0063 第 2 条）。

未通过的行不回写「已完成」，状态写为「进行中」并注明缺口；缺口补齐后由审核泳道再次核对。

补记：S-14-i、S-12-f、S-24-e、S-33-e、S-16-c 已由 PR #1673 先行验收并回写「已完成」，WBS 以 #1673 为准。其中 S-14-i、S-12-f 本记录按功能核对（0053）发现缺口（真实题库未迁契约 v1 原生格式；英语、语文未接入动画封装），与 #1673 结论不同；缺口作为后续跟进项保留，不回改 WBS 状态。
