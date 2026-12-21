# R1 数位竖式「十换一」（试点）

【开发｜数学｜#4438】范围：第 4 单元 1–8 课。模板 T5 数位竖式（新增）。通用要求见 [README.md](README.md)。

## ①玩法规则与动手怎么学会
- 画面：竖式，被乘数拆成各数位的块（个位小方块、十位条、百位板）。学生按乘数一位一位摆出积的各数位块。
- **进位＝十个换一个**：某位凑满十块，学生亲手把这十块拖进「合成」区，并成高一位的一块；不合成就得不到正确结果。进位是这样来的，不靠背口诀。
- 判定：合成后各数位块数等于积的各位，且需进位的位都做过合成。直接摆高位块判错，提示「这一位够十个了，能换吗」。
- 玩法类型：合成类（凑满换高一级）、叠加拼图。连续进位与 0 的乘法放第二关。

## ②文件结构与类名
- `lib/build/place_value_judge.dart`：`PlaceValueItem{id, knowledgePointId, prompt, multiplicand, multiplier, blocksPerPlace, carryPlaces, target, hint}`；`PlaceValueResult{correct, needMergeAt}`；`judgePlaceValue(PlaceValueItem, Map<int,int> placedByPlace, List<int> mergedPlaces)`；`parsePlaceValueItems(String)`。
- `lib/build/place_value_page.dart`：`PlaceValuePracticeLoader`、`PlaceValuePracticePage`、`placeValueConfigFor`、`placeValueFeedback`。
- `assets/pep/g3a/data/math-g3-unit04-place-value-items.json`。
- 测试：`test/place_value_judge_test.dart`、`test/place_value_test.dart`。

## ③状态管理
`StatefulWidget`，每题新建 `DragBuildEngine`（同样板）；合成记录 `mergedPlaces` 放页面 State，不用全局状态；进度走 `MasteryTracker`。

## ④接口
共通同 README §B。题库：`variant: "place_value"`，复用本单元乘法 `apply_choice` 题的数字（读取，不改那份数据）。

## ⑤数据字段（新课只填）
乘数、被乘数、每位的块数、需要进位的数位、目标结果。

## ⑥样板
`lib/build/length_page.dart` + `lib/build/length_judge.dart`。

## ⑦专属测试
- 6×3：个位 18 块不合成判错；合成十块后个位 8、十位 1 判对。
- `carryPlaces` 与实际进位不一致的数据解析抛 `FormatException`。
- 连续进位题可解；乘数含 0 的题不出现多余合成。

## ⑧成长主线（不实现）
产出：数位块、「进位印」；读取：学会进位后解锁连续进位、0 的乘法关。事件名 `math.place_value.carry_done`。
