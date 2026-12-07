# MA-04-a 视角配对题目数据核对（数学-17，#1281）

【设计｜数学｜#3】依据：0040（依赖完成即开工）；S-13-c 已完成（PR #774）；MA-01-b 已完成（PR #972）。

核对对象：`apps/math/assets/data/math-g3-unit01-items.json` 中 k001、k004。

| 题 | id | itemType | 选项数 | 正确项 index | status |
| --- | --- | --- | --- | --- | --- |
| k001 | math.g3.v1.u01.i001 | math.match_viewpoint | 3 | 0（正方形） | draft |
| k004 | math.g3.v1.u01.i004 | math.match_viewpoint | 3 | 0（长方形） | draft |

- 题干、正确答案、干扰项、hint、explanation 字段齐全，来源为原创（0003）。
- status=draft：发布需真人审核记录（0016），不在本行范围。
- 判定接入测试已有 `test/unit01_match_viewpoint_test.dart`、`test/unit01_items_judge_test.dart`，本行不改。
