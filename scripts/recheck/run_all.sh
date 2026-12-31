#!/usr/bin/env bash
# 最后一轮复查：两个视口 × （五科 + 首页其余）并行扫描，合并报告。
# 用法：scripts/recheck/run_all.sh <hub release web 构建目录> <输出目录> [并发数，默认 3] [每块页面预算，默认 60]
set -uo pipefail
BUILD="${1:?hub web 构建目录}"; OUT="${2:?输出目录}"; JOBS="${3:-3}"; BUDGET="${4:-60}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export NODE_PATH="${NODE_PATH:-$(npm root -g)}"
mkdir -p "$OUT"
jobs_list=()
for vp in 1905x840 360x640; do for part in 英语 数学 语文 物理 化学 home; do jobs_list+=("$vp $part"); done; done
printf '%s\n' "${jobs_list[@]}" | xargs -P "$JOBS" -I{} bash -c 'set -- {}; vp=$1; part=$2; node "'"$HERE"'/sweep.js" "'"$BUILD"'" "'"$OUT"'/${vp}_${part}" --viewport $vp --only $part --budget '"$BUDGET"' > "'"$OUT"'/${vp}_${part}.log" 2>&1; echo "完成 $vp $part: $(tail -n 1 "'"$OUT"'/${vp}_${part}.log")"'
python3 "$HERE/merge_reports.py" "$OUT"
