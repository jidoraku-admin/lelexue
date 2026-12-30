#!/bin/bash
# 语文 26 课「学」页逐屏点「朗读」「听读音」并记录是否出声、404、横向出屏。
# 用法：bash scripts/recheck/run_chinese_learn_audio.sh <宽> <高> <标签前缀> "<单元中文数字> <起课-止课>" ...
# 例：  bash scripts/recheck/run_chinese_learn_audio.sh 1905 840 wide "一 1-3" "二 4-7" "三 8-10" "四 11-13" "五 14-15" "六 16-19" "七 20-22" "八 23-26"
#       bash scripts/recheck/run_chinese_learn_audio.sh 360 640 mob  "二 4-7"
# 环境变量：BASE_URL（默认 http://localhost:8099，hub 的 web 构建）、CANVASKIT_DIR（默认 apps/hub/build/web/canvaskit/）、RECHECK_OUT（默认 /tmp/recheck-out）
export LANG=C.UTF-8 LC_ALL=C.UTF-8 NODE_PATH=$(npm root -g 2>/dev/null):${NODE_PATH}
cd "$(dirname "$0")"
W=$1;H=$2;P=$3;shift 3
for s in "$@"; do u=${s%% *}; r=${s##* }; node chinese_learn_audio.js $W $H 第$u $r $P$u; done
