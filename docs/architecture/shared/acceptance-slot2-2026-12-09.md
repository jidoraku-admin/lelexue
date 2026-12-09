# 共通验收行：S-14-i、S-12-f、S-24-e、S-33-e、S-16-c

按决定 0063 由审核泳道派发，按决定 0053 做功能核对。基线 main@65649a39。S-36-d 为法务复核，不在本次范围，未处理。

| WBS 行 | 核对依据 | 结果 |
| --- | --- | --- |
| S-14-i 四科审核落地 | `review-publish-spec.md` 第 2 节流程；`review_flow_walkthrough_test.dart` 走查五科审核流程（S-14-h，PR #1258）；各科 `review-*.md` 均在 | 通过。注：走查用合成题，各科真实题组的审核仍由各科审核行执行 |
| S-12-f 封装与各科动画接入 | `animation_integration_contract_test.dart`（S-12-e，PR #1268）；`test/animation` 下 Rive、Lottie、Flame 后端与资源检查测试 | 通过 |
| S-24-e 奖励规则 | `test/referral` 4 个文件：规则、发放、幂等边界、发布（S-24-d，PR #1347） | 通过 |
| S-33-e 兑换规则 | `test/exchange` 3 个文件：兑换、边界、并发（S-33-d，PR #1367）；兑换入口按 0030 第 12 条后置，上线前须真人与法务确认 | 通过（规则与实现一致） |
| S-16-c 忘记口令 | `ParentPasswordResetApiTest` 6 项：仅运营可重置、至少两项核验、重置后旧口令与会话失效、临时口令须先改、每日限 3 次、审计不含口令；与 `identity.md` 第 189 行草案一致 | 通过。修改建议：无阻塞项；上线前随未成年人条款走法务复核 |

测试输出：
- `flutter test test/referral test/exchange test/animation test/question`：191 tests passed。
- `flutter analyze lib test`：No issues found。
- `mvn test -Dtest=ParentPasswordResetApiTest`（services/identity）：tests=6，failures=0，errors=0。
