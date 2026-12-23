#!/usr/bin/env bash
# 一条命令拉起三服务（S-68-a）：sudo ./start.sh [--dry-run] [--no-systemd]
# 前提：/opt/lelexue/jdk（JDK 21）、/opt/lelexue/app/{identity,data-platform,ai-gateway}（构建产物，见 README）、
#       /opt/lelexue/app/DataPlatformServer.java、/etc/lelexue/lelexue.env（由 env.example 填写）。
# 本脚本不创建数据库、不改线上配置、不写密钥。--dry-run 只打印动作；--no-systemd 用于没有 systemd 的容器。
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
dry=0
nosd=0
for a in "$@"; do
  case "$a" in
    --dry-run) dry=1 ;;
    --no-systemd) nosd=1 ;;
    *) echo "未知参数 $a" >&2; exit 2 ;;
  esac
done
run() { if [ "$dry" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }

ENV_FILE=/etc/lelexue/lelexue.env
JAVA=/opt/lelexue/jdk/bin/java
APP=/opt/lelexue/app
LOG=/var/log/lelexue
# 前置检查：干跑时只警告并继续打印动作，正式运行时缺失即退出
fail() {
  if [ "$dry" = 1 ]; then echo "[dry-run] 警告：$1" >&2; else echo "$1" >&2; exit 1; fi
}
if [ -r "$ENV_FILE" ]; then
  set -a
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  set +a
else
  fail "缺 $ENV_FILE（复制 env.example 并填值）"
fi
if [ -x "$JAVA" ]; then
  JAVA_VER="$("$JAVA" -version 2>&1)"
  case "$JAVA_VER" in
    *'"21'*) ;;
    *) fail "JDK 版本不是 21" ;;
  esac
else
  fail "缺 /opt/lelexue/jdk（需 JDK 21）"
fi
IDENTITY_PORT="${IDENTITY_PORT-}"
IDENTITY_ALLOWED_CALLERS="${IDENTITY_ALLOWED_CALLERS-}"

id lelexue >/dev/null 2>&1 || run useradd --system --home-dir /opt/lelexue --shell /usr/sbin/nologin lelexue
run install -d -o lelexue -g lelexue -m 750 "$LOG"
run chown lelexue:lelexue "$ENV_FILE"
run chmod 600 "$ENV_FILE"

services=(identity data-platform)
[ "${ENABLE_AI_GATEWAY:-false}" = "true" ] && services+=(ai-gateway)

launch() { # 名称 命令行（无 systemd 时以 lelexue 用户后台启动，环境变量沿用本进程）
  local name="$1"
  shift
  run setsid nohup runuser -u lelexue -- "$@" >>"$LOG/$name.log" 2>&1 < /dev/null &
}

if [ "$nosd" = 0 ]; then
  for s in "${services[@]}"; do run install -m 644 "$here/systemd/lelexue-$s.service" /etc/systemd/system/; done
  run systemctl daemon-reload
  for s in "${services[@]}"; do run systemctl enable --now "lelexue-$s.service"; done
else
  launch identity "$JAVA" -Xmx512m -jar "$APP/identity/identity.jar" --server.address=127.0.0.1 \
    --server.port="$IDENTITY_PORT" --identity.allowed-callers="$IDENTITY_ALLOWED_CALLERS"
  launch data-platform "$JAVA" -Xmx384m -cp "$APP/data-platform/data-platform.jar:$APP/data-platform/lib/*" "$APP/DataPlatformServer.java"
  if [ "${ENABLE_AI_GATEWAY:-false}" = "true" ]; then
    launch ai-gateway "$JAVA" -Xmx256m -cp "$APP/ai-gateway/ai-gateway.jar:$APP/ai-gateway/lib/*" jidoraku.lelexue.aigateway.GatewayMain
  fi
fi

if [ "$dry" = 1 ]; then echo "[dry-run] 结束，未做任何改动"; exit 0; fi
echo "等待服务就绪（最长 120 秒）..."
for _ in $(seq 1 60); do
  if "$here/healthcheck.sh" "$ENV_FILE" >/dev/null 2>&1; then
    "$here/healthcheck.sh" "$ENV_FILE"
    echo "启动完成"
    exit 0
  fi
  sleep 2
done
"$here/healthcheck.sh" "$ENV_FILE" || true
echo "健康检查未全绿，日志见 $LOG/" >&2
exit 1
