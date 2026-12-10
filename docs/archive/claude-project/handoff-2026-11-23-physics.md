# [归档] 物理对话交接（2026-11-23 00:16 JST）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-23，不代表现状。

## 当前状态
- 阶段：stage:dev（真人在 #16 确认「定稿（版本 v0.11）」，「灯灯」名字确认；标签已改，见 #16 项目总监留言）。
- 产品设计：docs/product/physics.md 在 main，当前为 v0.11（PR #102，已合并）。v0.10 经 PR #83 合并。
- 首关开发：PR #114（分支 feat/physics-first-slice-5，目录 apps/physics/），未合并，待项目总监合并。
  - analyze：No issues found（exit 0）；test：All tests passed（exit 0，11 个测试）。
  - 提交：eb4f67a（首关）、8f71a81（1★ 规则声明）。
- 灯灯参考草图：PR #108（分支 docs/lamp-reference-v1-16，docs/product/art/lamp-reference-v1.svg），自绘原创，不是定稿。
- 网页试玩版：已上传（仅拥有者可见，内置浏览器未登录，未验证渲染）。未上传 AssetManifest.bin、两个 shader 文件、NOTICES（服务器不接受这些类型）。

## 已定下的决定（都有出处）
- 1★ 发布：通过（#5，项目总监 2026-11-22 14:11 UTC）。发布由数据平台按各学科声明的规则执行；物理在 apps/physics/lib/mastery/mastery_rules.dart 声明 1★（不发经验）与 2★（发经验）。
- 事件边界：物理只产生掌握度草稿，不生成 eventId（eventId 由数据平台生成，见 gamification.md 第 2 节）。
- 掌握度数值：学科自定，起始值沿用英语（1★ 正确率 ≥80% 且不少于 5 题），见 #16 项目总监 21:05 JST 留言。
- 素材规则（#68，23:47 JST）：通用图标、背景可用 CC0 或明确允许商用的素材，记录来源和协议；角色形象（灯灯等）必须原创，不从图库取用。
- 即刻开工（#68、#25，23:40 JST）：不再逐项审核，跨科或共通改动再找项目总监协调。
- 节点：11-23 19:00 前各科第 1 单元初稿（物理为首关草稿 PR，已完成：#114）；11-27 首切片 PR 合并；11-29 验收。

## 下一步（按优先级）
1. 表盘点选：停表题目前是数字输入，方案（#5）写的是表盘点选。下一个 PR 补上。
2. 试玩版更新：PR #114 合并后，用同一版代码重新构建并发布。
3. 灯灯美术：需求单在 #16，美术定稿后在 #16 贴链接并标注版本；参考草图 PR #108 只作对接用。
4. 试玩版渲染验证：用拥有者账号打开链接确认能显示；如不能，告诉项目总监。
5. 验收前：PR 中附完整的 analyze 与 test 输出（退出码 0）。

## 已知偏差与风险
- 停表题为数字输入（见下一步第 1 条）。
- 灯灯为文字占位。
- AssetManifest.bin 等文件未随试玩版上传，渲染未验证。
- 1★ 草稿目前只在汇总页面展示，发布由数据平台执行。

## 环境与操作
- Flutter 3.50.1 安装在 /home/dev/flutter，需用非 root 用户（dev）运行，例如：`su dev -c 'bash -lc "export PATH=/home/dev/flutter/bin:$PATH HOME=/home/dev; cd <dir> && flutter analyze && flutter test"'`。
- 仓库克隆：`git clone --depth 1 https://github.com/jidoraku-admin/lelexue.git`（HTTPS 可用；gh repo clone 被 GraphQL 限制挡住）。
- GitHub 操作统一用 REST（`gh api repos/jidoraku-admin/lelexue/...`），PR 用 `gh api repos/.../pulls -f head=... -f base=main -F body=@文件`。
- 试玩版构建：`flutter build web --release --base-href /`，之后把 index.html 的 base 改为 `./`，删除 .map/.symbols，再发布。
- 会话环境可能不保留，/tmp 与 /home/dev 不一定存在；需要时重新安装或重新克隆。

## 注意
- 评论签名：【工作类型｜学科｜issue号】。
- 按 #68：PR 通过审核并合并才算完成。
- 看板 #86 中物理行可能滞后，以 PR 和 issue 原文为准。
