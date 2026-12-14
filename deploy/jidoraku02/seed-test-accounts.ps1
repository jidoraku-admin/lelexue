<#
  生成内部测试用匿名编号账号（S-45-z；0077 第 2 条：机构分配匿名编号，不收集姓名、手机号、照片）。
  直接调用本机身份服务（不经公网代理），调用方 ops，密钥取 LELEXUE_SVC_KEY_OPS。
  用法：powershell -ExecutionPolicy Bypass -File seed-test-accounts.ps1 -Runtime D:\path\to\runtime [-Org org01] [-Count 3]
  账号与口令写到 <Runtime>\test-accounts.txt（不入仓库），同名账号已存在则跳过。
#>
param(
  [Parameter(Mandatory = $true)][string]$Runtime,
  [string]$Org = 'org01',
  [int]$Count = 3
)
$ErrorActionPreference = 'Stop'
$cfg = @{}
Get-Content (Join-Path $Runtime 'lelexue.env') -Encoding UTF8 | ForEach-Object {
  $line = $_.Trim([char]0xFEFF).Trim()
  if ($line -match '^([A-Z0-9_]+)=(.*)$') { $cfg[$Matches[1]] = $Matches[2] }
}
$base = "http://127.0.0.1:$($cfg.IDENTITY_PORT)/api/identity"
$headers = @{ 'X-Lelexue-Caller' = 'ops'; 'X-Lelexue-Service-Key' = $cfg.LELEXUE_SVC_KEY_OPS }

function Invoke-Identity([string]$path, $body) {
  try {
    Invoke-RestMethod -Method Post -Uri "$base$path" -Headers $headers -ContentType 'application/json' `
      -Body ($body | ConvertTo-Json -Compress)
  } catch {
    $code = $_.Exception.Response.StatusCode.value__
    if ($code -eq 409) { return $null }
    throw "POST $path 失败：HTTP $code"
  }
}
function New-Password {
  $chars = 'abcdefghjkmnpqrstuvwxyz23456789'.ToCharArray()
  $b = New-Object byte[] 8
  [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
  -join ($b | ForEach-Object { $chars[$_ % $chars.Length] })
}

$parentId = "$Org-admin"
Invoke-Identity '/parents' @{ userId = $parentId; seatLimit = $Count } | Out-Null

$out = Join-Path $Runtime 'test-accounts.txt'
$lines = @()
for ($i = 1; $i -le $Count; $i++) {
  $login = '{0}s{1:D2}' -f $Org, $i
  $pw = New-Password
  $r = Invoke-Identity "/parents/$parentId/students" @{ studentId = "$Org-stu-$('{0:D2}' -f $i)"; loginName = $login; password = $pw }
  if ($r) { $lines += "$login`t$pw"; Write-Host "已建：$login" } else { Write-Host "已存在，跳过：$login" }
}
if ($lines.Count -gt 0) { Add-Content -Path $out -Value $lines -Encoding UTF8 }
Write-Host "账号清单：$out"
