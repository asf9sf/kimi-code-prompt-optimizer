param(
  [string]$InstallDir = '',
  [string]$PayloadDir = ''
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $PayloadDir) { $PayloadDir = Join-Path $scriptDir 'payload' }

# 官方 Kimi Code 1.7.2 的原始 app.asar 哈希（用来确认目标机器确实是 1.7.2 原版）
$OfficialAsarSha = 'd7f4c28aece75e26ac78eb8492612fe5603084ee305eb22aa8bf404404c46241'
# 本插件覆盖包里的 app.asar 哈希
$PatchedAsarSha  = 'ec84f8dfc5291efa61d18cf9b86df10dc512ffc9d467559dca1ee9483695cad8'
$RequiredVersion = '1.7.2'

function Get-FileSha256([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Test-KimiInstallDir([string]$Dir) {
  if (-not $Dir) { return $false }
  $exe = Join-Path $Dir 'Kimi Code.exe'
  $asar = Join-Path $Dir 'resources\app.asar'
  return ((Test-Path -LiteralPath $exe) -and (Test-Path -LiteralPath $asar))
}

function Find-KimiInstallDir {
  $candidates = @()
  # 1) 从卸载注册表项找（electron-builder NSIS 安装会写 InstallLocation / UninstallString）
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
  # 2) 常见默认安装路径兜底
  if ($env:LOCALAPPDATA) {
    $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\Kimi Code')
    $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\kimi-code')
    $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\KimiCode')
  }
  if ($env:ProgramFiles) {
    $candidates += (Join-Path $env:ProgramFiles 'Kimi Code')
  }
  foreach ($c in ($candidates | Select-Object -Unique)) {
    if (Test-KimiInstallDir $c) { return $c.TrimEnd('\') }
  }
  return ''
}

Write-Host '============================================' -ForegroundColor Cyan
Write-Host '  Kimi Code 桌面端 · 提示词优化器插件 覆盖安装' -ForegroundColor Cyan
Write-Host '============================================' -ForegroundColor Cyan
Write-Host ''

# 1) 定位安装目录
if (-not $InstallDir) { $InstallDir = Find-KimiInstallDir }
if (-not $InstallDir -or -not (Test-KimiInstallDir $InstallDir)) {
  Write-Host '[失败] 没有找到已安装的 Kimi Code 桌面端。' -ForegroundColor Red
  Write-Host '       请确认你已经装了官方 Kimi Code 1.7.2 for Windows，' -ForegroundColor Red
  Write-Host '       或者把 Kimi Code 安装目录作为参数传给本脚本：' -ForegroundColor Red
  Write-Host '       install.ps1 -InstallDir "D:\你的\Kimi Code 目录"' -ForegroundColor DarkGray
  exit 1
}
Write-Host "[1/5] 找到 Kimi Code 安装目录: $InstallDir"

# 2) 检查进程是否在运行
$proc = Get-Process -Name 'Kimi Code' -ErrorAction SilentlyContinue
if ($proc) {
  Write-Host '[失败] 检测到 Kimi Code 正在运行，请先完全退出（包括托盘图标右键退出）后再运行本脚本。' -ForegroundColor Red
  exit 2
}

# 3) 校验目标版本和原始文件
$asarPath = Join-Path $InstallDir 'resources\app.asar'
$exePath  = Join-Path $InstallDir 'Kimi Code.exe'
$fileVer = ''
try { $fileVer = (Get-Item -LiteralPath $exePath).VersionInfo.FileVersion } catch {}
$curSha = Get-FileSha256 $asarPath

if ($curSha -eq $PatchedAsarSha) {
  Write-Host '[提示] 这个 Kimi Code 已经装过本插件了，无需重复安装。要恢复官方版请运行 RESTORE-OFFICIAL.bat。' -ForegroundColor Yellow
  exit 0
}
if ($fileVer -and ($fileVer -notlike "$RequiredVersion*")) {
  Write-Host "[失败] 检测到 Kimi Code 版本是 $fileVer，本覆盖包只适配 $RequiredVersion。" -ForegroundColor Red
  Write-Host '       官方升级后插件需要按新版本重新构建，强行覆盖可能导致界面异常，已中止。' -ForegroundColor Red
  exit 3
}
if ($curSha -ne $OfficialAsarSha) {
  Write-Host '[失败] 当前 resources\app.asar 不是官方 1.7.2 原版文件（可能已改过或被升级过），为避免损坏客户端已中止。' -ForegroundColor Red
  Write-Host "       当前 sha256: $curSha" -ForegroundColor DarkGray
  Write-Host "       期望官方 sha256: $OfficialAsarSha" -ForegroundColor DarkGray
  exit 4
}
Write-Host "[2/5] 版本校验通过: Kimi Code $fileVer，app.asar 是官方 1.7.2 原版"

# 4) 备份官方文件（备份放在 resources\prompt-optimizer-backup，还原时用）
$payloadAsar = Join-Path $PayloadDir 'app.asar'
$payloadDist = Join-Path $PayloadDir 'desktop-dist'
if (-not (Test-Path -LiteralPath $payloadAsar) -or -not (Test-Path -LiteralPath $payloadDist)) {
  Write-Host '[失败] 覆盖包不完整：payload 目录里缺少 app.asar 或 desktop-dist，请重新解压完整压缩包。' -ForegroundColor Red
  exit 5
}
if ((Get-FileSha256 $payloadAsar) -ne $PatchedAsarSha) {
  Write-Host '[失败] 覆盖包里的 payload\app.asar 校验失败（文件可能解压损坏）。' -ForegroundColor Red
  exit 6
}

$resDir = Join-Path $InstallDir 'resources'
$backupDir = Join-Path $resDir 'prompt-optimizer-backup'
if (Test-Path -LiteralPath $backupDir) {
  Write-Host '[提示] 发现已存在的备份目录，说明之前装过本插件但还原备份没清掉，先清理旧备份。' -ForegroundColor Yellow
  Remove-Item -LiteralPath $backupDir -Recurse -Force
}
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
Copy-Item -LiteralPath $asarPath -Destination (Join-Path $backupDir 'app.asar') -Force
$origDist = Join-Path $resDir 'desktop-dist'
if (Test-Path -LiteralPath $origDist) {
  Copy-Item -LiteralPath $origDist -Destination (Join-Path $backupDir 'desktop-dist') -Recurse -Force
  $hasOrigDist = $true
} else { $hasOrigDist = $false }
@{ officialAsarSha = $OfficialAsarSha; version = $fileVer; hadDesktopDist = $hasOrigDist; installedAt = (Get-Date).ToString('s') } |
  ConvertTo-Json | Set-Content -LiteralPath (Join-Path $backupDir 'backup-info.json') -Encoding UTF8
Write-Host "[3/5] 已备份官方原文件到: $backupDir"

# 5) 覆盖安装插件
Copy-Item -LiteralPath $payloadAsar -Destination $asarPath -Force
if (Test-Path -LiteralPath $origDist) { Remove-Item -LiteralPath $origDist -Recurse -Force }
Copy-Item -LiteralPath $payloadDist -Destination $origDist -Recurse -Force

if ((Get-FileSha256 $asarPath) -ne $PatchedAsarSha) {
  Write-Host '[失败] 写入后校验不一致，正在尝试回滚...' -ForegroundColor Red
  Copy-Item -LiteralPath (Join-Path $backupDir 'app.asar') -Destination $asarPath -Force
  if ($hasOrigDist) {
    if (Test-Path -LiteralPath $origDist) { Remove-Item -LiteralPath $origDist -Recurse -Force }
    Copy-Item -LiteralPath (Join-Path $backupDir 'desktop-dist') -Destination $origDist -Recurse -Force
  }
  Write-Host '已回滚到官方原版。' -ForegroundColor Yellow
  exit 7
}
Write-Host '[4/5] 插件文件覆盖完成，校验通过'
Write-Host ''
Write-Host '[5/5] 安装成功！' -ForegroundColor Green
Write-Host '  请重新打开 Kimi Code，在任意会话的输入框底部工具栏应能看到：' -ForegroundColor Green
Write-Host '    「✨ 智能」  「● 自动」  「优化」 三个按钮。' -ForegroundColor Green
Write-Host '  使用：写一句 >=8 个字的需求后停手 30 秒，自动优化并回填输入框（不会自动发送）。' -ForegroundColor Green
Write-Host '  还原官方版：运行 RESTORE-OFFICIAL.bat 即可。' -ForegroundColor Green
exit 0
