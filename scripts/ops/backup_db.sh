#!/usr/bin/env bash
# S-68-e：mysqldump 备份到 OSS 私有桶（保留 30 天）与恢复。默认干跑，只打印计划，不连库、不联网。
#
# 用法：
#   scripts/ops/backup_db.sh backup  [--run] [--no-upload] [--set-lifecycle]
#   scripts/ops/backup_db.sh restore [--run] (--from-file 文件.sql.gz | --from-oss 键) [--target-db 库名]
#
# 环境变量（密钥一律不进仓库、不进命令行、不进日志）：
#   MYSQL_HOST(127.0.0.1) MYSQL_PORT(3306) MYSQL_USER(root)  MYSQL_PWD（mysql 客户端自读，不出现在参数里）
#   BACKUP_DBS        要备份的库，逗号分隔，如 identity,data_platform（必填；restore 只写一个）
#   BACKUP_DIR        本地暂存目录，默认 ./backups
#   BACKUP_PREFIX     OSS 键前缀，默认 db-backup/
#   BACKUP_KEEP_DAYS  保留天数，默认 30（由 OSS 生命周期规则执行，--set-lifecycle 时写入桶）
#   OSS_ACCESS_KEY_ID OSS_ACCESS_KEY_SECRET OSS_BUCKET OSS_ENDPOINT   私有桶凭据（上传/下载时必填）
#   BACKUP_ENC_PASSPHRASE  备份文件加密口令（AES-256，openssl，只经环境变量传入）；backup --run 必填，
#                          除非显式加 --no-encrypt（仅限本地演练，同时强制不上传）。restore 遇 .enc 文件用同口令解密。
# 备份桶必须是私有桶，与公开媒体桶分开；桶的服务端加密在控制台开启。
# restore 只允许恢复到空库，避免覆盖线上数据。
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="${1:-}"
[ $# -gt 0 ] && shift
RUN=0; ENCRYPT=1; UPLOAD=1; LIFECYCLE=0; FROM_FILE=""; FROM_OSS=""; TARGET_DB=""
while [ $# -gt 0 ]; do
  case "$1" in
    --run) RUN=1 ;;
    --no-upload) UPLOAD=0 ;;
    --no-encrypt) ENCRYPT=0; UPLOAD=0 ;;
    --set-lifecycle) LIFECYCLE=1 ;;
    --from-file) FROM_FILE="${2:?}"; shift ;;
    --from-oss) FROM_OSS="${2:?}"; shift ;;
    --target-db) TARGET_DB="${2:?}"; shift ;;
    *) echo "未知参数 $1" >&2; exit 2 ;;
  esac
  shift
done
case "$MODE" in backup|restore) ;; *) sed -n '2,6p' "$0"; exit 2 ;; esac

HOST="${MYSQL_HOST:-127.0.0.1}"; PORT="${MYSQL_PORT:-3306}"; DBUSER="${MYSQL_USER:-root}"
DIR="${BACKUP_DIR:-./backups}"; PREFIX="${BACKUP_PREFIX:-db-backup/}"; DAYS="${BACKUP_KEEP_DAYS:-30}"
: "${BACKUP_DBS:?需要 BACKUP_DBS（逗号分隔的库名）}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
IFS=',' read -r -a DBS <<< "$BACKUP_DBS"
CONN=(-h "$HOST" -P "$PORT" -u "$DBUSER")
MODE_TXT="干跑"; [ "$RUN" = 1 ] && MODE_TXT="真跑"

if [ "$MODE" = backup ]; then
  echo "== 备份计划（$MODE_TXT）=="
  for db in "${DBS[@]}"; do
    f="$DIR/${db}-${STAMP}.sql.gz"; [ "$ENCRYPT" = 1 ] && f="$f.enc"
    line="  mysqldump $db -> $f"
    [ "$UPLOAD" = 1 ] && line="$line -> oss://\${OSS_BUCKET}/${PREFIX}$(basename "$f")"
    echo "$line"
  done
  echo "  保留 ${DAYS} 天（OSS 生命周期规则，前缀 ${PREFIX}）"
  if [ "$RUN" = 0 ]; then
    [ "$LIFECYCLE" = 1 ] && python3 "$HERE/backup_oss.py" lifecycle-xml "$PREFIX" "$DAYS"
    echo "干跑结束，未连库、未联网；带 --run 才执行。"
    exit 0
  fi
  if [ "$ENCRYPT" = 1 ]; then
    : "${BACKUP_ENC_PASSPHRASE:?需要 BACKUP_ENC_PASSPHRASE（备份文件加密口令）；仅本地演练可加 --no-encrypt}"
  else
    echo "警告：--no-encrypt，备份未加密，已强制不上传" >&2
  fi
  mkdir -p "$DIR"
  for db in "${DBS[@]}"; do
    f="$DIR/${db}-${STAMP}.sql.gz"
    if [ "$ENCRYPT" = 1 ]; then
      f="$f.enc"
      mysqldump "${CONN[@]}" --single-transaction --routines --triggers --default-character-set=utf8mb4 "$db" | gzip -9 \
        | openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -salt -pass env:BACKUP_ENC_PASSPHRASE > "$f"
    else
      mysqldump "${CONN[@]}" --single-transaction --routines --triggers --default-character-set=utf8mb4 "$db" | gzip -9 > "$f"
    fi
    [ -s "$f" ] || { echo "备份文件为空：$f" >&2; exit 1; }
    echo "已导出 $f（$(wc -c < "$f") 字节）"
    if [ "$UPLOAD" = 1 ]; then python3 "$HERE/backup_oss.py" put "$f" "${PREFIX}$(basename "$f")"; fi
  done
  if [ "$LIFECYCLE" = 1 ]; then python3 "$HERE/backup_oss.py" put-lifecycle "$PREFIX" "$DAYS"; fi
  exit 0
fi

# restore
[ -n "$FROM_FILE$FROM_OSS" ] || { echo "restore 需要 --from-file 或 --from-oss" >&2; exit 2; }
[ ${#DBS[@]} -eq 1 ] || { echo "restore 一次只恢复一个库：BACKUP_DBS 只写一个" >&2; exit 2; }
DB="${TARGET_DB:-${DBS[0]}}"
SRC="${FROM_FILE:-oss://\${OSS_BUCKET}/$FROM_OSS}"
echo "== 恢复计划（$MODE_TXT）：$SRC -> 库 $DB（须为空库）=="
[ "$RUN" = 1 ] || { echo "干跑结束；带 --run 才执行。"; exit 0; }
if [ -n "$FROM_OSS" ]; then
  mkdir -p "$DIR"; FROM_FILE="$DIR/restore-$(basename "$FROM_OSS")"
  python3 "$HERE/backup_oss.py" get "$FROM_OSS" "$FROM_FILE"
fi
n="$(mysql "${CONN[@]}" -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$DB'")"
[ "$n" = 0 ] || { echo "目标库 $DB 非空（$n 张表），拒绝恢复" >&2; exit 1; }
if [[ "$FROM_FILE" == *.enc ]]; then
  : "${BACKUP_ENC_PASSPHRASE:?恢复 .enc 文件需要 BACKUP_ENC_PASSPHRASE}"
  openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -pass env:BACKUP_ENC_PASSPHRASE -in "$FROM_FILE" | gzip -dc | mysql "${CONN[@]}" --default-character-set=utf8mb4 "$DB"
else
  gzip -dc "$FROM_FILE" | mysql "${CONN[@]}" --default-character-set=utf8mb4 "$DB"
fi
echo "已恢复到 $DB"
