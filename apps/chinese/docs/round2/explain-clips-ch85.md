# 语文-讲解脚本与演示数据（CH-85）

【开发｜语文｜#4172】依据：`assessment.md` §3、`briefs/07-explain-shorts.md`、`docs/planning/round2-play-and-explain-2026-12-21.md` §3.5（只换数据，0082）。

数据文件：`apps/chinese/assets/tongbian/g3a/chinese-explain-clips.json`；校验：`apps/chinese/test/explain_clips_data_test.dart`。

## 内容
| 片类 | 模板 | 条数 | 说明 |
| --- | --- | --- | --- |
| A 读句想画面 | explain-short/read-and-imagine | 26（每课一条） | 三问＋配音文本＋片段文件名占位；配音取本课学习关 skill 屏提要 |
| B 偏旁为什么管字义 | explain-short/radical-to-meaning | 14（出现课数最多的偏旁） | 偏旁、例字（取自字卡）、三问 |
| C 找答案句 | explain-short/find-answer-sentence | 8（每单元一条） | 只写数据槽位 passageId/stem/answerSentenceIndex，运行时由题库取，不放短文 |
| 操作演示 | 字卡拆字拼字（要求页 01）、词卡拖拼（要求页 02） | 每课一项 | `lessons[].radicalDemo.fill` 填偏旁与例字；`wordTileDemo` 指向现有句中选词数据 |

## 约定
- 新课只增数据：加一课＝在 `clips`、`lessons` 各加条目，不改代码。
- 教材内容只写提要，不放原文（0003、0012）；例句由私有库自拟原创。
- 人物只用 xiaoya、gugu、huahuajie、daqing-yeye；每片 ≤60 秒；成片须人看。
- `status: script-ready` 表示脚本就绪、待私有库出片；`clip.filePlaceholder: true` 表示片段文件名仅占位。
- 接口以共通 S-63-c 的 `explain-videos.md` 为准（目前尚未提供），字段名为草案，届时只做字段映射。
- 未覆盖：词语配图（一词一图）、句中运用（k150）具体句子数据，沿用现有题库与要求页 02。
