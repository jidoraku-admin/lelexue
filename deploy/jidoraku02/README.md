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

- 对外只放行浏览器需要的接口：登录、会话刷新与登出、`accounts/{id}/` 下的 minor-state、playtime-config、entitlement、password，以及埋点与推荐奖励接收。建账号、管理类接口不对外，由本机 `seed-test-accounts.ps1` 调用。
- 身份服务的服务密钥由代理以调用方 `web-gateway` 注入，不进前端。
- 所有值都在 `<Runtime>\lelexue.env`（模板 `env.example`），代码与脚本里不写地址和密钥。迁移时换配置重新部署即可（0077 第 4 条）。

## 目录约定

- `<Tools>`：`jdk-21*`、`caddy\caddy.exe`、`cloudflared.exe`、`flutter`、Node（wrangler）。
- `<Runtime>`：`lelexue.env`、`mysql-data\`（独立 MySQL 数据目录与 my.ini）、`app\`（服务 jar 与依赖）、`logs\`、`web\`（前端构建产物）、`test-accounts.txt`。

## 步骤

1. 构建后端：各服务 `mvn -DskipTests package`；data-platform 与 ai-gateway 再 `mvn dependency:copy-dependencies -DincludeScope=runtime` 到 `<Runtime>\app\<服务>\lib`。
2. 独立 MySQL：`mysqld --initialize-insecure --datadir=<Runtime>\mysql-data\data`，写 my.ini（端口 MYSQL_PORT、bind 127.0.0.1），建库 identity、data_platform 与同名用户。
3. 启动：`powershell -ExecutionPolicy Bypass -File start-services.ps1 -Runtime <Runtime> -Tools <Tools>`。
4. 测试账号：`seed-test-accounts.ps1 -Runtime <Runtime> [-Org org01] [-Count 3]`，结果在 `<Runtime>\test-accounts.txt`。
5. 前端：
   ```bash
   WEB_DART_DEFINES="IDENTITY_BASE_URL=https://<API 域名>/api/identity LELEXUE_IDENTITY_BASE_URL=https://<API 域名> LELEXUE_DATA_PLATFORM_BASE_URL=https://<API 域名>" \
     bash scripts/web/build_web.sh <Runtime>/web
   npx wrangler pages deploy <Runtime>/web --project-name <Pages 项目>
   ```
6. Tunnel：在 Cloudflare 建远程管理隧道，`cloudflared tunnel create` 后 `tunnel route dns <隧道> <API 域名>`，config.yml 的 ingress 指向 `http://127.0.0.1:<PROXY_PORT>`，路径填 `TUNNEL_CONFIG`（或远程管理隧道的令牌填 `TUNNEL_TOKEN`），重跑第 3 步。

## 已知缺口（交各泳道）

- data-platform 没有自带启动入口，这里的 `DataPlatformServer.java` 只做装配；`/api/data-platform/mastery/events`、`/progress/sync` 在服务端还没有接收端，前端发送失败会留在本地队列重试，不影响学习流程。
- `accounts/{id}/...` 读接口目前不校验会话令牌，内部测试只用匿名编号，正式上线前需补会话校验（S-31）。
