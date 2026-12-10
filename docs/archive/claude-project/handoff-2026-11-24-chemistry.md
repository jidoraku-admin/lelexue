# [归档] 化学对话交接（2026-11-24）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-24，不代表现状。

接手人照此执行，不需要再问真人。沟通用中文。签名格式：【工作类型｜化学｜issue号】，每条评论第一行写。

## 一、当前状态（截至 2026-11-24 15:36）

| 项 | 状态 | 说明 |
|---|---|---|
| #144 3★ 判定 | 已合并 | 合入 main 为 d01ca1d。复习间隔可空，未配置时 3★ 不启用。 |
| #147 hub 入口 | 开放，暂不合并 | 分支 chemistry/hub-entry。已变基到 main，diff 只含 `apps/chemistry/lib/{chemistry,config,entry}.dart`。analyze 无问题，test 18 项通过。 |
| #133 3★ 设计草案 | 已合并 | docs/product/chemistry-3star-draft.md |
| #107 免费素材 | 已合并 | 素材移至 docs/product/art/free-chemistry/（总监 #6 指出 apps/ 下不放素材后修正）。 |
| #134 九年级上册目录索引 | 已合并 | docs/data/chemistry-g9a-toc-index.md，七个单元。页码为阅读器页码（P），未换算书页码。 |
| #138 第一单元知识点摘要 | 第一部分已合并 | docs/data/chemistry-g9a-u1-summary.md。后续提交在 chemistry/textbook-summary-u1，合并状态需先核对。 |
| 0012 教材原文规则 | 已生效 | 原文只能放 docs/source-texts/（仅内部校对），不进 apps/、packages/、services/、构建产物。仓库公开，原文不得发布。法务已过（总监 #123）。 |

- 3★ 判定的 analyze 与测试输出已在 #144、#147 留言中贴出。
- 总监规则：PR 必须贴完整 analyze 与 test 输出，不能只贴一行结论。

## 二、待办（按优先级）

1. **#147**：等总监或真人确认后再合并。合并前先复核 diff 只含入口文件，并重跑 analyze 与 test。
2. **Hub 契约 P2**（11-27 到期）：已通过 #147 交付。P3 等登录接口。
3. **E2 方案 A/B**：等总监决定。总监建议 A。决定前不开工。
4. **教材第一单元复习页**：补完 docs/data/chemistry-g9a-u1-summary.md 中缺的复习页（P36 起是第二单元）。
5. **第二至第七单元正文**：每个单元单独开 PR，内容用自己的话写，附页码。不存教材原文。
6. **Web 试用**：`chemistry-web-trial-2.zip` 已交付。#144、#147 合并后需刷新。

## 三、操作规则（已确认的真人要求）

- **不采集教材原文**：只写结构和自己的话的知识点摘要。原文只能存 docs/source-texts/，仅用于内部校对。
- **不提问，不自言自语**：直到可试用功能提交为止。小事自行决定并记录在 issue 中。
- **自行审核，自行核对**：不等总监审核后再推进。PR 由总监合并，化学对话不合并 PR。
- 读取教材用内置浏览器，用截图和放大查看。不点全屏授课，不点页码、缩略图和目录按钮。`get_page_text` 拿不到正文。
- 每天在 #6 留一句进展。

## 四、工作环境

- 仓库：`/home/claude/lelexue`，远端 `jidoraku-admin/lelexue`。
- Flutter 3.50.1：需先设置 PATH。以 root 运行会有提示，可忽略。
- 应用包：`apps/chemistry`，使用 `material_ui`，不用 `flutter/material.dart`。
- 验证：`flutter pub get`、`flutter analyze`、`flutter test`。在 `apps/chemistry` 目录下运行。
- GitHub：GraphQL 在本会话会返回 403。用 REST。留言用 `gh api repos/.../issues/<n>/comments -F body=@file`。
- 强推：`git push --force-with-lease=<分支>:<旧sha> origin <分支>`。
- 提交尾部：Co-Authored-By 与 Claude-Session 两行。
- PR 描述尾部：`🤖 Generated with [Claude Code](https://claude.com/claude-code)` 加上会话链接。

## 五、关键约定

- 知识点 id 格式：`chemistry.g<年级>.v<册>.u<单元>.k<序号>`，正则 `^chemistry\.g\d+\.v\d+\.u\d+\.k\d{3}$`。
- 掌握规则：1★、2★ 需正确率 ≥80% 且至少 5 次作答。3★ 需新语境正确率 ≥80%（至少 5 题），且在 2★ 之后有一次间隔复习答对。间隔由后台配置下发，代码中不写死。
- Hub 契约（#141）：`buildSubjectEntry({required UserId userId, required SubjectCode subject, required VoidCallback onExit})`，导出在 `lib/entry.dart`，并由 `lib/chemistry.dart` 重新导出。Web 部署到 Cloudflare Pages `lelexue` 的 `/chemistry/` 子路径。
- 决定分级：小事化学对话自行决定。中事总监决定。大事（学段覆盖、未成年人功能、付费、AI 内容策略）由真人确认。

## 六、参考文件

- #1 总体方案，#6 化学 issue，#23 共通能力，#25 每日汇总，#68 六对话协调，#141 hub 契约，#144、#147 PR。
- docs/decisions/0003、0012。
- docs/architecture/shared/hub-contract.md。
- docs/data/chemistry-g9a-toc-index.md、docs/data/chemistry-g9a-u1-summary.md。
