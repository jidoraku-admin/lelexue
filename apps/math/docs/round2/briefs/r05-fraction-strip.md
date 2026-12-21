# R5 分数条拼板

【开发｜数学｜#4438】范围：第 6 单元 5、6 课（比较大小、同分母加减），并补 4 课以后题量。模板 T8 分数条（现有 `fraction` 扩成模板）。通用要求见 [README.md](README.md)。

## ①玩法规则与动手怎么学会
- 切分：把一条切成 N 份、取几份。
- 比较：两条同长的条并排，涂出 a/b 与 c/d，看谁长，再选「大于／小于／等于」（选只是确认，答案先由眼睛看到）。
- 同分母相加减：两条条块头尾接在一起，数总共几份；减法拿走几份看剩几份。
- 判定：份数与取法等于目标；比较题的结论由两条实际长度推出，不由页面写死。
- 玩法类型：切分与拼板类。

## ②文件结构与类名
- 复用并扩展：`lib/build/fraction_judge.dart`、`lib/build/fraction_page.dart`（`FractionStrip` 在 `lib/tools/tool_pages.dart`，并入模板时保持其对外签名）。新增 `FractionItem` 的字段只做向后兼容扩展，旧数据仍能解析（`test/fraction_judge_test.dart` 保持通过）。
- 数据：在 `assets/pep/g3a/data/` 为 5、6 课新增 `math-g3-unit06-fraction-ops-items.json`。测试：扩 `test/fraction_judge_test.dart`，新增 `test/fraction_ops_test.dart`。

## ③状态管理
同现有 `fraction_page.dart`；加法用「第二条接在第一条后」的页面 State，分数运算在判定文件用整数份数做（不用浮点）。

## ④接口
共通同 README §B。题库：`variant` 新增 `fraction_compare`、`fraction_add_same`、`fraction_sub_same`。

## ⑤数据字段（新课只填）
分母、取的份数、比较对象、目标相加份数。

## ⑥样板
`lib/build/fraction_page.dart`（同页扩展）与 `lib/build/length_page.dart`。

## ⑦专属测试
- 3/8 + 2/8：接起来 5 份判对；超过 1 的和（如 5/8+4/8）按数据允许与否处理。
- 比较：3/5 与 2/5 的结论由份数推出；不同分母的题（若数据出现）解析抛 `FormatException`。
- 全程整数运算，无浮点比较。

## ⑧成长主线（不实现）
产出：分数条块（几分之一的块可被后面的玩法当材料）；读取：学会同分母后解锁加减关。事件名 `math.fraction.done`。
