# 物理 3.3 学页「第 5 屏大片空白」复现证据（只读，未改仓库）

- 仓库检出 sha：`20c51a3c078c24868c14f8d1b88aaa3f133dc1fd`（origin/main 20c51a3c0，提交时间 2026-12-26 07:18:01 UTC）
- 网页包构建时间：apps/hub/build/web/main.dart.js mtime 2026-12-26 07:19:09 UTC（index.html 07:19:09）；服务 http://127.0.0.1:8099/
- 入口：hub → 第三章「第 3 节 汽化和液化」→「学：本课学习」（entries2.json 的 3.3-learn），脚本 /tmp/walk3/physics6/run.js（`node run.js W H`），数据 apps/physics/assets/pep/g8a/learn/ch03.json 的 lessonId=ch03-l3，共 6 屏。

## 屏号对照（ch03-l3，页面上显示「第 N / 6 屏」）
1 phenomenon「烧水时，壶底先冒小泡…」+ compare 图
2 sim「给水加热，先猜沸腾后温度会怎样…」+「动手试一试」（只有一句话+一个按钮）
3 card「液体沸腾时温度保持不变…」+ drag_param
4 card「汽化有蒸发和沸腾两种方式…」+ compare
**5 check「水沸腾以后，撤掉火，沸腾会怎样？」三选项 + step_through（看条件/撤火/下结论）← 被报「大片空白」的屏**
6 keypoints「本节要点」+ compare

## 各视口第 5 屏（标识：「第 5 / 6 屏」，题干「水沸腾以后，撤掉火，沸腾会怎样？」）
朗读喇叭 y = 内容块顶端；进度行「第 5/6 屏」在 y≈175，所以顶部空白 ≈ 喇叭 y − 190。

| 视口 | 喇叭 y | 顶部空白 | 截图（/tmp/walk3/physics6/） | 答对后 |
|---|---|---|---|---|
| 390×844 | 249 | ≈60px（轻微，不算大片） | n5_390x844.png | n5b_390x844.png |
| 390×1100 | 377 | **≈190px（复现：上半屏大片空）** | n5_390x1100.png | n5b_390x1100.png |
| 360×640 | 199 | 0（内容溢出，被底栏「上一屏」遮住步骤卡） | n5_360x640.png | n5b_360x640.png |
| 1280×800 | 217 | ≈25px（内容区限宽 840 居中） | n5_1280x800.png | n5b_1280x800.png |

全屏号截图：n1…n6_{390x844,390x1100,360x640,1280x800}.png；每屏语义节点坐标在 out_*.json。
停在第 5 屏时（未答）无「下一屏」按钮（checkOpen 时隐藏）；答对「停止沸腾」后出现「下一屏」。

## 相邻屏对比（喇叭 y，越大上方越空）
| 视口 | 屏1 | 屏2(sim) | 屏3 | 屏4 | 屏5 | 屏6 |
|---|---|---|---|---|---|---|
| 390×844 | 687* | 388 | 199 | 199 | 249 | 199 |
| 390×1100 | 697* | 516 | 215 | 305 | 377 | 301 |
(*屏1 语义树里的坐标在滚动层，不可比，略)
- 屏4、屏6 是纯文字+compare，在 1100 高上也有 115–110px 顶空白（305/301）；屏3 文字多，几乎无空白。
- **屏2(sim) 的空白最大：844 高上就有 ≈200px 顶空白、下方同样空，1100 高 ≈325px**（整屏只有一句话+一个按钮）。若走查记的是「第 5 屏」而实际指的是 sim 屏（第 2 屏），或把屏序算错，二者现象一致。
- 屏5 空白随视口高度线性增大，属同一机制。

## 原因（布局高度问题，不是加载失败）
apps/physics/lib/learn/learn_page.dart:
- L188–L199：`Expanded > LayoutBuilder > SingleChildScrollView > ConstrainedBox(minHeight: c.maxHeight) > Column(mainAxisAlignment: MainAxisAlignment.center …)`。内容矮于可用高度时，整块（喇叭+题干+选项+step_through）被垂直居中，上下各留空白。注释 L192「纯文字屏内容居中放大，下半屏不留整块空白（PH-IN-42）」——该居中本为纯文字屏设计，但对所有屏类型（含 check、sim）都生效。
- L224–L229：非 `_centered` 的屏（check/sim）用 `Align(topCenter)`，但外层 Column 的 center 已把它整体下移，所以 topCenter 不起作用。
- `_centered`（L294）只含 phenomenon/card/keypoints；check/sim 不在内，却吃到外层居中。
- sim 屏（屏2）本身没有嵌入互动区，只是文字+「动手试一试」按钮（数据 ch03.json lessons[2].screens[1]，simId=ch03_boiling_observation），所以空白更突出。

## 判定（四选一）
**布局高度问题**（内容被 Column.center 垂直居中，视口越高上半屏越空）；同时是「该屏内容本来就少」的叠加。
- 非「互动区未加载」：screen5 的 step_through 与选项都渲染、可点（答对出现「答对了！」）。
- 非「图缺失」：该屏无图，visual 为 step_through 组件。
- 控制台：无与本屏相关的 pageerror。console 有 74 条 error/warning，网络 36 条失败，都是启动时的探测请求，四个视口一致，与屏5无关：
  - 404：`/assets/assets/pep/g8a/learn/ch0{1..6}.json`、`learn/ui.json`、`data/catalog.json`、`hub-ui.json`、`knowledge-points.json`、`levels.json`、`art/ch0N.svg`、`explain/*.json`、`data/pep/*.json`、`editions.json`、`rj/g9a/...`（全部是裸 `assets/assets/...` 前缀；正式路径在 `assets/packages/lelexue_physics/assets/...`，该包内存在 ch03.json，页面内容正常渲染，说明是前缀回退探测）。
  - `fonts.gstatic.com Roboto` 被 harness 拦截（ERR_FAILED），非产品问题。

## 推测修法（未改）
learn_page.dart L194–L195 的 `mainAxisAlignment` 仅在 `_centered(s)` 时用 center，其余（check/sim）用 `start`；或限制 minHeight 居中的最大偏移量。
