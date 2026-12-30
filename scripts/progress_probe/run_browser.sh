#!/usr/bin/env bash
# 浏览器实构建版旧进度验证：旧、新两版 hub 各构建一份 web（profile + 开发用户 s-hub-play），
# 注入同一份自造进度快照（run.sh 生成的 fixture.json），读各科入口页语义文字并逐项比对。
# 用法：scripts/progress_probe/run_browser.sh <工作目录（run.sh 用过的）> ；需要 flutter、node+playwright。
# 注：英语入口在 hub 里需要登录，浏览器版看不到入口内容，英语由 run.sh 的 VM 层覆盖。
set -euo pipefail
WORK="${1:?工作目录}"; REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
for w in old new; do
  (cd "$WORK/$w/apps/hub" && flutter build web --profile --no-web-resources-cdn --dart-define=HUB_DEV_USER_ID=s-hub-play >"$WORK/build_$w.log" 2>&1) &
done
wait
export NODE_PATH="${NODE_PATH:-$(npm root -g)}"
for w in old new; do
  node "$REPO/scripts/progress_probe/browser_probe.js" "$WORK/$w/apps/hub/build/web" "$WORK/fixture.json" "$WORK/browser_$w.json"
done
python3 "$REPO/scripts/progress_probe/browser_compare.py" "$WORK/browser_old.json" "$WORK/browser_new.json"
