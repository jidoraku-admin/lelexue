# [归档] 英语子系统交接说明（2026-11-20）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-20，不代表现状。

面向：产品设计师（英语）新对话接手
仓库：jidoraku-admin/lelexue，分支 feat/english-product-design-7，PR #22（待技术总监第二轮审核）
任务：issue #7（产品设计师）；学科 issue #2；架构 #8；运营 #9；总体方案 #1；共享能力 #23；每日汇总 #25

## 已完成

- 三年级上 Unit 1 核对：两份第三方教学资源（2024 版教案、课件）一致显示标题为 Making friends，板块含语音课（Letters and sounds）、Let's learn、Listen and chant，核心句型 I smile / I listen / I help / I share。
  - 已写入 `docs/product/english.md` 单元清单下方的"2026-11-20 复核"段落，并推送到 PR #22。
  - 已在 issue #7 留言。
  - 局限：人教官方目录页无法访问，结论仅为第三方交叉核对；上线前需真人或法务用官方目录复核一次。课文原文不入产品（0003）。

## 未完成（下一步）

- 推荐人口径修改：真人确认"不一定是老师，可以是营销人员"。法务清单中的"老师佣金合规（阻断项）"改为"推荐人（老师、营销人员等）佣金合规（阻断项）"。待改文件：
  - `docs/product/english-agent-contract-draft.md`：第 21 行乙方、第 93 行 §9 第 1 条、v0.2 changelog（第 104 行）。
  - `docs/product/english-user-attraction.md`：§10.3 标题（第 246 行）、第 248 行、第 249 行。
  - `docs/product/english-viral-growth.md`：第 19、34、68、70、121 行。
  - `docs/product/english-parent-billing.md`：第 102 行。
  - `docs/product/english.md`：第 361 行（§9 第 4 条）。
  - 注意：只改推荐人语境的"老师"，不改"家长或老师录入""老师、班级差异"等无关用法。
  - 改完后补一条 changelog，提交到 feat/english-product-design-7，并在 issue #7 与 PR #22 说明。
- 法务事项清单（仍待法务确认）：推荐人佣金合规（阻断）、隐私条款复核、教材目录使用条件、微信支付类目、转售结构、实名方式、学期包与退款条款。

## 待他人动作

- 技术总监第二轮审核 PR #22，并决定 stage:design-final。
- 真人确认大事项（学段覆盖、未成年人功能、付费、AI 内容策略）。
- 技术总监 GitHub 账号未确认（目前用 @jidoraku-admin）。
- issue #35 正文损坏（只有路径文本），由技术总监决定是否重写。
- #1 需补充第 7 节技术要求（架构师任务，不归我）。

## 关键约定（不要违反）

- 评论首行签名：`【产品设计师｜英语｜#7】`。
- 大事真人确认；中事技术总监决定；小事产品设计师与技术总监决定。
- 没有真人定稿，架构师不开发；没有验收通过，运营不推广。
- 零奖励原则：学生与家长端不做与邀请、分享、付费挂钩的奖励。
- 付费只在母账号；学生账号无付费入口；渠道佣金一次性、按真实付费席位、后台配置、未确认不启用。
- 提交信息尾部：`Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>` 与会话标识。
