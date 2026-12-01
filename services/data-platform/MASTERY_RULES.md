# 掌握等级规则文件格式（F1，#92）

规则文件位置：`mastery-rules/<subject>.json`（部署时放在 classpath 或指定目录）。数值由各学科以 PR 维护，数据平台只审核格式。文件名即学科代码，文件内 `subject` 必须一致。

```json
{
  "subject": "english",
  "rules": [
    {"level": 1, "itemType": null, "metric": "accuracy", "threshold": 0.8, "minCount": 5, "window": "all"},
    {"level": 2, "itemType": "application", "metric": "accuracy", "threshold": 0.85, "minCount": 10, "window": "attempt"}
  ]
}
```

| 字段 | 必填 | 取值 |
| --- | --- | --- |
| `subject` | 是 | 小写英文字母，与文件名一致 |
| `rules[].level` | 是 | `1`、`2` 或 `3`；`3` 只能配 `spaced_review_pass`（3★，见 #92 决定 D1 与 gamification §9.1） |
| `rules[].itemType` | 否 | 题型编码字符串；无题型过滤写 `null` 或省略，不能是空字符串 |
| `rules[].metric` | 是 | `"accuracy"`（正确率）或 `"spaced_review_pass"`（间隔复习通过，共通 v1.1） |
| `rules[].threshold` | 见说明 | `accuracy` 必填：数字（不是字符串），0 到 1 之间，如 `0.8`；`spaced_review_pass` 必须省略或 `null` |
| `rules[].minCount` | 是 | 整数，大于 0。`accuracy`：最少作答题数；`spaced_review_pass`：所需通过次数 |
| `rules[].window` | 是 | `"all"`（该知识点全部答题）或 `"attempt"`（最近 minCount 题的滚动窗口）；`spaced_review_pass` 只能为 `"all"` |
| `rules[].reviewGapDays` | 见说明 | `spaced_review_pass` 必填：整数，≥ 1，间隔天数下限（UTC 自然日）；`accuracy` 必须省略或 `null` |

校验规则：
- 未知字段、缺失字段一律拒绝。
- `level = 3` 只能使用 `metric = "spaced_review_pass"`；`accuracy` 只允许 1、2。
- 同一学科每个 `level` 只能有一条规则。
- `rules` 不能为空。
- 任一条不合法则整个文件拒绝加载，不产生部分结果；错误信息会指出字段与位置（如 `rules[1].threshold 须在 0–1 之间`）。

示例（3★ 间隔复习）：

```json
{"level": 3, "itemType": null, "metric": "spaced_review_pass", "threshold": null, "minCount": 2, "window": "all", "reviewGapDays": 7}
```

代码入口：`MasteryRuleLoader.load(Path)`（学科取自文件名）或 `MasteryRuleLoader.parse(json, expectedSubject)`；格式错误抛出 `MasteryRuleFormatException`。

与共通 gamification §9.2（字段对照，v1.1）逐项一致：未列出字段一律拒绝；`accuracy` 仅 level 1、2；`spaced_review_pass` 的 `threshold` 省略或 null、`reviewGapDays` 必填且 ≥1、`window` 只能为 `all`。
