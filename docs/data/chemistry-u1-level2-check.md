# 化学第一单元 2★ 应用题核对（C1-04-c，化学-03）

【开发｜化学｜#954】依据：决定 0035 第 7 条（CD-10：保留 #304，#266 视为重复）。核对对象：#266（选择题 2★，现已迁入 `chemistry_unit1_questions.json`，#327）与 #304（下落选择 2★，`unit1_drop_level2.json`）。

## 结论

1. 两批题目玩法不同、题干不重复：#266 为选择题（u1a-l2、u1b-l2 共 12 题）；#304 为下落选择（u1drop-l2，6 题，答案只有 chemical/physical，k001）。题 id 全表唯一，同知识点题干无重复。
2. #266 与 #304 均已合并，且 #266 内容已随 #327 数据化，不存在可关闭的在审 PR。0035 第 7 条的「#266 视为重复」按「两批保留、不再新增重复 2★ 题，后续 2★ 题以 #327 数据文件为准」执行。
3. #304 六题逐题核对：蜡烛燃烧生成水（化学）、食盐溶于水（物理）、牛奶变酸（化学）、液态空气分离（物理）、面团发酵（化学）、铜丝拉长（物理）；答案与解析一致，解析写明判断依据（有无新物质）。
4. 两批均标 reviewStatus=pending-human-review；契约 v1 迁移仍待（见 docs/architecture/shared/review-chemistry.md §1）。题目发布前按 S-14 发布规范审核。

## 验证

- `cd apps/chemistry && flutter analyze`：No issues found!
- `cd apps/chemistry && flutter test`：109 tests passed.
- base head sha：fb644447f707fb64d6ab380a43dedcc6cf8424b0
