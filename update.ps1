param(
  [string]$Target = (Join-Path $env:USERPROFILE '.dsh\skills'),
  [string]$Repo = 'li345299670/dsh-skills',
  [string]$Branch = 'main',
  [switch]$Check
)

$ErrorActionPreference = 'Stop'

function Get-TreeFingerprint {
  param([string]$Dir)
  $root = (Resolve-Path $Dir).Path.TrimEnd('\')
  $lines = Get-ChildItem -Path $Dir -Recurse -File |
    Sort-Object FullName |
    ForEach-Object {
      $rel = $_.FullName.Substring($root.Length).TrimStart('\')
      $h = (Get-FileHash -Path $_.FullName -Algorithm SHA256).Hash
      "$rel=$h"
    }
  return ($lines -join "`n")
}

Write-Host "==> 获取远端版本 $Repo@$Branch" -ForegroundColor Cyan
$tmp = Join-Path $env:TEMP ("dsh-skills-upd-" + [guid]::NewGuid().ToString('N'))
$zip = "$tmp.zip"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
  Invoke-WebRequest -UseBasicParsing "https://codeload.github.com/$Repo/zip/refs/heads/$Branch" -OutFile $zip
  Expand-Archive -Path $zip -DestinationPath $tmp -Force

  $src = Get-ChildItem $tmp -Directory | Select-Object -First 1
  $skillsDir = Join-Path $src.FullName 'skills'
  if (-not (Test-Path $skillsDir)) { throw "包里没有 skills 目录" }

  $verFile = Join-Path $src.FullName 'VERSION'
  $remoteVer = if (Test-Path $verFile) { (Get-Content $verFile -TotalCount 1) } else { '(未知)' }
  Write-Host "远端版本：$remoteVer" -ForegroundColor DarkGray

  $installed = 0; $new = 0; $up = 0; $same = 0; $pending = @()

  foreach ($d in Get-ChildItem $skillsDir -Directory) {
    $name = $d.Name
    $dest = Join-Path $Target $name
    if (-not (Test-Path $dest)) {
      $pending += [pscustomobject]@{ Name = $name; Kind = 'new'; Src = $d.FullName }
      continue
    }
    if ((Get-TreeFingerprint $dest) -eq (Get-TreeFingerprint $d.FullName)) {
      $same++
    } else {
      $pending += [pscustomobject]@{ Name = $name; Kind = 'update'; Src = $d.FullName }
    }
  }

  if ($Check) {
    if ($pending.Count -eq 0) {
      Write-Host "已是最新（$same 个技能一致）" -ForegroundColor Green
    } else {
      foreach ($p in $pending) { Write-Host ("  " + $p.Kind + " " + $p.Name) -ForegroundColor Yellow }
      Write-Host ("共 " + $pending.Count + " 个技能可更新/待安装") -ForegroundColor Yellow
    }
    exit 0
  }

  New-Item -ItemType Directory -Force -Path $Target | Out-Null
  $stamp = Get-Date -Format 'yyyyMMddHHmmss'
  foreach ($p in $pending) {
    $dest = Join-Path $Target $p.Name
    if ($p.Kind -eq 'update') {
      Move-Item -Path $dest -Destination "$dest.bak-$stamp" -Force
      Copy-Item -Path $p.Src -Destination $dest -Recurse -Force
      Write-Host ("  ↑ 更新 " + $p.Name + "（旧版备份 " + $p.Name + ".bak-" + $stamp + "）") -ForegroundColor Green
      $up++
    } else {
      Copy-Item -Path $p.Src -Destination $dest -Recurse -Force
      Write-Host ("  + 新增 " + $p.Name) -ForegroundColor Green
      $new++
    }
  }

  $marker = Join-Path $Target '.dsh-skills-version'
  "remote_version: $remoteVer`nupdated_at: " + (Get-Date -Format 'o') | Set-Content -Path $marker -Encoding UTF8

  Write-Host ""
  Write-Host ("完成：更新 $up / 新增 $new / 已最新 $same（远端版本 $remoteVer）") -ForegroundColor Cyan
  Write-Host "重启 DSH 会话（或等下一轮技能目录刷新）后生效。" -ForegroundColor Cyan
}
finally {
  Remove-Item $zip -Force -ErrorAction SilentlyContinue
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
