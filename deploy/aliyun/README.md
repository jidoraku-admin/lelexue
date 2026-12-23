# 阿里云 Linux 部署（S-68-a）

依据：`docs/architecture/production-aliyun-mainland.md` 第 3.2 节（PR #4910）、0077。对应测试环境的 `deploy/jidoraku02/start-services.ps1`，但不依赖 Windows。本目录只提供文件，不购买、不改线上配置、不含任何真实密钥。

## 目录约定

| 路径 | 内容 |
| --- | --- |
| `/opt/lelexue/jdk` | JDK 21（解压 Temurin 或 Alibaba Dragonwell 21 的 tar.gz，目录名改为 jdk） |
| `/opt/lelexue/app/identity/identity.jar` | `services/identity` 执行 `mvn -DskipTests package` 的产物 |
| `/opt/lelexue/app/data-platform/{data-platform.jar,lib/}` | `mvn -DskipTests package`，再 `mvn dependency:copy-dependencies -DincludeScope=runtime -DoutputDirectory=lib` |
| `/opt/lelexue/app/ai-gateway/{ai-gateway.jar,lib/}` | 同上（只在 `ENABLE_AI_GATEWAY=true` 时需要） |
| `/opt/lelexue/app/DataPlatformServer.java` | 复制自 `deploy/jidoraku02/DataPlatformServer.java`（D-35 完成后改用正式 jar） |
| `/etc/lelexue/lelexue.env` | 由 `env.example` 填写，权限 600，属主 `lelexue`，不入仓库 |
| `/var/log/lelexue/` | 三服务日志（`*.log`），由 start.sh 创建 |

## 一条命令启动

```
sudo ./start.sh            # 安装并启动 systemd 单元，等健康检查全绿
sudo ./start.sh --dry-run  # 只打印将做的动作，不改任何东西
sudo ./start.sh --no-systemd  # 无 systemd 的容器：以 lelexue 用户后台启动
./healthcheck.sh           # 单独做健康检查，全绿退出 0
```

- 服务监听 127.0.0.1，对外入口由 S-68-b 的 Caddy 提供。
- 数据库（RDS）与库账号由人工先建好；迁移由身份服务、数据平台首次启动时执行（见 `deploy/jidoraku02/README.md` 第 2 步的授权语句；空库演练见 S-68-d）。
- 健康检查：服务没有专门的 `/health`，对本机端口发 HTTP 请求，有任意状态码即视为进程在服务；端口无响应则失败。
- 日志查看：`journalctl -u lelexue-identity` 或 `tail -f /var/log/lelexue/identity.log`。
- 升级：替换 `/opt/lelexue/app` 下的 jar 后 `sudo systemctl restart lelexue-<服务>`。

## 反向代理（S-68-b）

`Caddyfile` 监听公网 80/443，域名取 `API_DOMAIN`，证书由 Caddy 自动申请（需域名已解析到本机并备案，安全组只放行 80/443，不放行 8081～8083）。

- 白名单：只转发身份服务的登录、刷新、登出与账号下 4 个子路径，以及数据平台 6 个事件与同步接口；其余路径一律 404（建账号、管理接口不对外）。
- CORS：只对 `WEB_ORIGIN` 放行（含预检）。
- 服务密钥：由代理以调用方 `web-gateway` 注入 `LELEXUE_SVC_KEY_WEB_GATEWAY`，不进前端。
- 启动：先导入 `/etc/lelexue/lelexue.env`，再 `caddy run --config deploy/aliyun/Caddyfile`；正式用 systemd 单元加 `EnvironmentFile=/etc/lelexue/lelexue.env` 运行（单元随真机验证 S-68-g 一并确认）。
- 校验：`caddy validate --config deploy/aliyun/Caddyfile`（需先导入环境变量）。
- 改用阿里云证书：证书与私钥放 `/etc/lelexue/tls/`（权限 600），打开 Caddyfile 中注释的 `tls` 行。
- 未验证：云端容器没有 caddy，本行未做 `caddy validate` 与白名单外 404 的实测，已并入 S-68-g 真机验证。
