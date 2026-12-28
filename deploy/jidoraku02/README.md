# 测试环境部署（jidoraku02，S-45-z 真人测试）

依据：0076（AI 网关用 Cloudflare Workers AI，只处理合成数据）、0077（开发与实测用自有部署机 + Cloudflare Tunnel；地址、连接、密钥走配置；匿名编号账号）、0078（首期只做内部测试）。

## 结构

```
浏览器 ──https──> <前端域名>（Cloudflare Pages，scripts/web/build_web.sh 产物）
   │
   └──https──> <API 域名>（Cloudflare Tunnel；用一级子域名如 lelexue-api.<主域名>，免费证书不覆盖两级子域名）──> 127.0.0.1:PROXY_PORT（Caddy，白名单 + CORS + 注入服务密钥）
                                                        ├─ /api/identity/...      → identity（Spring Boot）
                                                        └─ /api/data-platform/... → data-platform（DataPlatformServer.java）
ai-gateway 只监听 127.0.0.1，不对外（ai-gateway.md 第 9 节）。
```

- 对外只放行浏览器需要的接口：登录、会话刷新与登出、`accounts/{id}/` 下的 minor-state、playtime-config、entitlement、password，以及埋点、推荐奖励、掌握事件与进度同步接收。建账号、管理类接口不对外，由本机 `seed-test-accounts.ps1` 调用。
- 身份服务的服务密钥由代理以调用方 `web-gateway` 注入，不进前端。
- 所有值都在 `<Runtime>\lelexue.env`（模板 `env.example`），代码与脚本里不写地址和密钥。迁移时换配置重新部署即可（0077 第 4 条）。

## 目录约定

- `<Tools>`：`jdk-21*`、`caddy\caddy.exe`、`cloudflared.exe`、`flutter`、Node（wrangler）。
- `<Runtime>`：`lelexue.env`、`mysql-data\`（独立 MySQL 数据目录与 my.ini）、`app\`（服务 jar 与依赖）、`logs\`、`web\`（前端构建产物）、`test-accounts.txt`。

## 步骤

1. 构建后端：各服务 `mvn -DskipTests package`；data-platform 与 ai-gateway 再 `mvn dependency:copy-dependencies -DincludeScope=runtime` 到 `<Runtime>\app\<服务>\lib`。
2. 独立 MySQL：`mysqld --initialize-insecure --datadir=<Runtime>\mysql-data\data`，写 my.ini（端口 MYSQL_PORT、bind 127.0.0.1），建库 identity、data_platform 与同名用户。身份库迁移完成后（第 3 步首次启动之后），给 data_platform 会话表的只读权限，供核对会话令牌：`GRANT SELECT (user_id, token_hash, expires_at, revoked_at) ON identity.identity_session TO 'data_platform'@'<主机>';`。
3. 启动：`powershell -ExecutionPolicy Bypass -File start-services.ps1 -Runtime <Runtime> -Tools <Tools>`。
4. 测试账号：`seed-test-accounts.ps1 -Runtime <Runtime> [-Org org01] [-Count 3]`，结果在 `<Runtime>\test-accounts.txt`。
5. 前端：`build-web.ps1 -Out <Runtime>\web -ApiOrigin https://<API 域名> -Flutter <Tools>\flutter\bin\flutter.bat`（与 scripts/web/build_web.sh 同一契约；Windows 的 Git Bash 下跑 build_web.sh 会让 dart2js 崩溃），再 `wrangler pages deploy <Runtime>\web --project-name <Pages 项目> --branch main`。Pages 项目须是直接上传型（已有的 Git 自动构建项目不能直传）。
6. Tunnel：`cloudflared tunnel create` 后 `tunnel route dns <隧道> <API 域名>`，config.yml 的 ingress 指向 `http://127.0.0.1:<PROXY_PORT>`，路径填 `TUNNEL_CONFIG`（或远程管理隧道的令牌填 `TUNNEL_TOKEN`），重跑第 3 步。

## 已知缺口（交各泳道）

- data-platform 没有自带启动入口，这里的 `DataPlatformServer.java` 只做装配。

## 进度取回（D-29）实测

- `GET /api/data-platform/progress/snapshots`（Authorization: Bearer）已在 DataPlatformServer 注册，Caddyfile 白名单只加这一条具体路径。
- 实测结果（services/data-platform 全量 `mvn test`，真实 MySQL 8，182 项通过）：本人取回、无令牌/失效令牌 401、只返回本人、空结果 `[]`、会话库故障 503。
- jidoraku02 实机重启后的联调结果由部署处理后补记。

## 掌握度汇总（D-30）实测

- `GET /api/data-platform/mastery/summary?userId=`（Authorization: Bearer）已在 DataPlatformServer 注册（家长关联读 identity_account，与会话核对同库），Caddyfile 白名单只加这一条具体路径。
- 实测结果（services/data-platform 全量 `mvn test`，真实 MySQL 8）：本人可读、家长读名下学生、家长或他生读非名下 403、无令牌/失效令牌 401、空结果 `{"subjects":{}}`、库故障 503。

## 发版步骤（先比对后端，再发前端）

每次发布测试站前按顺序做，任何一步不过就不发：

1. **先比对线上后端**：运行 `powershell -ExecutionPolicy Bypass -File release-check.ps1 -Runtime <Runtime>`（只读，不读口令文件、不重建、不重启）。它把 `<Runtime>\app\<服务>\` 里 jar 的时间与 origin/main 上 `services/<服务>` 的最新提交比较，并不带令牌抽查数据平台路由（应为 401/405，404 即异常）。`services/` 有变动（提示「需要重建」）就连同前端一起重建并重启；data-platform 由运行目录里 pin 住的 `DataPlatformServer.java` 启动，若新提交只在入口没用到的类里，重建对线上没有效果，看提交内容再定。
2. **重建后端前先备份数据库**：用 mysqldump 导出 identity、data_platform 两个库到 `<Runtime>\db-backup\<yyyyMMdd-HHmm>\`（只放本机，不进仓库）。口令只走环境变量：在当前 PowerShell 会话里从 `lelexue.env` 取值赋给 `MYSQL_PWD`，不回显、不写命令行参数、不写日志；备份完清掉该变量。示例（`$bin` 为 MySQL 的 bin 目录，`$port` 为 `MYSQL_PORT`，`$u` 为库用户名）：`& "$bin\mysqldump.exe" -h 127.0.0.1 -P $port -u $u --single-transaction --databases identity data_platform --result-file "<目录>\dump.sql"`。
3. **重建并重启**：按上文第 1 步构建后端，换包（运行中的 jar 被锁，见换包经验），用计划任务 `lelexue-restart-backend` 重启，再确认 Flyway 迁移跑完（`logs\data-platform.err.log`）。
4. **前端**：基于最新 origin/main 用 `build-web.ps1` 构建（该脚本同时给 hub 传 `DATA_PLATFORM_BASE_URL=<API 域名>/api/data-platform`，否则「我的成长」会请求前端域名而 404），再 `wrangler pages deploy`，保留上一版目录以便回滚。
5. **发布后抽查**：用测试账号登录取得令牌（令牌不打印、不入日志），对 `/api/data-platform/mastery/summary?userId=<测试账号 userId>`、`/api/data-platform/progress/snapshots` 发请求，应返回 200；再打开「我的成长」页确认正常。
6. **走查标准**：控制台与网络里出现任何 `fonts.gstatic.com` 或 `fonts.googleapis.com` 请求都算不合格（字体应随包内置，缺字交给对应学科补字符集）；同时不应有 4xx/5xx。
