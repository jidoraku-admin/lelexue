#!/usr/bin/env bash
# 前端发布到阿里云 OSS（S-68-c）。默认干跑；带 --upload 才真传。
# 密钥只走环境变量 OSS_ACCESS_KEY_ID、OSS_ACCESS_KEY_SECRET、OSS_BUCKET、OSS_ENDPOINT。
# 详见 scripts/web/publish_oss.py 头部说明。先用 scripts/web/build_web.sh 构建到 dist/web。
set -euo pipefail
exec python3 "$(dirname "${BASH_SOURCE[0]}")/publish_oss.py" "$@"
