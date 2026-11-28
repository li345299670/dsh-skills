param(
  [string]$Target = (Join-Path $env:USERPROFILE '.dsh\skills'),
  [string]$Repo = 'li345299670/dsh-skills',
  [string]$Branch = 'main'
)

$ErrorActionPreference = 'Stop'

Write-Host "==> 下载 $Repo ($Branch)" -ForegroundColor Cyan
$tmp = Join-Path $env:TEMP ("dsh-skills-" + [guid]::NewGuid().ToString('N'))
$zip = "$tmp.zip"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
Invoke-WebRequest -UseBasicParsing "https://codeload.github.com/$Repo/zip/refs/heads/$Branch" -OutFile $zip
Expand-Archive -Path $zip -DestinationPath $tmp -Force

$src = Get-ChildItem $tmp -Directory | Select-Object -First 1
$skillsDir = Join-Path $src.FullName 'skills'
if (-not (Test-Path $skillsDir)) { throw "包里没有 skills 目录：$skillsDir" }

New-Item -ItemType Directory -Force -Path $Target | Out-Null
$stamp = Get-Date -Format 'yyyyMMddHHmmss'
$count = 0
Get-ChildItem $skillsDir -Directory | ForEach-Object {
  $dest = Join-Path $Target $_.Name
  if (Test-Path $dest) {
    $bak = "$dest.bak-$stamp"
    Move-Item -Path $dest -Destination $bak -Force
    Write-Host "   备份旧版 -> $(Split-Path $bak -Leaf)" -ForegroundColor DarkGray
  }
  Copy-Item -Path $_.FullName -Destination $dest -Recurse -Force
  Write-Host "   已安装 $($_.Name)" -ForegroundColor Green
  $count++
}

$verFile = Join-Path $src.FullName 'VERSION'
$remoteVer = if (Test-Path $verFile) { (Get-Content $verFile -TotalCount 1) } else { '(未知)' }
"remote_version: $remoteVer`ninstalled_at: " + (Get-Date -Format 'o') | Set-Content -Path (Join-Path $Target '.dsh-skills-version') -Encoding UTF8

Remove-Item $zip -Force -ErrorAction SilentlyContinue
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "完成：$count 个技能 -> $Target" -ForegroundColor Cyan
Write-Host "重启 DSH 会话（或等下一轮技能目录刷新）即可使用。" -ForegroundColor Cyan
