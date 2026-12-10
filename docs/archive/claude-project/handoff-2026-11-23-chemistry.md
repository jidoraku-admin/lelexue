# [归档] 化学对话交接（2026-11-23 00:16 JST）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-23，不代表现状。

签名：【开发｜化学｜#6】 / 【设计｜化学｜#6】 / 【开发｜化学｜#20】（实现方案 #20）
负责 issue：#6（化学子系统）、#20（化学实现方案与代码骨架）。目录：apps/chemistry、docs/product/chemistry.md。

## 1. 当前状态
- 阶段：stage:dev（真人已于 2026-11-22 定稿 v0.17，含烧杯向导 v1、氧博士台词 v1）。
- 设计文档：`docs/product/chemistry.md` 当前 v0.18（main 上的版本；v0.18 把掌握门槛写进了第 2 节）。
- 项目文档 `claude/chemistry-design-v0.1-draft.md` 是 v0.17 的草稿副本，内容以 repo 为准。
- 已真正在仓库中的：`apps/chemistry` 骨架与 `ChemistryScoring`（PR #99，已于 2026-11-22 12:51 UTC 合并）。

## 2. 待合并 PR（都等项目总监合并，我不自合）
| PR | 分支 | 内容 | 验收 |
| --- | --- | --- | --- |
| #109 | chemistry/e1-e3 | E1 氧气的收集（k001）、E3 氧气的检验（k003）学科内玩法，共用 QuizPage；13 项测试 | analyze、test 完整输出已贴 PR 109 与 #6（退出码 0） |
| #107 | chemistry/free-art | 4 张 CC0 器材图（freesvg/OpenClipart），来源表已补进 PR 描述与 SOURCES.md | 未接入界面 |

节点：首切片（E1、E3）合并 11-27（五）；初稿 11-23 19:00 JST 前（PR #109 已满足）。

## 3. 已定的规则与数值
- 掌握门槛（小事，已记入设计 v0.18 第 2 节）：1★ 识别、2★ 应用，正确率 ≥80% 且不少于 5 题；同一 (knowledgePointId, level) 只计一次；经验只来自掌握。
- 依据：英语 v0.16.1 §2.4（PR #82）、物理 v0.3 §2.4。共通 `gamification.md` 当前不在仓库，待 #23 补充后核对。
- 3★ 迁移：设计写了"新语境正确率 ≥80% 且间隔复习通过一次"，但间隔复习的判定方式未设计。代码中调用 3★ 会抛出 `UnsupportedError`。
- knowledgePointId：`chemistry.g9.v1.u02.k001`（E1）、`k002`（E2，未做）、`k003`（E3）。
- 题目为原创题干，不复制教材原文；教材只存结构与网址（决定 0003）。
- 素材规则（#68，2026-11-22 23:47 JST）：可用 CC0 或明确允许商用的图库素材，授权不明确的不用；来源、作者、协议写进 PR 描述；烧杯向导、氧博士等角色形象必须原创，不从图库取。
- 真人已指示：不再下载新素材（之后仅在需要时接入已有素材）。

## 4. 未决事项
1. **E2（k002，过氧化氢制氧与催化剂）**：设计 §4 写的是"框架拖拽搭建"，但拖拽搭建属于第二批玩法。两个方案待项目总监择一：
   - A（推荐）：E2 等第二批框架上线再做；
   - B：E2 暂用第一批"配对"，需要改设计 §4。
   属于中事，化学对话不自行决定。
2. **3★ 判定方式**：需要设计补充（间隔复习怎么判定）。
3. **共通 gamification.md**：不在仓库，掌握门槛依据待 #23 补充后核对。
4. **免费素材接入**：PR #107 的 4 张 600×600 位图尚未用于界面，画风需统一（描边、配色），并交美术定稿。
5. **掌握草稿发布**：目前只在本地计分（`drainPendingMastery`），待数据平台（#92、PR #112）发布接口接入。

## 5. 代码结构（main 上 + PR #109）
- `lib/content/question.dart`：Question 模型（id、knowledgePointId、level、prompt、options、answerIndex、explanation）。
- `lib/content/chemistry_content.dart`：E1、E3 题目（各 3 题，level 1）。
- `lib/scoring/chemistry_scoring.dart`：ChemistryScoring（1★、2★ 门槛，去重，3★ 抛异常）；MasteryDraft。
- `lib/slices/quiz_page.dart`：E1、E3 共用的答题页。
- `lib/slices/e1_collect_method/e1_page.dart`、`lib/slices/e3_oxygen_test/e3_page.dart`。
- `lib/main.dart`：首页两个入口；用 `UserId('local-dev')` 本地演示。
- 测试：`test/chemistry_scoring_test.dart`（8 项）、`test/content_test.dart`（3 项）、`test/quiz_flow_test.dart`（2 项）。
- 依赖：material_ui ^1.11.1（与英语一致，不要用 flutter/material.dart，SDK 3.50 会报 deprecated）；`shared` 通过 path 依赖 `../../packages/shared`。

## 6. 环境与命令
- Flutter 3.50.1 装在本会话的临时目录。每次会话需先设置 PATH，并执行 `git config --global --add safe.directory '*'`。
- 验证：`cd apps/chemistry && flutter pub get && flutter analyze && flutter test`，全部退出码 0 才算通过。
- 网页版（仅本地预览，不入仓库）：在临时目录执行 `flutter create . --platforms web` 后 `flutter build web --release`。仓库中 apps/chemistry 没有 web/ 目录（只有 analyze/test 所需的文件）。
- GitHub 操作统一用 REST（GraphQL 被会话屏蔽）：
  - 评论：`gh api repos/jidoraku-admin/lelexue/issues/N/comments -F body=@文件`
  - 开 PR：`gh api repos/jidoraku-admin/lelexue/pulls -f title=… -f head=… -f base=main -F body=@文件`
  - 看 PR：`gh api repos/jidoraku-admin/lelexue/pulls/N`
- 提交 trailers：`Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>`；PR 描述末尾为 `🤖 Generated with [Claude Code](https://claude.com/claude-code)` 与会话链接。

## 7. 协作规则（须遵守）
- 开工前先在 issue 写实现方案，审核通过再写代码（#68 2026-11-22 12:02 UTC）。当前 #68 说明"即刻开工，不再逐项审核"，跨科或共通改动才找项目总监协调。
- PR 完成 = 项目总监合并。提交 PR 本身不算完成。
- 验收：PR 附完整 analyze 与 test 输出（退出码 0）。
- 每天 19 时前在 #6 留一句进展（今日已留）。
- 中事（改变学习路径或玩法）由项目总监决定；大事（学段、未成年人、付费、AI 内容）由真人确认。化学的小事（数值、文案）自行决定并记录在 issue。
- 不要自己绕过限流或下载授权不明的素材。

## 8. 下一步（接手人按顺序做）
1. 盯 PR #109 合并；合并后确认 main 的 `apps/chemistry` 可运行。
2. 等项目总监对 E2 的决定（A 或 B）。若定 B，更新设计 §4 并留痕。
3. 3★ 判定方式设计（需要写进设计文档，再实现）。
4. 把 PR #107 的素材（统一画风后）接入 E1、E3 界面，并交美术定稿。
5. 掌握草稿发布接入数据平台（#92、PR #112）。
6. 设计文档 v0.18 之后的修订，统一用 `【设计｜化学｜#6】` 签名。

## 9. 已发给真人的成果
- 网页版 zip（E1、E3）：已通过 SendUserFile 发出。
