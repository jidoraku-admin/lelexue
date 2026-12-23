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
- 已完成：脚本、演练测试、连接池上限配置；2026-12-23 由总监在云端容器实跑通过（见下）。
- 未覆盖：阿里云 RDS MySQL 的实例参数差异，上线日在真机随 S-68-g 一并核对。

## 演练结果（2026-12-23，云端容器，MySQL 8.0.46，服务端 utf8mb4 / utf8mb4_0900_ai_ci）
容器无 docker 守护进程，改用 apt 装的 MySQL 8.0.46，独立数据目录与端口 3399，建两个空库后以环境变量方式运行 `scripts/ops/migration_drill.sh`（脚本支持自备空库）：
- 身份服务：`MigrationDrillTest` 通过，`DRILL migrationsExecuted=9 target=9`；库字符集 utf8mb4，9 张表全部 utf8mb4。
- 数据平台：`MysqlMasteryServiceTest` 9 项通过；flyway 历史 6 条成功（V1–V6），9 张表全部 utf8mb4，库字符集 utf8mb4。
- 脚本整体退出码 0，输出「迁移演练完成」。
