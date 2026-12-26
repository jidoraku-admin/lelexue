# 口令存放、库与备份加密、日志核对记录（S-74-f，2026-12-25）

依据：儿童规定第 13 条；`docs/school-trial/account-data-lifecycle-rows.md` 行 F。本文不是法律意见。核实方法：读代码与配置，没有登录线上服务器。

| 项 | 结论 | 证据 |
| --- | --- | --- |
| 口令哈希加盐 | **通过**。PBKDF2-HMAC-SHA256，600000 次迭代，每次 16 字节随机盐，格式 `pbkdf2_sha256$迭代$盐$摘要`；比较用常数时间；格式不符一律拒绝 | `PasswordHasher.java`；`PasswordHasherTest`（同口令两次哈希不同、错口令拒绝） |
| 库里是否存明文口令 | 通过。口令列只有 `password_hash`，无明文列 | `V2__parent_credentials.sql` |
| 会话令牌 | 通过。库里只存 `token_hash`（64 位十六进制），不存令牌原文 | `V5__session.sql` |
| 日志不含口令 | **通过并加了防回归**。主代码仅两处日志：`ServiceKeyFilter`（只记拒绝次数）、`LocalLogSmsSender`（手机号只留后四位，写验证码，仅本地与内部预览）。新增测试扫描所有日志与标准输出语句，出现口令、哈希、令牌字样即失败 | `NoSecretsInLogsTest` |
| 数据库连接加密（传输） | **已补部署示例**。`deploy/aliyun/env.example` 三个连接串加 `sslMode=REQUIRED`（不启 TLS 则连接失败）；RDS 端是否已开 SSL 仍须真机核 | `deploy/aliyun/env.example`；`application.yml` |
| 数据库静态加密 | **无法从仓库核实**。是 RDS 控制台设置（磁盘加密、TDE），须真人在控制台确认并截图留档 | `docs/architecture/production-aliyun-mainland.md` 未写明 |
| 备份加密 | **已补文件级加密**。`backup_db.sh` 真跑默认用 openssl AES-256-CBC+PBKDF2 加密（口令走环境变量，未设则报错），再上传；桶服务端加密是否开启仍须真人确认 | `scripts/ops/backup_db.sh`；`db-backup-restore.md` |
| 库里只有清单第 1 节的数据 | **代码侧通过并加了防回归**。迁移里没有真实姓名、证件、手机号、地址、学校、人脸、位置、明文口令或明文令牌列；线上库实际列仍须真人抽查 | `NoSensitiveColumnsTest` |
| 第三方统计依赖 | **代码侧通过并加了防回归**。6 个应用与 packages/shared 的 pubspec.lock（含传递依赖）里没有统计、广告、崩溃上报、归因、定位、支付类包；新增须先过法务复核 | `packages/shared/test/no_tracking_deps_test.dart`（2026-12-26 核） |

## 待真人在阿里云控制台核实（不属代码，不进上线开关）

1. RDS 是否开启 SSL 与磁盘加密；2. 备份桶是否开启服务端加密，并在服务器设 `BACKUP_ENC_PASSPHRASE`；3. 做一次备份恢复演练并记录（`legal-review-checklist.md` 第 5 节第四条）。

核实后在本文补日期与截图位置。
