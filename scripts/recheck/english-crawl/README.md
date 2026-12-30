# 英语逐页爬点脚本（点遍页面上所有可点元素，记录发音按钮的音频请求）

- lib.js：起 Chromium（playwright）、把 canvaskit 指到本地构建、开语义树、`nodes(page)` 读出可点节点、`log.audio` 记录 assets/audio 请求、`log.bad` 记录 404/失败。
- crawl.js：从首页广度优先点击（按路径回放），每页记录标签、是否有声音按钮（匹配 听/读/发音/播放/喇叭/慢…）、点后是否有音频请求。
- ext.js：小工具。

用法：
1. 先构建 hub：`cd apps/hub && flutter build web --profile --dart-define=HUB_DEV_USER_ID=test-u1 --dart-define=LELEXUE_UNLOCK_ALL=true`，把 build/web 放到 lib.js 里 WEB 指的目录（默认 /tmp/hub_build2），`python3 -m http.server 8099` 起在该目录。
2. `node crawl.js <视口宽> <视口高> <标签> [最多页数=120] [并发=3]`，例：`node crawl.js 1280 800 w4 150 3`（宽屏）、`node crawl.js 360 640 m 120 3`（手机窄屏）。
3. 结果在 /tmp/crawl/out_<标签>/report.json（页面清单、发现的问题、发音按钮无音频的位置）。

注意：进课内学页的步骤（课程列表 → 某课 → 学）靠按钮文字匹配，若要覆盖「课内学页」，需在 crawl.js 的队列里加入对应点击路径（step 为 {label, nth}）。
