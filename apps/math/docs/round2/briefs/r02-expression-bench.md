# R2 算式拆解台

【开发｜数学｜#4438】范围：第 2 单元 1–7 课。模板 T2 算式拆解台（新增，吸收现有 u02 动画）。通用要求见 [README.md](README.md)。

## ①玩法规则与动手怎么学会
- 画面：算式拆成一串运算牌；学生把运算牌拖进「先后」槽排顺序，括号牌圈住一段；点「执行」后逐步亮出每一步的结果块。
- 顺序不对结果就不同，当场看见（例如 8+2×3 先加得 30，先乘得 14）；「比一比」模式并排放有括号与无括号两台。
- 判定：运算次序等于数据里的 `order`（允许同级运算中等价的顺序，由数据列出 `equivalentOrders`）；括号位置等于 `parens`。
- 玩法类型：排序拼图。

## ②文件结构与类名
- `lib/build/expr_judge.dart`：`ExprItem{id, knowledgePointId, prompt, tokens, parens, order, steps, hint}`；`ExprResult{correct, firstWrongStep}`；`judgeExpr(item, List<int> chosenOrder, List<ParenSpan> chosenParens)`；`evaluateSteps(item, order) → List<int>`；`parseExprItems(String)`。
- `lib/build/expr_page.dart`：`ExprPracticeLoader`、`ExprPracticePage`、`exprConfigFor`（`DragBuildConfig`，`ordered: true`）、`exprFeedback`。
- `assets/pep/g3a/data/math-g3-unit02-expr-items.json`。测试：`test/expr_judge_test.dart`、`test/expr_test.dart`。
- 现有 u02 先算哪步动画保留，作为「学」屏；本页是「练」。

## ③状态管理
页面 State 存已选次序与括号；执行结果只从判定函数算，不在页面里重复算术。

## ④接口
共通同 README §B。题库：`variant: "expr_order"`，复用本单元 apply 题的算式。

## ⑤数据字段（新课只填）
算式记号列表、括号位置、正确运算次序、每步中间结果、同级可交换的次序。

## ⑥样板
`lib/build/length_page.dart`；有序槽位样板见 `lib/dragbuild/drag_build_puzzles.dart`。

## ⑦专属测试
- 8+2×3：先加判错并显示结果 30≠14 的方向提示（不直接给 14）；先乘判对。
- (8+2)×3 括号位置错判错。
- 同级运算（2-1）：从左往右与允许的等价次序都判对。
- `steps` 与 `evaluateSteps` 不一致的数据解析抛 `FormatException`；除不尽、负数中间结果的题不得出现。

## ⑧成长主线（不实现）
产出：运算牌（乘除牌、括号牌）；读取：先学「先乘除」才能用括号牌。事件名 `math.expr.order_done`。
