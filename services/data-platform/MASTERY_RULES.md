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
| `rules[].level` | 是 | `1` 或 `2`（3★ 暂不支持，见 #92 决定 D1） |
| `rules[].itemType` | 否 | 题型编码字符串；无题型过滤写 `null` 或省略，不能是空字符串 |
| `rules[].metric` | 是 | 只能是 `"accuracy"`（共通 v1） |
| `rules[].threshold` | 是 | 数字（不是字符串），0 到 1 之间，如 `0.8` |
| `rules[].minCount` | 是 | 整数，大于 0 |
| `rules[].window` | 是 | `"all"`（该知识点全部答题）或 `"attempt"`（最近 minCount 题的滚动窗口） |

校验规则：
- 未知字段、缺失字段一律拒绝。
- 同一学科每个 `level` 只能有一条规则。
- `rules` 不能为空。
- 任一条不合法则整个文件拒绝加载，不产生部分结果；错误信息会指出字段与位置（如 `rules[1].threshold 须在 0–1 之间`）。

代码入口：`MasteryRuleLoader.load(Path)`（学科取自文件名）或 `MasteryRuleLoader.parse(json, expectedSubject)`；格式错误抛出 `MasteryRuleFormatException`。
