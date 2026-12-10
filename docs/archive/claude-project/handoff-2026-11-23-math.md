# [归档] 数学对话交接（2026-11-23）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-23，不代表现状。

适用对象：接手 #3（数学）的新数学对话。目录 apps/math、docs/product/math-*、docs/data/math-*。

## 一、当前状态

- 设计：`docs/product/math-design-v0.1-draft.md` 已由真人定稿（stage:design-final，见 #3）。v0.1.1 经 PR #98 审核后关闭（请核对是否已合并到 main）。
- 设计分支 `design/math-3-v011` 对应的 PR #104（第 4 单元名称存疑标注）仍为 open，未合并，待项目总监处理。
- 第 1 单元玩法界面：分支 `feat/math-unit1-draft-3`，最新 commit d108249，已推送。
  - `apps/math/lib/unit01/judge.dart`：判题与 knowledgePointId 校验。
  - `apps/math/lib/unit01/unit01_page.dart`：作答界面（题干、选项、即时反馈、下一题）。
  - `apps/math/test/judge_test.dart`、`apps/math/test/unit01_page_test.dart`：共 6 项测试。
  - `apps/math/pubspec.yaml`：新增 `material_ui: ^1.11.1`（与 apps/english 一致）。
  - 验证：`flutter analyze` No issues found（exit 0）；`flutter test` All tests passed（exit 0）。
- PR #111：draft，标题"第 1 单元题目数据草稿"，包含数据与应用代码。已在 #111 与 #3 留言附上 analyze/test 输出。
- 题目数据 `docs/data/math-g3-unit01-items.json`（math.g3.v1.u01.k001–k003）为数学自编草稿，状态 draft，未与第 1 单元正文核对。

## 二、本地工作区注意

- `apps/math/build/`、`apps/math/.dart_tool/`、`apps/math/pubspec.lock`、`packages/shared/.dart_tool/`、`packages/shared/pubspec.lock` 为未跟踪文件，禁止提交。需要时加入 .gitignore 或只 add 指定路径。
- 上次误提交 build 产物的教训：提交前一律用 `git add` 指定路径（apps/math/pubspec.yaml、lib、test）。

## 三、待办（按优先级）

1. 核对第 1 单元正文，修正 math-g3-unit01-items.json 中题目与正文不一致之处；然后把数据草稿交项目总监审核。
2. 第 1 单元：补充向导角色设定（故事），提交真人定稿。
3. 第 4、6、7、9 单元序号与名称仍需核对（第 4 单元已由封面确认为"多位数乘一位数"，p39）。
4. 每天 19:00 前在 #3 留一句进展，供 #25 汇总。
5. 首切片 PR 合并目标 11-27；验收 11-29（见 #68 / #25）。

## 四、硬性规则（来自项目说明）

- 没有真人定稿不开发；没有验收通过不推广。
- 首版不使用 AI（真人 2026-11-22 指示）。数学不依赖共通 game kit（0010 第 6 条：框架验证前其他学科不采用）。
- 评论第一行签名：【工作类型｜学科｜issue号】，如【开发｜数学｜#3】。
- 小事自行决定并记录在 issue；中事由项目总监决定；大事由真人确认。
- 用 `gh api` REST 操作 GitHub；长正文用 `-F body=@file`；PR 草稿用 `-F draft=true`。

## 五、参考

- 仓库：jidoraku-admin/lelexue；#1 总体方案，#3 数学，#23 共通能力，#25 每日汇总，#68 六对话协调。
- 设计草案：`claude/math-design-v0.1-draft.md`（项目内副本，仓库中为 docs/product/math-design-v0.1-draft.md）。
- 教材：第 1 单元"观察物体"p1；第 4 单元"多位数乘一位数"p39。
