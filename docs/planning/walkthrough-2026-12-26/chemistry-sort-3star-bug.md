# 化学排序「检查没反应」复现（main 09f9525ab，网页版 8099）

## 结论：真缺陷（不是脚本没读到反馈）
S4-3、S7-1 的数据 level=3（3★）。sort_page.dart 的 _onResult 调 scoring.recordAnswer 时没传 newContext，
而 ChemistryScoring 对 level==3 且 newContext==false 直接抛 ArgumentError('3★ 只统计新语境作答')。
异常在 SortEngine.submit() 内（c.onResult 回调）冒出，页面状态不更新，浏览器只在控制台报错（pageerror），界面无任何变化。
其余 8 个排序里：S1-1 为 1★，S2-2/S4-1/S5-1/S6-1/S6-2 为 2★，不走该分支，所以可结算。
化学线程「没能复现」大概率因为单测用的是 1/2★ 题，或没有 3★ 排序题的 widget 测试。

## 行号
- apps/chemistry/lib/slices/f02_sort/sort_page.dart:41-50：_onResult 里 `r.attempt == 1` 时 recordAnswer(...)，没有 newContext 参数（缺陷点）。
- apps/chemistry/lib/scoring/chemistry_scoring.dart:78-80：level==3 && !newContext → throw ArgumentError（抛出处）。（:77 `level==3 && reviewInterval==null` 才 return false；主程序 main.dart:20 / entry.dart:252 设了 reviewInterval，所以会走到 :78 的 throw。）
- 对照：apps/chemistry/lib/slices/quiz_page.dart:69 `newContext: q.level == 3`；slices/pour_sort/pour_sort_page.dart:115 `newContext: widget.level.level == 3`。sort_page 漏了同样写法。
- 数据：apps/chemistry/assets/rj/g9a/data/chemistry_more_sort.json:71（S4-3 "level": 3）、:148（S7-1 "level": 3）。
- 传播：packages/shared/lib/game_kit/engines.dart SortEngine.submit() 末尾 `c.onResult?.call(result)`（约 :755）无 try/catch；
  packages/shared/lib/widgets/sort_order_view.dart:62-68 `_submit` 里 `_last = _e.submit()` 抛出，_last 保持 null、setState 不触发重建，
  onSubmitted（:67 → sort_page setState）也不会被调用。

## 精确操作序列（网页版，真人手点也一样）
S4-3（菜单「实验 · 步骤排序：水的电解：现象检验顺序」）：
1. 进入后先出现「安全提示…」页，点「我读完了」。
2. 初始顺序（seed 13）：连接好装置 / 接通电源 / 观察两极气体的体积 / 检验一极产生的气体 / 断开电源 / 检验另一极产生的气体。
3. 标答：连接好装置 → 接通电源 → 观察两极气体的体积 → 断开电源 → 检验一极产生的气体 → 检验另一极产生的气体。
   只需一次互换：点「检验一极产生的气体」（第4行，y≈313），再点「断开电源」（第5行，y≈367）。
4. 点「检查」（y≈468）。预期：结算页。实际：界面无变化（无「全部在位」、无提示、无结算），控制台 pageerror。
S7-1（「火势较大时的自救流程」）同理：读完安全提示 → 摆成 发现火情/决定撤离/湿毛巾/弯腰低行/拨打火警 → 点检查，同样无变化、同样异常栈（_SortPageState._onResult → ChemistryScoring.recordAnswer）。
对照 S6-1（2★）：同样的点法，换 第4/5 项后点检查 → 立即进结算（「太棒了！3 星 / 一次答对 1/1 题」）。

## 错序与重试
- 错序（S4-3 整个倒序）点「检查」：同样无反馈（第 1 次提交就在 attempt==1 抛错），所以「同一页错序点检查也无可见反馈」成立，也是同一原因，不是「只有标答才无反应」。
- 再点一次「检查」：引擎 attempt=2 不再走 recordAnswer，但此时 sort_order_view 的 _last 仍是 null，_submit 里 `widget.onSubmitted?.call(_last!)` 空指针（TypeError: Cannot read properties of null，控制台连续多条），仍无反馈。
- 标答摆好后第一次点检查：引擎内部 _completed 已置 true（engines.dart submit 里先赋值），之后「检查」「重来」按钮在下次重建后才会变灰；页面已无法再提交，也无法结算——玩家被卡死，只能退出重进。
- 用「重来」也无法恢复到可结算状态（需退出重进；重进为新 State，但仍会同样抛错）。

## 脚本为什么当时只看到「无反馈」
不是语义树漏读：截图（点检查前/后）两张完全相同，只有按钮按下色差；语义树文本也无变化。异常只在 console pageerror，驱动脚本没监听。

## 证据文件（/tmp/walk3/chemistry4/）
- t.js（单题驱动，参数：菜单索引 right|wrong 标签 题号前缀；含 console/pageerror 监听）、t2.js（错序 + 重试）。
- s43_right_*.png（S4-3 标答逐步截图：entered/ready/sel3/swapped3/beforecheck/aftercheck，前后无变化）；s43_wrong_*.png；s43_retry_*.png；
  s71_right_*.png（S7-1）；s61_right_*.png（S6-1 对照，aftercheck 为结算页）。

## 建议修法（未改代码）
sort_page.dart recordAnswer 增加 `newContext: widget.question.level == 3,`（与 quiz_page/pour_sort 一致）。
另建议：加 3★ 排序题的 widget 测试；SortOrderView._submit 对 onResult 异常做保护，避免 _last 为空卡死。
