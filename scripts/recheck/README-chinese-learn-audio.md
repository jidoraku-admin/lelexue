# 语文「学」页逐屏朗读、听读音检查（26 课）

作用：进语文某课的「学」，一屏屏往下走，每屏点一次「朗读」和一次「听读音」，记录：点到了没有、播了几次、几次真的出声、有没有资源 404、有没有按钮横向出屏。输出 `RECHECK_OUT/<标签>_flow.json`（每课一条：screens、sound[]、bad[]、note[]）和每课最后一屏截图。

## 前提
- 用 `apps/hub` 的 web 构建（带测试登录与解锁）：`flutter build web --profile --dart-define=HUB_DEV_USER_ID=test-u1 --dart-define=LELEXUE_UNLOCK_ALL=true`，再 `python3 -m http.server 8099`（在 `apps/hub/build/web`；缺失资源要回 404）。
- 容器里 Playwright 已装（`require('playwright')`）；canvaskit 用本地 `apps/hub/build/web/canvaskit/`（容器连不上 gstatic）。

## 用法
```
export RECHECK_OUT=/tmp/recheck-out BASE_URL=http://localhost:8099 CANVASKIT_DIR=$PWD/apps/hub/build/web/canvaskit/
# 宽屏（1905×840）八个单元；课号范围：一 1-3、二 4-7、三 8-10、四 11-13、五 14-15、六 16-19、七 20-22、八 23-26
bash scripts/recheck/run_chinese_learn_audio.sh 1905 840 wide "一 1-3" "二 4-7" "三 8-10" "四 11-13" "五 14-15" "六 16-19" "七 20-22" "八 23-26"
# 手机（360×640），同样的参数；一次最多并行 2 组，8 组同时跑会崩
bash scripts/recheck/run_chinese_learn_audio.sh 360 640 mob "二 4-7"
```
单元名用中文数字（脚本会拼成「第二单元」）。

## 进课内学页的关键步骤（其他册要用时照着做）
1. 点学科入口「语文」→ 点「知道了」（未成年人提示）→ 点单元 chip「第N单元」→ 点课行「第 N 课」。
2. 课页里「第一步 学：先看一看这课」与下面的「知识卡册」在手机宽度是**一个合并语义节点**，点它的中心会点到知识卡册。要点**文字精确等于「第一步 学…」且不含换行**的那个节点（脚本的 `exact()`），先滚到课页顶再下滚 600px 保证它在屏内。
3. 学页每屏底栏（上一屏／跳到要点／下一屏）在手机上 y≈568–588（视口 640），`chinese_lib.js` 的 `click()` 只点 y∈(110, H−50) 的节点，会拒绝底栏；脚本改为直接取「下一屏」节点的包围盒中心点击。最后一屏按钮文字是「完成」，找不到「下一屏」即结束。
4. 屏内「朗读」「听读音」：读语义树里以这两个字开头且可点的节点；点完等 500ms，读 `window.__media`（初始化脚本包了 `HTMLMediaElement.play`，记录 src、是否 playing、是否 error/reject）。

## 已知限制
- 只点每屏第一个「朗读」和第一个「听读音」，不是每张字卡。
- 「出声」＝浏览器 play 成功并进入 playing，不代表声音内容对；内容靠另外的识别核对。
- 学页里视频提示「片子暂时打不开」是本地环境连不上影片站，不算问题。
