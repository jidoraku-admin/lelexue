# 物理讲解数据（PH-IN-38）

`explain_scripts.json`：22 课「讲明白」换讲解的数据（18 课套通用互动模板 T1–T6，4 课出短片）。

- 每课 `script` 含三问：`what`（是什么）、`why`（为什么）、`demo`（演示什么）。
- `mode: template`：写 `template`/`templateName`/`fill`，只填数据，不新增专用页面（0082）。
- `mode: clip`：写 `clip`（clipId、时长、配音文本、交付文件名占位、状态），交私有库按模板出片，成片须人看（0083）。
- 保留文字、嵌工坊只读版的 4 课（2-5、3-5、5-5、6-4）与已讲明白的 2 课（1-3、1-4）不在本文件的 lessons 中，分别列在 `keptTextEmbedOnly`、`keptAsIs`。
- 教材内容均为自写提要，不含原文（0003/0012）；无学生数据。
- 字段名待共通 S-63-c 的 `docs/architecture/shared/explain-videos.md` 合并后对齐。
