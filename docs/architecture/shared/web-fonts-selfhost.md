# Web 中文字体与资源自托管实测（S-56-a，Refs #3293）

实测对象：`apps/hub`，`flutter build web --release --no-web-resources-cdn`，基于 main 0b9eb339d（Flutter 3.50.3 stable）。

## 结论
1. **CanvasKit 随站点发布**：`flutter_bootstrap.js` 的 buildConfig 含 `"useLocalCanvasKit":true`，运行时从 `canvaskit/` 本地目录加载（canvaskit.wasm 7.3 MB 等），不访问 `www.gstatic.com/flutter-canvaskit`。产物中该 URL 仅出现在引导脚本的死分支里（`useLocalCanvasKit` 为 true 时不会走到）。
2. **中文字体已进包**：`assets/FontManifest.json` 登记 `packages/shared/NotoSansSC`（400 / 700 两个字重），随主题默认字体生效，字体文件由站点自托管。许可见 `packages/shared/assets/fonts/OFL.txt`（SIL OFL 1.1）。
3. **残留的 Google 字体地址**：`main.dart.js` 含 Flutter 引擎默认的回退字体基址 `https://fonts.gstatic.com/s/`，仅在文字用到子集字体和 Roboto 都没有的字符时才请求。常用字都在子集内，首屏不会触发；生僻字在大陆网络下仍可能显示方框，属已知边界，需要时再扩充子集。

## 包体增量
| 项 | 大小 |
|---|---|
| NotoSansSC-Regular 子集 | 2.35 MB |
| NotoSansSC-Bold 子集 | 2.35 MB |
| 字体合计增量（每个 App 构建） | 约 4.7 MB |
| hub 构建产物总计 | 69 MB（canvaskit 37 MB、assets 28 MB、main.dart.js 4.5 MB） |

说明：canvaskit 目录为 Flutter 自带的全部渲染器变体，浏览器只会按能力加载其中一套（约 7～9 MB）。后续可考虑删除未用变体或用压缩传输，不在本行范围。

## 未做
- 没有在真实浏览器里截图验证首页与五科直达页首屏，也没有做断开 gstatic 的网络实测。本环境没有浏览器，上述结论来自构建产物检查。该项交给审核泳道（S-43-71）或有浏览器的环境补测。
