<#
  乐乐学测试环境一键启动（S-45-z，jidoraku02）。
  用法：powershell -ExecutionPolicy Bypass -File start-services.ps1 -Runtime D:\path\to\runtime -Tools D:\path\to\tools
  - 运行配置读 <Runtime>\lelexue.env（变量见 env.example，不入仓库）。
  - 程序包在 <Runtime>\app\（identity.jar、data-platform.jar + lib、ai-gateway.jar + lib），由 build-services.ps1 生成。
  - 日志写 <Runtime>\logs\。已在运行的组件跳过（按端口判断）。
  - ai-gateway 在配置了 Cloudflare（CF_ACCOUNT_ID 与 CF_API_TOKEN）或私有 AI 库（AI_COMPAT_BASE_URL）时启动（0076：不处理学生数据）。
  - cloudflared 只在 TUNNEL_TOKEN 配置时启动。
#>
param(
  [Parameter(Mandatory = $true)][string]$Runtime,
  [Parameter(Mandatory = $true)][string]$Tools,
  [string]$MysqlBin = 'C:\Program Files\MySQL\MySQL Server 8.0\bin'
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$logs = Join-Path $Runtime 'logs'
New-Item -ItemType Directory -Force $logs | Out-Null

# 读取运行配置到当前进程环境（子进程继承）
Get-Content (Join-Path $Runtime 'lelexue.env') -Encoding UTF8 | ForEach-Object {
  $line = $_.Trim([char]0xFEFF).Trim()
  if ($line -match '^([A-Z0-9_]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process') }
}

$jdk = Get-ChildItem $Tools -Directory -Filter 'jdk-21*' | Select-Object -First 1
if (-not $jdk) { throw '未找到 JDK 21（tools\jdk-21*）' }
$java = Join-Path $jdk.FullName 'bin\java.exe'

function Test-Port([int]$port) {
  [bool](Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue)
}
function Start-Component([string]$name, [int]$port, [string]$exe, [string[]]$argv) {
  if ($port -gt 0 -and (Test-Port $port)) { Write-Host "$name 已在运行（端口 $port）"; return }
  $p = Start-Process -FilePath $exe -ArgumentList $argv -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput (Join-Path $logs "$name.out.log") -RedirectStandardError (Join-Path $logs "$name.err.log")
  Write-Host "$name 已启动 pid=$($p.Id)"
}
function Wait-Port([string]$name, [int]$port, [int]$seconds = 90) {
  for ($i = 0; $i -lt $seconds; $i++) { if (Test-Port $port) { return } ; Start-Sleep 1 }
  throw "$name 未在 $seconds 秒内监听端口 $port，见 $logs"
}

# 1. MySQL（独立实例，数据目录在 Runtime 下）
$mysqlPort = [int]$env:MYSQL_PORT
if (-not (Test-Port $mysqlPort)) {
  Start-Process -FilePath (Join-Path $MysqlBin 'mysqld.exe') -ArgumentList "--defaults-file=`"$(Join-Path $Runtime 'mysql-data\my.ini')`"" -WindowStyle Hidden
  Wait-Port 'mysql' $mysqlPort
  Write-Host 'mysql 已启动'
} else { Write-Host "mysql 已在运行（端口 $mysqlPort）" }

$app = Join-Path $Runtime 'app'

# 2. identity（Spring Boot；allowed-callers 走配置）
Start-Component 'identity' ([int]$env:IDENTITY_PORT) $java @(
  '-jar', "`"$(Join-Path $app 'identity\identity.jar')`"",
  "--identity.allowed-callers=$($env:IDENTITY_ALLOWED_CALLERS)",
  '--server.address=127.0.0.1')

# 3. data-platform（源文件模式启动器）
# 优先使用运行目录里与 jar 配套的启动入口（pin 在 D-29 版；jar 未升级时仓库里的新入口会编译失败）
$dpSrc = Join-Path $app 'data-platform\DataPlatformServer.java'
if (-not (Test-Path $dpSrc)) { $dpSrc = Join-Path $here 'DataPlatformServer.java' }
$dpCp = "$(Join-Path $app 'data-platform\data-platform.jar');$(Join-Path $app 'data-platform\lib')\*"
Start-Component 'data-platform' ([int]$env:DATA_PLATFORM_PORT) $java @(
  '-cp', "`"$dpCp`"", "`"$dpSrc`"")

# 4. ai-gateway（配置了 Cloudflare 或私有 AI 库时启动）
if (($env:CF_ACCOUNT_ID -and $env:CF_API_TOKEN) -or $env:AI_COMPAT_BASE_URL) {
  $gwCp = "$(Join-Path $app 'ai-gateway\ai-gateway.jar');$(Join-Path $app 'ai-gateway\lib')\*"
  Start-Component 'ai-gateway' ([int]$env:AI_GATEWAY_PORT) $java @('-cp', "`"$gwCp`"", 'jidoraku.lelexue.aigateway.GatewayMain')
} else { Write-Host 'ai-gateway 跳过：未配置 CF_ACCOUNT_ID / CF_API_TOKEN 或 AI_COMPAT_BASE_URL' }

# 5. 反向代理
Start-Component 'proxy' ([int]$env:PROXY_PORT) (Join-Path $Tools 'caddy\caddy.exe') @(
  'run', '--config', "`"$(Join-Path $here 'Caddyfile')`"", '--adapter', 'caddyfile')

# 6. Cloudflare Tunnel：TUNNEL_CONFIG（本地管理隧道的 config.yml，含 ingress）优先，其次 TUNNEL_TOKEN（远程管理隧道）
if ($env:TUNNEL_CONFIG -or $env:TUNNEL_TOKEN) {
  $cfArgs = if ($env:TUNNEL_CONFIG) { @('tunnel', '--no-autoupdate', '--config', "`"$($env:TUNNEL_CONFIG)`"", 'run') }
            else { @('tunnel', '--no-autoupdate', 'run') }
  if (Get-Process cloudflared -ErrorAction SilentlyContinue) { Write-Host 'cloudflared 已在运行' }
  else { Start-Component 'cloudflared' 0 (Join-Path $Tools 'cloudflared.exe') $cfArgs }
} else { Write-Host 'cloudflared 跳过：未配置 TUNNEL_CONFIG / TUNNEL_TOKEN' }

Wait-Port 'identity' ([int]$env:IDENTITY_PORT) 120
Wait-Port 'data-platform' ([int]$env:DATA_PLATFORM_PORT) 120
Write-Host '启动完成'
