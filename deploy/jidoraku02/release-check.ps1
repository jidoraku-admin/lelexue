<#
  发版前只读核对：线上后端程序包是否落后于 origin/main 上 services/ 的最新提交，并抽查接口路由是否已放行。
  用法：powershell -ExecutionPolicy Bypass -File release-check.ps1 -Runtime D:\path\to\runtime [-ApiOrigin https://api.example.com]
  - 只读：不读 lelexue.env、test-accounts.txt 等口令文件，不输出任何口令或令牌；不重建、不重启。
  - 判断依据：<Runtime>\app\<服务>\ 里 jar 的修改时间 与 origin/main 上 services/<服务> 最近一次提交时间。
    提交更晚 = 需要重建（并按 README「发版步骤」备份数据库后重启）。
  - 接口抽查不带令牌：路由已放行时应返回 401（或 405/400），返回 404 说明代理白名单或后端包缺这条路由。
  - 退出码：0 = 无需处理；1 = 有需要重建的服务或接口 404；2 = 无法核对。
#>
param(
  [Parameter(Mandatory = $true)][string]$Runtime,
  [string]$ApiOrigin = 'https://lelexue-api.jidoraku.com'
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) '..\..')).Path
$need = $false
$bad = $false

& git -C $repo fetch origin main --quiet
if ($LASTEXITCODE -ne 0) { Write-Host '无法 fetch origin/main'; exit 2 }
$head = (& git -C $repo rev-parse --short origin/main).Trim()
Write-Host "origin/main = $head"
Write-Host ''
Write-Host '== 后端程序包与 services/ 最新提交 =='
$jars = [ordered]@{
  'identity'     = 'app\identity\identity.jar'
  'data-platform' = 'app\data-platform\data-platform.jar'
  'ai-gateway'   = 'app\ai-gateway\ai-gateway.jar'
}
foreach ($name in $jars.Keys) {
  $jar = Join-Path $Runtime $jars[$name]
  $ct = (& git -C $repo log -1 --format=%ct origin/main -- "services/$name").Trim()
  if (-not $ct) { Write-Host ("{0,-14} 仓库里没有 services/{0} 的提交" -f $name); continue }
  $commit = (& git -C $repo log -1 --format='%h %s' origin/main -- "services/$name").Trim()
  $commitTime = [DateTimeOffset]::FromUnixTimeSeconds([int64]$ct).LocalDateTime
  if (-not (Test-Path $jar)) { Write-Host ("{0,-14} 找不到 {1}" -f $name, $jar); $need = $true; continue }
  $jarTime = (Get-Item $jar).LastWriteTime
  if ($commitTime -gt $jarTime) {
    $need = $true
    Write-Host ("{0,-14} 需要重建  程序包 {1:yyyy-MM-dd HH:mm}  <  最新提交 {2:yyyy-MM-dd HH:mm}  {3}" -f $name, $jarTime, $commitTime, $commit)
  } else {
    Write-Host ("{0,-14} 已是最新  程序包 {1:yyyy-MM-dd HH:mm}  >=  最新提交 {2:yyyy-MM-dd HH:mm}" -f $name, $jarTime, $commitTime)
  }
}
Write-Host '（提示：data-platform 由运行目录里 pin 住的 DataPlatformServer.java 启动，新提交若只在 DataPlatformMain 等未被入口使用的类里，重建对线上没有效果，看提交内容再定。）'

Write-Host ''
Write-Host '== 前端构建目录 =='
$latestWeb = Get-ChildItem -Directory $Runtime -Filter 'web-*' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($latestWeb) {
  Write-Host ("最近一次前端构建目录：{0}（{1:yyyy-MM-dd HH:mm}）" -f $latestWeb.Name, $latestWeb.LastWriteTime)
  if ($latestWeb.Name -notlike "*$head*") { Write-Host "  目录名里的提交与 origin/main ($head) 不同：发版前请基于最新 main 重新构建。" }
} else { Write-Host '没有找到 web-* 构建目录' }

Write-Host ''
Write-Host '== 接口路由抽查（不带令牌，期望 401） =='
$paths = @(
  '/api/data-platform/mastery/summary?userId=probe',
  '/api/data-platform/progress/snapshots',
  '/api/data-platform/mastery/events',
  '/api/data-platform/progress/sync'
)
foreach ($p in $paths) {
  $code = (& curl.exe -s -o NUL -w '%{http_code}' ($ApiOrigin.TrimEnd('/') + $p)).Trim()
  $flag = if ($code -eq '404' -or $code -eq '000' -or $code -match '^5') { $bad = $true; '异常' } else { '正常' }
  Write-Host ("{0}  {1}  {2}" -f $flag, $code, $p)
}

Write-Host ''
if ($need -or $bad) {
  Write-Host '结论：有需要处理的项（见上）。重建后端前先备份数据库，步骤见 README「发版步骤」。'
  exit 1
}
Write-Host '结论：后端与接口路由无需处理。'
exit 0
