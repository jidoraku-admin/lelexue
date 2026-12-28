<#
  Windows 上构建 Web 版（与 scripts/web/build_web.sh 同一契约：hub 在 /，学科在 /<学科>/，生成 _redirects）。
  Git Bash 下跑 build_web.sh 会因盘符路径大小写不一致让 dart2js 崩溃，所以部署机用本脚本。
  用法：powershell -ExecutionPolicy Bypass -File build-web.ps1 -Out D:\path\to\runtime\web -ApiOrigin https://api.example.com [-Flutter D:\tools\flutter\bin\flutter.bat] [-FilmBaseUrl https://films.jidoraku.com/f/]
#>
param(
  [Parameter(Mandatory = $true)][string]$Out,
  [Parameter(Mandatory = $true)][string]$ApiOrigin,
  [string]$Flutter = 'flutter',
  [switch]$NoUnlockAll,
  # 讲解片/故事片地址前缀（S-76-m：LELEXUE_FILM_BASE_URL；应用拼法是「前缀 + 清单里的 file」，所以要带 /f/）。
  # 测试期默认指向 jidoraku03 上的 films.jidoraku.com；正式构建换存储时传新前缀，传空字符串则不设（片子退回卡片）。
  [string]$FilmBaseUrl = 'https://films.jidoraku.com/f/'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) '..\..')).Path
$api = $ApiOrigin.TrimEnd('/')
$defines = @(
  "--dart-define=IDENTITY_BASE_URL=$api/api/identity",
  "--dart-define=LELEXUE_IDENTITY_BASE_URL=$api",
  "--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL=$api",
  # hub「我的成长」读 DATA_PLATFORM_BASE_URL（默认相对路径，会打到 Pages 域名得 404）
  "--dart-define=DATA_PLATFORM_BASE_URL=$api/api/data-platform")
if ($FilmBaseUrl) { $defines += "--dart-define=LELEXUE_FILM_BASE_URL=$FilmBaseUrl" }
# 测试环境默认五科全部解锁，便于真人测试（S-45-z；PR #3158 的 LELEXUE_UNLOCK_ALL）。正式环境用 -NoUnlockAll。
if (-not $NoUnlockAll) { $defines += '--dart-define=LELEXUE_UNLOCK_ALL=true' }
$subjects = 'english', 'math', 'chinese', 'physics', 'chemistry'

function Build-App([string]$app, [string]$base, [string]$sub) {
  Write-Host "==> 构建 apps/$app，base href: $base"
  Push-Location (Join-Path $root "apps\$app")
  try {
    & $Flutter build web --release --no-web-resources-cdn --base-href $base @defines
    if ($LASTEXITCODE -ne 0) { throw "apps/$app 构建失败" }
  } finally { Pop-Location }
  # 产物检查（S-56-a）：必须自带 CanvasKit，且不得引用 Google CDN 上的 CanvasKit，否则连不上 gstatic 时整页空白。
  $bw = Join-Path $root "apps\$app\build\web"
  if (-not (Test-Path (Join-Path $bw 'canvaskit\canvaskit.wasm'))) { throw "构建检查失败：apps/$app 产物缺少本地 canvaskit/canvaskit.wasm" }
  if (Select-String -Path (Join-Path $bw 'main.dart.js') -SimpleMatch 'www.gstatic.com/flutter-canvaskit' -Quiet) { throw "构建检查失败：apps/$app 的 main.dart.js 仍引用 www.gstatic.com/flutter-canvaskit（是否漏了 --no-web-resources-cdn）" }
  $dest = if ($sub) { Join-Path $Out $sub } else { $Out }
  New-Item -ItemType Directory -Force $dest | Out-Null
  Copy-Item -Recurse -Force (Join-Path $root "apps\$app\build\web\*") $dest
}

# 入口脚本加内容版本号：Cloudflare 对 .js 下发 4 小时浏览器缓存，不加版本号时发布后仍会运行旧的 main.dart.js。
# index.html 每次都会重新校验，由它带出新版本号。
function Set-EntryVersion([string]$dir) {
  $utf8 = New-Object Text.UTF8Encoding $false
  $edits = @(
    @('main.dart.js', 'flutter_bootstrap.js', '"mainJsPath":"main.dart.js"', '"mainJsPath":"main.dart.js?v={0}"'),
    @('flutter_bootstrap.js', 'index.html', 'src="flutter_bootstrap.js"', 'src="flutter_bootstrap.js?v={0}"'))
  foreach ($e in $edits) {
    $v = (Get-FileHash (Join-Path $dir $e[0]) -Algorithm SHA256).Hash.Substring(0, 12).ToLower()
    $file = Join-Path $dir $e[1]
    $text = [IO.File]::ReadAllText($file, $utf8)
    if (-not $text.Contains($e[2])) { throw "$file 中没有 $($e[2])，无法加版本号" }
    [IO.File]::WriteAllText($file, $text.Replace($e[2], $e[3].Replace('{0}', $v)), $utf8)
  }
}

if (Test-Path $Out) { Remove-Item -Recurse -Force $Out }
New-Item -ItemType Directory -Force $Out | Out-Null
Build-App 'hub' '/' ''
$built = @()
foreach ($s in $subjects) {
  if (Test-Path (Join-Path $root "apps\$s\web\index.html")) { Build-App $s "/$s/" $s; $built += $s }
  else { Write-Host "跳过 ${s}：apps/$s/web/index.html 不存在" }
}
Set-EntryVersion $Out
foreach ($s in $built) { Set-EntryVersion (Join-Path $Out $s) }
# 学科子路径的预览回退保留；hub 不加根回退，并放一个 404.html。
# 原因：学科资源先按 assets/... 读、读不到（404）再改读 packages/lelexue_<学科>/...（如 english_assets.dart）。
# 根回退或 Pages 的单页模式（没有顶层 404.html 时自动开启）会把缺失资源回成 index.html（200），
# 学科拿到 HTML 当 JSON 解析而报错。hub 用 # 路由，不需要根回退。
$lines = @($built | ForEach-Object { "/$_/* /$_/index.html 200" })
[IO.File]::WriteAllLines((Join-Path $Out '_redirects'), $lines)
# Pages 默认给 js/字体 max-age=14400，换版后 4 小时内浏览器不问服务器；改为每次校验（ETag，未变化返回 304）。
[IO.File]::WriteAllLines((Join-Path $Out '_headers'), @('/*', '  Cache-Control: public, max-age=0, must-revalidate'))
[IO.File]::WriteAllText((Join-Path $Out '404.html'),
  '<!DOCTYPE html><html lang="zh"><meta charset="utf-8"><title>404</title><p>页面不存在。<a href="/">回到乐乐学</a></p></html>',
  (New-Object Text.UTF8Encoding $false))
Write-Host "完成：$Out"
