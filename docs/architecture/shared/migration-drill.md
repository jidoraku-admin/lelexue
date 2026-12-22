# 空 MySQL 8 迁移演练（S-68-d）

## 做法
`scripts/ops/migration_drill.sh`：起全新 mysql:8.0（服务端 utf8mb4），建空库，
- 身份服务：`MigrationDrillTest` 从零跑 V1–V9，核对库字符集与所有表为 utf8mb4；
- 数据平台：复用 `MysqlMasteryServiceTest`（先 clean 再 migrate 全部 V1–V6）。
也可自备空库，设置 `IDENTITY_DRILL_*`、`DP_TEST_MYSQL_*` 后运行。

## 连接池
身份服务 `spring.datasource.hikari.maximum-pool-size` 默认 10，环境变量 `IDENTITY_DB_POOL_MAX` 可调（上线不得超过 10）。
数据平台为库，不自建连接池，由宿主服务按同一上限配置；ai-gateway 无数据库。

## 状态
- 已完成：脚本、演练测试、连接池上限配置，身份服务 test-compile 通过。
- **未完成：实际演练结果。** 编写本变更的云端槽没有 docker 与 mysqld 权限，未能从空库实跑。
  在有 docker 的机器上运行脚本，把结果（迁移条数、字符集）补记到本节后，S-68-d 才算完成。

## 演练结果
待补。
