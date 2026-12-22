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
