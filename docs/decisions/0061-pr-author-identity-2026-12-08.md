# 0061 工作流决定：PR 须由 jidoraku-admin 身份开立（2026-12-08）

- 决定人：对话项目总监（真人授权处理）；记录人：对话项目总监
- 分级：中事（工作流程）
- 关联：0032（审核通过即合并）；0040（事件驱动）；CLAUDE.md「工作方式」

## 背景

科目事件循环（.github/workflows/subject-role-loop.yml）由 PR 事件触发。实测：
- 由 jidoraku-admin 开立的 PR，审核 run 正常触发。
- 由 claude[bot] 开立的 PR（物理 #1494、#1500、#1507、#1489，数学 #1526），事件已投递但从未生成 run，审核无法执行。
- 对比验证：同一物理分支由 jidoraku-admin 开立的空提交 PR（#1653）立即触发并成功。

## 决定

1. 所有学科泳道与共通、数据平台泳道开立 PR，统一使用 jidoraku-admin 身份（gh api 的 POST repos/jidoraku-admin/lelexue/pulls）。
2. 不再使用 claude[bot] 作者开立 PR。已由 claude[bot] 开立的开放 PR，已由总监关闭并以 jidoraku-admin 身份重开：#1494→#1654、#1500→#1655、#1507→#1656、#1489→#1657、#1526→#1658。
3. 分支名、PR 标题与内容保持不变。WBS 状态回写等其他规则不变。
4. 本决定不改变审核泳道的定稿与验收口径（0053）。
