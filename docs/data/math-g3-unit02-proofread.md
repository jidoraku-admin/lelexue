# 数学三年级上册第 2 单元「混合运算」题库整理记录（MA-16）

依据：`docs/data/math-g3-unit02-knowledge-points.json`（MA-15，k001–k011）与 `docs/data/math-g3-unit02-textbook-notes.md`；原文 `docs/source-texts/math-g3a-u02-p06.md` 至 `p19.md` 仅内部核验（0012），本记录不含教材原文。

## 一、数据文件

- `docs/data/math-g3-unit02-items.json`：question-model v1（0022），题型沿用 `math.observe_choice`（单选 3 项），11 个知识点各 6 题，共 66 题，status 为 draft，不依赖图片，视视提示放在 `params.hint`。
- 知识点只声明 1★（0009）；2★/3★ 归 MA-18。

## 二、核对结论

- 题目一律原创，数字与情境不照抄教材（0003）；不使用页内标注「以截图为准，待复核」的数字。
- 逐题核算：每题仅一个正确选项，三个选项互不相同，正确选项位置按 `(题序 + 知识点号) mod 3` 打乱；数值题的答案与干扰项由脚本按表达式计算后写入，文字题人工核对。
- 不入题库的开放题（沿用 MA-15 笔记）：书页 11 第 12、14、15 题（算式比较发现、线段图求和、不等式求未知数）、书页 17 第 10 题（购票方案）、书页 19 第 4 题（讲故事）。k011 线段图以文字描述线段关系，不使用图片（图片支持随 MA-30）。
- 视视口吻按 MA-14：短句，一次一个要点，不否定学生。

## 三、给下游的接口

- MA-RV-47：产出审核（含内容定稿），通过后 validation 由 pending 改为 checked。
- MA-17：单元清单「数据文件」字段使用 `math-g3-unit02-*`，题型 `math.observe_choice`；入口文案见 `docs/product/math-unit02-entry-copy.md`。
