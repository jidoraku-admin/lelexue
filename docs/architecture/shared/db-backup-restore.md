# 数据库备份与恢复（S-68-e）

依据：`docs/architecture/production-aliyun-mainland.md` 2.1.1（RDS 基础系列是单节点，自动备份之外再补一份 mysqldump 到 OSS 私有桶，保留 30 天）。

## 脚本
- `scripts/ops/backup_db.sh`：`backup` / `restore`，默认干跑（不连库、不联网），带 `--run` 才执行。
- `scripts/ops/backup_oss.py`：OSS 上传、下载、生命周期规则（只用标准库）。
- 测试：`python3 -I -m unittest discover -s scripts/ops -p test_backup_oss.py`

## 凭据
只走环境变量，不进仓库、命令行与日志：`MYSQL_PWD`、`OSS_ACCESS_KEY_ID`、`OSS_ACCESS_KEY_SECRET`、`OSS_BUCKET`、`OSS_ENDPOINT`。备份桶必须是**私有桶**（与公开媒体桶分开），桶的服务端加密在控制台开启；建议用只有该桶读写权限的 RAM 子账号。

## 每日备份（ECS 上 cron，由上线日人工配置）
```
BACKUP_ENC_PASSPHRASE=<口令，只放服务器环境变量> BACKUP_DBS=identity,data_platform scripts/ops/backup_db.sh backup --run
```
备份文件上传前用 openssl AES-256（PBKDF2）加密，文件名以 `.sql.gz.enc` 结尾；未设 `BACKUP_ENC_PASSPHRASE` 时真跑直接报错。`--no-encrypt` 仅供本地演练，同时强制不上传。加密口令与备份分开保管，丢失则备份无法恢复。
首次加 `--set-lifecycle`，写入「前缀 `db-backup/` 下 30 天过期」规则；保留期由 OSS 执行，脚本不删对象。

## 恢复步骤
1. 在 RDS 新建空库（utf8mb4）。
2. `BACKUP_DBS=identity scripts/ops/backup_db.sh restore --from-oss db-backup/identity-<时间>.sql.gz`（先看干跑输出），确认后加 `--run`。`.enc` 文件需同一 `BACKUP_ENC_PASSPHRASE`，脚本自动解密。
3. 目标库非空时脚本拒绝恢复，避免覆盖线上数据。
4. 恢复后核对各表行数（`SELECT COUNT(*)`）与服务健康检查。

## 验证状态
- 已验：干跑、OSS 签名与失败路径不泄密（模拟测试）。
- 待上线日实机：本地或 RDS 上完整备份并恢复到空库、行数一致（云端槽无权限启动 MySQL）。
