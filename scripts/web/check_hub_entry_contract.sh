#!/usr/bin/env bash
# 检查五科 buildSubjectEntry 是否声明 sessionToken 参数（hub-contract.md 第 9 节）。
# 默认只提示；STRICT=1 时缺失即失败。
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fail=0
for s in english math chinese physics chemistry; do
  f="$ROOT/apps/$s/lib/entry.dart"
  if [ ! -f "$f" ]; then echo "跳过 $s：没有 lib/entry.dart"; continue; fi
  body="$(awk '/Widget buildSubjectEntry\(/{p=1} p{print} p&&/\}\)/{exit}' "$f")"
  if printf '%s' "$body" | grep -q 'sessionToken'; then
    echo "通过 $s：buildSubjectEntry 有 sessionToken"
  elif [ "${STRICT:-0}" = "1" ]; then
    echo "失败 $s：buildSubjectEntry 缺少 sessionToken"; fail=1
  else
    echo "提示 $s：buildSubjectEntry 尚无 sessionToken（五科令牌行合并前不算失败）"
  fi
done
exit $fail
