param(
  [string]$InstallDir = ''
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$OfficialAsarSha = 'd7f4c28aece75e26ac78eb8492612fe5603084ee305eb22aa8bf404404c46241'
$PatchedAsarSha  = 'ec84f8dfc5291efa61d18cf9b86df10dc512ffc9d467559dca1ee9483695cad8'

function Get-FileSha256([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Test-KimiInstallDir([string]$Dir) {
  if (-not $Dir) { return $false }
  return ((Test-Path -LiteralPath (Join-Path $Dir 'Kimi Code.exe')) -and
          (Test-Path -LiteralPath (Join-Path $Dir 'resources\app.asar')))
}
function Find-KimiInstallDir {
  $candidates = @()
  foreach ($root in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall',
                      'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall',
                      'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall')) {
    try {
      if (-not (Test-Path $root)) { continue }
      Get-ChildItem $root -ErrorAction SilentlyContinue | ForEach-Object {
        $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
        if ($p -and $p.DisplayName -and ($p.DisplayName -like 'Kimi Code*')) {
          if ($p.InstallLocation) { $candidates += $p.InstallLocation }
          if ($p.UninstallString) {
            $u = $p.UninstallString.Trim('"')
            if ($u -match '^(.*)\\Uninstall ') { $candidates += $Matches[1] }
          }
        }
      }
    } catch {}
  }
  if ($env:LOCALAPPDATA) {
    $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\Kimi Code')
    $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\kimi-code')
    $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\KimiCode')
  }
  if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'Kimi Code') }
  foreach ($c in ($candidates | Select-Object -Unique)) {
    if (Test-KimiInstallDir $c) { return $c.TrimEnd('\') }
  }
  return ''
}

Write-Host '============================================' -ForegroundColor Cyan
Write-Host '  Kimi Code 桌面端 · 提示词优化器插件 还原官方版' -ForegroundColor Cyan
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ''

if (-not $InstallDir) { $InstallDir = Find-KimiInstallDir }
if (-not $InstallDir -or -not (Test-KimiInstallDir $InstallDir)) {
  Write-Host '[失败] 没有找到已安装的 Kimi Code 桌面端，请用 -InstallDir 手动指定安装目录。' -ForegroundColor Red
  exit 1
}
Write-Host "找到 Kimi Code 安装目录: $InstallDir"

if (Get-Process -Name 'Kimi Code' -ErrorAction SilentlyContinue) {
  Write-Host '[失败] 检测到 Kimi Code 正在运行，请先完全退出（含托盘）后再还原。' -ForegroundColor Red
  exit 2
}

$resDir = Join-Path $InstallDir 'resources'
$asarPath = Join-Path $resDir 'app.asar'
$distPath = Join-Path $resDir 'desktop-dist'
$backupDir = Join-Path $resDir 'prompt-optimizer-backup'
$backupAsar = Join-Path $backupDir 'app.asar'

if (-not (Test-Path -LiteralPath $backupAsar)) {
  Write-Host '[失败] 没有找到备份目录，无法用备份还原。' -ForegroundColor Red
  Write-Host "       期望路径: $backupDir" -ForegroundColor DarkGray
  Write-Host '       可以重新运行官方 Kimi Code 1.7.2 安装包覆盖安装，即可恢复官方版（个人数据不受影响）。' -ForegroundColor Yellow
  exit 3
}

if ((Get-FileSha256 $backupAsar) -ne $OfficialAsarSha) {
  Write-Host '[失败] 备份的 app.asar 不是官方 1.7.2 原版，已中止以免损坏客户端。' -ForegroundColor Red
  exit 4
}

Copy-Item -LiteralPath $backupAsar -Destination $asarPath -Force
$backupDist = Join-Path $backupDir 'desktop-dist'
if (Test-Path -LiteralPath $backupDist) {
  if (Test-Path -LiteralPath $distPath) { Remove-Item -LiteralPath $distPath -Recurse -Force }
  Copy-Item -LiteralPath $backupDist -Destination $distPath -Recurse -Force
}
Remove-Item -LiteralPath $backupDir -Recurse -Force
Write-Host ''
Write-Host '还原成功：已恢复为官方 Kimi Code 1.7.2 原版文件（登录态、会话记录与配置都保留）。' -ForegroundColor Green
Write-Host '重新打开 Kimi Code 即可回到官方原版界面。' -ForegroundColor Green
exit 0
