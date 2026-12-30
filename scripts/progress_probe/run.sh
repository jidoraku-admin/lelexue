#!/usr/bin/env bash
# 旧进度验证：用旧版代码跑出自造进度快照，再用旧、新两版代码各读一遍，逐项对比。
# 用法：scripts/progress_probe/run.sh <旧版 ref> <新版 ref> [工作目录，默认 /tmp/progress_probe]
# 需要 flutter 在 PATH。只用自造数据（用户 s-hub-play），不碰真实账号。
set -euo pipefail
OLD="${1:?旧版 ref}"; NEW="${2:?新版 ref}"; WORK="${3:-/tmp/progress_probe}"
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PROBE="$REPO/apps/hub/tool/progress_probe/read_probe_test.dart"
MAKE="$REPO/scripts/progress_probe/make_seed_test.py"
mkdir -p "$WORK"
wt() { # 名称 ref
  local d="$WORK/$1"
  [ -d "$d" ] || git -C "$REPO" worktree add -q --detach "$d" "$2"
  echo "$d"
}
OLD_DIR=$(wt old "$OLD"); NEW_DIR=$(wt new "$NEW")
FIX="$WORK/fixture.json"
# 种子默认取检入的基础快照（格式取自旧版各科序列化，不依赖旧版 UI 用例）；
# SEED_FROM_FLOW=1 时改为让旧版跑五科入口流程导出（依赖旧版 hub_entry_play_test 能跑通）。
if [ "${SEED_FROM_FLOW:-0}" = 1 ]; then
  echo "==> 旧版（$OLD）跑五科入口流程，导出进度快照"
  git -C "$OLD_DIR" show HEAD:apps/hub/test/hub_entry_play_test.dart > "$WORK/old_play.dart"
  python3 "$MAKE" "$WORK/old_play.dart" "$OLD_DIR/apps/hub/test/zz_probe_seed_test.dart"
  (cd "$OLD_DIR/apps/hub" && flutter pub get >/dev/null && PROBE_FIXTURE="$FIX" flutter test test/zz_probe_seed_test.dart 2>&1 | tail -3)
  rm -f "$OLD_DIR/apps/hub/test/zz_probe_seed_test.dart"
else
  cp "$REPO/scripts/progress_probe/base_fixture.json" "$FIX"
fi
python3 "$REPO/scripts/progress_probe/rich_overlay.py" "$FIX"
for which in old new; do
  d="$WORK/$which"
  mkdir -p "$d/apps/hub/tool/progress_probe"
  cp "$PROBE" "$d/apps/hub/tool/progress_probe/read_probe_test.dart"
  echo "==> $which 版读取快照"
  (cd "$d/apps/hub" && flutter pub get >/dev/null && PROBE_FIXTURE="$FIX" PROBE_OUT="$WORK/read_$which.json" flutter test tool/progress_probe/read_probe_test.dart 2>&1 | tail -3)
done
echo; echo "######## 正向：旧版写下的进度，旧版读 vs 新版读"
python3 "$REPO/scripts/progress_probe/compare.py" "$FIX" "$WORK/read_old.json" "$WORK/read_new.json" || RC=1
# 回滚检查：新版写下的进度，新版读 vs 退回旧版读
echo; echo "######## 回滚：新版（$NEW）写下的进度，新版读 vs 退回旧版读"
FIX2="$WORK/fixture_new.json"
if [ "${SEED_FROM_FLOW:-0}" = 1 ]; then
  git -C "$NEW_DIR" show HEAD:apps/hub/test/hub_entry_play_test.dart > "$WORK/new_play.dart"
  python3 "$MAKE" "$WORK/new_play.dart" "$NEW_DIR/apps/hub/test/zz_probe_seed_test.dart"
  (cd "$NEW_DIR/apps/hub" && PROBE_FIXTURE="$FIX2" flutter test test/zz_probe_seed_test.dart 2>&1 | tail -1)
  rm -f "$NEW_DIR/apps/hub/test/zz_probe_seed_test.dart"
else
  cp "$REPO/scripts/progress_probe/base_fixture.json" "$FIX2"
fi
python3 "$REPO/scripts/progress_probe/rich_overlay.py" "$FIX2"
for which in new old; do
  (cd "$WORK/$which/apps/hub" && PROBE_FIXTURE="$FIX2" PROBE_OUT="$WORK/rb_$which.json" flutter test tool/progress_probe/read_probe_test.dart 2>&1 | tail -1)
done
CATALOG_DIFF_OK=1 LBL_A=新版读 LBL_B=退回旧版读 python3 "$REPO/scripts/progress_probe/compare.py" "$FIX2" "$WORK/rb_new.json" "$WORK/rb_old.json" || RC=1
exit ${RC:-0}
