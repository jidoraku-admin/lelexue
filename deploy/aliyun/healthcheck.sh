#!/usr/bin/env bash
# 健康检查（S-68-a）：服务无专门 /health，对本机端口发 HTTP 请求，任意状态码即视为进程在服务。
# 用法：healthcheck.sh [env 文件，默认 /etc/lelexue/lelexue.env]；全绿退出 0，否则 1。
set -u
ENV_FILE="${1:-/etc/lelexue/lelexue.env}"
[ -r "$ENV_FILE" ] || { echo "读不到 $ENV_FILE" >&2; exit 1; }
set -a
# shellcheck disable=SC1090
. "$ENV_FILE"
set +a

fail=0
check() { # 名称 端口
  local code
  code=$(curl -s -o /dev/null -m 5 -w '%{http_code}' "http://127.0.0.1:$2/" 2>/dev/null || true)
  if [ -n "$code" ] && [ "$code" != "000" ]; then
    echo "OK   $1 (端口 $2, HTTP $code)"
  else
    echo "FAIL $1 (端口 $2 无响应)"
    fail=1
  fi
}
check identity "${IDENTITY_PORT:-8081}"
check data-platform "${DATA_PLATFORM_PORT:-8082}"
if [ "${ENABLE_AI_GATEWAY:-false}" = "true" ]; then
  check ai-gateway "${AI_GATEWAY_PORT:-8083}"
else
  echo "SKIP ai-gateway（ENABLE_AI_GATEWAY 未开）"
fi
exit "$fail"
