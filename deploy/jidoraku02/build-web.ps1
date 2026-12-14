<#
  Windows 上构建 Web 版（与 scripts/web/build_web.sh 同一契约：hub 在 /，学科在 /<学科>/，生成 _redirects）。
  Git Bash 下跑 build_web.sh 会因盘符路径大小写不一致让 dart2js 崩溃，所以部署机用本脚本。
  用法：powershell -ExecutionPolicy Bypass -File build-web.ps1 -Out D:\path\to\runtime\web -ApiOrigin https://api.example.com [-Flutter D:\tools\flutter\bin\flutter.bat]
#>
param(
  [Parameter(Mandatory = $true)][string]$Out,
  [Parameter(Mandatory = $true)][string]$ApiOrigin,
  [string]$Flutter = 'flutter'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) '..\..')).Path
$api = $ApiOrigin.TrimEnd('/')
$defines = @(
  "--dart-define=IDENTITY_BASE_URL=$api/api/identity",
  "--dart-define=LELEXUE_IDENTITY_BASE_URL=$api",
  "--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=$api")
$subjects = 'english', 'math', 'chinese', 'physics', 'chemistry'

function Build-App([string]$app, [string]$base, [string]$sub) {
  Write-Host "==> 构建 apps/$app，base href: $base"
  Push-Location (Join-Path $root "apps\$app")
  try {
    & $Flutter build web --release --base-href $base @defines
    if ($LASTEXITCODE -ne 0) { throw "apps/$app 构建失败" }
  } finally { Pop-Location }
  $dest = if ($sub) { Join-Path $Out $sub } else { $Out }
  New-Item -ItemType Directory -Force $dest | Out-Null
  Copy-Item -Recurse -Force (Join-Path $root "apps\$app\build\web\*") $dest
}

if (Test-Path $Out) { Remove-Item -Recurse -Force $Out }
New-Item -ItemType Directory -Force $Out | Out-Null
Build-App 'hub' '/' ''
$built = @()
foreach ($s in $subjects) {
  if (Test-Path (Join-Path $root "apps\$s\web\index.html")) { Build-App $s "/$s/" $s; $built += $s }
  else { Write-Host "跳过 ${s}：apps/$s/web/index.html 不存在" }
}
# 学科子路径在前，hub 根回退在后（同 build_web.sh）
$lines = @($built | ForEach-Object { "/$_/* /$_/index.html 200" }) + '/* /index.html 200'
[IO.File]::WriteAllLines((Join-Path $Out '_redirects'), $lines)
Write-Host "完成：$Out"
