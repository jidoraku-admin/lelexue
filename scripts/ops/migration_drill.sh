#!/usr/bin/env bash
# S-68-d：空 MySQL 8 从零迁移演练（身份服务 + 数据平台）。
# 需要 docker；或自备两个空库并设置 IDENTITY_DRILL_URL/USER/PASSWORD 与 DP_TEST_MYSQL_URL/USER/PASSWORD。
# DRILL_MYSQL_PORT 默认 3399。
set -euo pipefail
cd "$(dirname "$0")/../.."
PORT="${DRILL_MYSQL_PORT:-3399}"
NAME=lelexue-drill-mysql
if [ -z "${IDENTITY_DRILL_URL:-}" ]; then
  docker rm -f "$NAME" >/dev/null 2>&1 || true
  docker run -d --name "$NAME" -p "$PORT:3306" -e MYSQL_ROOT_PASSWORD=root \
    mysql:8.0 --character-set-server=utf8mb4 --collation-server=utf8mb4_0900_ai_ci >/dev/null
  trap 'docker rm -f "$NAME" >/dev/null 2>&1 || true' EXIT
  for _ in $(seq 1 60); do
    docker exec "$NAME" mysqladmin ping -h127.0.0.1 -uroot -proot --silent && break
    sleep 2
  done
  docker exec "$NAME" mysql -uroot -proot -e "CREATE DATABASE identity_drill; CREATE DATABASE dp_drill;"
  OPTS="useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC"
  export IDENTITY_DRILL_URL="jdbc:mysql://127.0.0.1:${PORT}/identity_drill?${OPTS}"
  export IDENTITY_DRILL_USER=root IDENTITY_DRILL_PASSWORD=root
  export DP_TEST_MYSQL_URL="jdbc:mysql://127.0.0.1:${PORT}/dp_drill?${OPTS}"
  export DP_TEST_MYSQL_USER=root DP_TEST_MYSQL_PASSWORD=root
fi
mvn -B -f services/identity/pom.xml test -Dtest=MigrationDrillTest
mvn -B -f services/data-platform/pom.xml test -Dtest=MysqlMasteryServiceTest
echo "迁移演练完成"
