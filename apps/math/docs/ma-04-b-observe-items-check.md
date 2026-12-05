# MA-04-b 观察选择题目数据核对（数学-18，#984）

【开发｜数学｜#3】依据：0040（依赖完成即开工）；S-13-b 契约 v1 已合并；MA-01-b 已完成（PR #972）。

核对对象：`apps/math/assets/data/math-g3-unit01-items.json` 中 k002、k003、k005、k006。

| 题 | id | itemType | 选项数 | 正确项 index | status |
| --- | --- | --- | --- | --- | --- |
| k002 | math.g3.v1.u01.i002 | math.observe_choice | 3 | 0 | draft |
| k003 | math.g3.v1.u01.i003 | math.observe_choice | 3 | 0 | draft |
| k005 | math.g3.v1.u01.i005 | math.observe_choice | 3 | 0 | draft |
| k006 | math.g3.v1.u01.i006 | math.observe_choice | 3 | 0 | draft |

- 题干、答案、干扰项、hint、explanation 字段齐全，来源为原创（0003）。
- k006 维持观察选择（0045，MA-04-c）。
- status=draft：发布需真人审核记录（0016），不在本行范围。
- 判定接入测试（MA-04-d）已有 `test/unit01_items_judge_test.dart`，本行不改。
