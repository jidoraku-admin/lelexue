# 断开 Google 域名后的外链复测记录（S-68-f，Refs #4255 #3293）

目的：阿里云大陆上线后用户访问不到 Google 域名。复测五科 Web 产物是否还会向外链请求字体或脚本，补 S-56-a 的复测。

## 方法
1. 云端槽按 `scripts/web/build_web.sh` 同样参数构建六个入口：`flutter build web --release --no-web-resources-cdn --base-href <路径>`（hub 为 `/`，学科为 `/<学科>/`），基于 main fb83226e4，Flutter 3.50.4。
2. 用新增脚本 `scripts/web/check_external_requests.py <产物目录>` 扫描产物内所有 `http(s)://` 地址并分类，同时检查：
   - `index.html` 没有外部 script/link/img/iframe/source 引用；
   - `flutter_bootstrap.js` 含 `"useLocalCanvasKit":true`，且 `canvaskit/` 目录随产物发布；
   - `assets/FontManifest.json` 登记 NotoSansSC。
   任何未登记外链或自托管缺失，退出码为 1。脚本自带 5 个测试（`scripts/web/test_check_external_requests.py`）。

## 结果
hub、english、math、chinese、physics、chemistry 六个产物扫描结果一致：**通过，未登记外链为 0，外部 script/link 引用为 0**。产物里出现的地址分三类：

| 类别 | 地址 | 是否发请求 |
|---|---|---|
| 文档/注释 | flutter.dev、docs/api.flutter.dev、github.com、developer.mozilla.org、web.dev、wicg.github.io、pub.dev | 否，仅在注释或报错文案里 |
| 引导脚本死分支 | `https://www.gstatic.com/flutter-canvaskit` | 否，`useLocalCanvasKit` 为 true 时不走，CanvasKit 从本站 `canvaskit/` 加载 |
| 引擎回退字体基址 | `https://fonts.gstatic.com/s/` | 仅在文字用到 NotoSansSC 子集和 Roboto 都没有的字符时才请求；常用字在子集内，首屏不触发 |

首屏没有任何外链字体或脚本请求；中文字体由 `packages/shared/NotoSansSC`（400/700）随站点自托管，所以首屏汉字不依赖 Google 字体。

## 边界（如实记录）
- 本环境没有浏览器，没有做真实浏览器的首屏截图和断网实测；上面的结论来自构建产物扫描，与 `web-fonts-selfhost.md` 一致。浏览器实测仍归 S-56-a（jidoraku02 由总监发布时做）。
- `fonts.gstatic.com/s/` 是引擎内置回退，子集外的生僻字在大陆网络下仍可能显示方框。要彻底去掉，需扩充字体子集，不在本行范围。

## 以后怎么复测
构建后运行 `python3 -I scripts/web/check_external_requests.py dist/web/<目录>`，输出表格与上表逐类对应；出现「未登记」即为新增外链，须先处理再发布。

## 浏览器拦截实测（S-56-c，12-27，部分）
云端槽可装 Playwright + Chromium（`pip install playwright && python3 -m playwright install chromium`，注意不要用 `python3 -I`，会屏蔽用户目录里的 playwright）。新增 `scripts/web/browser_block_external_fonts.py <产物目录> <base-href> [截图目录] ["x,y;x,y"]`：本地起静态服务，拦截并记录所有非本机请求（含 gstatic.com、googleapis.com），有外部请求退出码为 1。

- 实测：main 82a18a64e，`flutter build web --release --no-web-resources-cdn --base-href /chemistry/`，Chromium 161 打开化学入口，等 15 秒：**外部请求 0，本机请求失败 0，首屏汉字无方框**（NotoSansSC 子集 + Roboto 本地加载）。
- 未做：进入课题页的实测。Flutter 画布无 DOM，脚本用坐标点击，本次点击「E1」未触发跳转（原因未查清），所以化学课题 2 学页、其余四科的页面仍未走过。其余入口也未逐个构建。后续需要能稳定进入课页的办法（如开启语义树按文字点击，或带测试 UserId 的 profile 构建）。

### 12-28 补充：语义树点击（S-56-c，仍为部分）
`browser_block_external_fonts.py` 新增 `walk` 参数（第 5 个参数，或环境变量 `WALK=1`）：先点击 `flt-semantics-placeholder` 开启语义树，Flutter 画布的按钮就以 `flt-semantics[role=button]` 出现在 DOM 里，可按文字定位并用真实鼠标点击，不用猜坐标。用法：`python3 scripts/web/browser_block_external_fonts.py <产物目录> <base-href> <截图目录> "" walk`。

- 实测：main a2982b08a，化学入口构建同上。语义树可开启，首屏按钮读出「E1 氧气的收集」「E3 氧气的检验」；外部请求 0，本机请求失败 0。
- 仍未通过：点击 E1/E3 后页面不跳转，浏览器控制台报 `Null check operator used on a null value`（release 压缩栈，位置不明）。化学 `lib/main.dart` 是开发用单入口（userId 写死 local-dev），可能不是学生真实路径，也可能是无头 Chromium + swiftshader 的限制。下一步：用 `HUB_DEV_USER_ID` 的 profile 构建（`build_web.sh`）从 hub 进入各科，看能否稳定进课页；若 profile 构建里可复现，向化学对话提问题。
- 因此化学课题页与其余四科页面的无外链、无方框实测仍未完成，S-56-c 保持「进行中」。

### 12-28 再补：从 hub 进入五科课页（S-56-c，仍为部分）
化学单入口的 Null check 在 hub 路径下不复现。脚本新增 `deep` 参数：`python3 scripts/web/browser_block_external_fonts.py apps/hub/build/web / <截图目录> "" walk deep`，进入学科后再按「继续学习 / 第 1 节 / 学」优先级点两层进课页。

- 构建：`cd apps/hub && flutter build web --profile --no-web-resources-cdn --base-href / --dart-define=HUB_DEV_USER_ID=dev-user-1`（Flutter 3.50.4，Chromium 161，拦截 gstatic.com、googleapis.com 及一切非本机域名）。
- 结果：hub 首屏、我的成长、登录、我、五科入口全部走过；数学进到「第 1 课 观察简单的立体图形」学页，物理进到第一章学页，化学进到课题 1 学页（截图汉字、数字、按钮无方框）。**外部请求 0，本机请求失败 0。**
- 未完成：语文深入两层仍停在单元页（点击后按钮不变，未查因）；英语停在开场动画「跳过」；含上下标、箭头的化学式页（如课题 2 学页）与各科练、闯页未逐屏走到。S-56-c 仍为「进行中」。
