# C-R1 分类篮（替换下落抢答）

【开发｜化学｜#3437】范围：u01.l1 的 drop、drop2；模板「分类篮」新增，可沿用到 u03.l3、u06.l1。通用要求见 [README.md](README.md)。玩法类型：分类消除（把物品拖进两个篮子）。

## ①玩法规则与动手怎么学会
- 画面：若干物品卡，两个篮子「物理变化」「化学变化」。学生把卡拖进篮子；篮子外框显示判断依据（有没有新物质生成）。
- 放错不扣分，卡弹回并提示「再想想：变完还是原来的物质吗」；放对卡片落入篮子并显示 `reason`。
- 去掉下落形式（有催促感，与 0081 冲突）。一组 5–6 张卡，无计时。
- 动手学会：亲手分类并看依据，把「新物质」判据用到具体例子上。

## ②文件结构与类名
- `lib/content/basket_model.dart`：`BasketItem{id, label, illustration, basketId, reason}`、`BasketQuestion{id, knowledgePointId, title, baskets, items, groupSize, safety, explain}`；`judgeBasket(BasketQuestion, Map<String,String> itemToBasket) → BasketResult{correctIds, wrongIds}`；`parseBasketQuestions(String) → List<BasketQuestion>`（校验 `item.basketId ∈ baskets`；不合法抛 `FormatException`）。
- `lib/slices/basket/basket_page.dart`：`BasketPage({required ChemistryScoring scoring, required BasketQuestion question})`。拖拽用 `DragBuildEngine`（篮子作槽位），共通如有分类组件先在 #4255 询问。
- `assets/rj/g9a/data/chemistry_basket.json`；旧 `unit1_drop*.json` 作迁移来源，迁移后 `u1_drop_select` 退役。
- 测试：`test/basket_model_test.dart`、`test/basket_page_test.dart`。

## ③状态管理
`StatefulWidget`；`itemToBasket` 放页面 State；每张卡首次放置计一次 `recordAnswer`（`questionId` 为 item id），重放不再计。

## ④接口
共通同 README §B。题库：分类判断题（`u01.k001`）；`knowledgePointId` 沿用现有。

## ⑤数据字段（新课只填）
`items[{label, illustration, basketId, reason}]`、`baskets[]`、`knowledgePointId`、`groupSize`。

## ⑥样板
`lib/slices/f02_sort/sort_page.dart`，数据加载参照 `lib/content/sort_loader.dart`。

## ⑦专属测试
- 蜡烛熔化放「物理」判对、放「化学」判错；全放对 `wrongIds` 为空；顺序无关。
- `basketId` 不在 `baskets` 抛 `FormatException`。
- 页面树无下落动画、倒计时组件；放错只出提示不泄露答案。
- 用 u03.l3 的 fixture（元素、单质、化合物分类）喂同一页面跑通。

## ⑧成长主线（不实现）
产出：「分类师」印章；读取：u01 学完解锁。事件名 `chemistry.basket.group_done`。
