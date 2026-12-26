param(
  [string]$ExePath = '',
  [int]$DebugPort = 19277,
  [int]$IdleSeconds = 30,
  [ValidateSet('smart','append','rewrite')]
  [string]$Mode = 'smart',
  [switch]$RestartExisting,
  [switch]$NoLaunch,
  [switch]$Once,
  [int]$MaxRunMinutes = 0,
  [string]$ExtraArgs = ''
)

# Kimi Code Prompt Optimizer - External Launcher (no official files modified)
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
try { [System.Environment]::SetEnvironmentVariable('ELECTRON_RUN_AS_NODE', $null, 'Process') } catch {}
try { [System.Environment]::SetEnvironmentVariable('NODE_OPTIONS', $null, 'Process') } catch {}

$ScriptDir = $PSScriptRoot
if ([string]::IsNullOrEmpty($ScriptDir)) { $ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
$InjectPath = Join-Path $ScriptDir 'inject.js'
$ConfigPath = Join-Path $ScriptDir 'config.json'
$StopFlagPath = Join-Path $ScriptDir 'stop.flag'
try { if ([System.IO.File]::Exists($StopFlagPath)) { [System.IO.File]::Delete($StopFlagPath) } } catch {}

function Write-Log([string]$msg, [string]$color = 'Gray') {
  $line = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $msg
  try { Write-Host $line -ForegroundColor $color } catch { Write-Host $line }
}

if (-not (Test-Path -LiteralPath $InjectPath)) {
  Write-Log "缺少文件 inject.js：$InjectPath" 'Red'
  exit 1
}
$InjectCode = Get-Content -LiteralPath $InjectPath -Raw -Encoding UTF8

# ---------------- Locate official Kimi Code.exe ----------------
function Save-SavedExePath([string]$path) {
  try {
    $obj = @{}
    if (Test-Path -LiteralPath $ConfigPath) {
      try { $old = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json; if ($old) { $obj = $old } } catch {}
    }
    $obj | Add-Member -NotePropertyName exePath -NotePropertyValue $path -Force
    ($obj | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath $ConfigPath -Encoding UTF8
  } catch {}
}

function Find-KimiExe {
  param([string]$ParamPath)

  if ($ParamPath -and (Test-Path -LiteralPath $ParamPath)) {
    return (Resolve-Path -LiteralPath $ParamPath).ProviderPath
  }
  if (Test-Path -LiteralPath $ConfigPath) {
    try {
      $cfg = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
      if ($cfg.exePath -and (Test-Path -LiteralPath $cfg.exePath)) {
        return (Resolve-Path -LiteralPath $cfg.exePath).ProviderPath
      }
    } catch {}
  }

  $candidates = New-Object System.Collections.Generic.List[string]
  $regRoots = @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall',
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall',
    'HKLM:\Software\WOW6432Node\Windows\CurrentVersion\Uninstall'
  )
  foreach ($root in $regRoots) {
    try {
      Get-ChildItem $root -ErrorAction SilentlyContinue | ForEach-Object {
        $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
        if ($p.DisplayName -and $p.DisplayName -like 'Kimi Code*') {
          if ($p.InstallLocation) { $candidates.Add((Join-Path $p.InstallLocation 'Kimi Code.exe')) }
          if ($p.DisplayIcon) {
            $ico = ($p.DisplayIcon -split ',')[0].Trim('"')
            if ($ico -like '*.exe') { $candidates.Add($ico) }
          }
          if ($p.UninstallString) {
            $un = $p.UninstallString.Trim('"') -replace '^.*?(?=[A-Za-z]:\\)', ''
            $unDir = Split-Path -Parent $un
            if ($unDir) { $candidates.Add((Join-Path $unDir 'Kimi Code.exe')) }
          }
        }
      }
    } catch {}
  }

  $progDirs = @($env:LOCALAPPDATA + '\Programs', $env:ProgramFiles, ${env:ProgramFiles(x86)}) | Where-Object { $_ }
  foreach ($pd in $progDirs) {
    $candidates.Add((Join-Path $pd 'Kimi Code\Kimi Code.exe'))
    try {
      Get-ChildItem -LiteralPath $pd -Directory -Filter '*kimi*' -ErrorAction SilentlyContinue | ForEach-Object {
        $candidates.Add((Join-Path $_.FullName 'Kimi Code.exe'))
      }
    } catch {}
  }

  foreach ($c in $candidates) {
    if ($c -and (Test-Path -LiteralPath $c)) {
      $rp = (Resolve-Path -LiteralPath $c).ProviderPath
      if ((Split-Path -Leaf $rp) -ieq 'Kimi Code.exe') { return $rp }
    }
  }

  try {
    $running = Get-Process -Name 'Kimi Code' -ErrorAction SilentlyContinue | Where-Object { $_.Path } | Select-Object -First 1
    if ($running -and (Test-Path -LiteralPath $running.Path)) { return $running.Path }
  } catch {}

  # Ask user once via file picker (never scan personal folders recursively).
  try {
    Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = '请选择官方 Kimi Code.exe（只需选择一次，之后会自动记住路径）'
    $dlg.Filter = 'Kimi Code.exe (Kimi Code.exe)|Kimi Code.exe|可执行文件 (*.exe)|*.exe'
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
      if (Test-Path -LiteralPath $dlg.FileName) {
        Save-SavedExePath $dlg.FileName
        return $dlg.FileName
      }
    }
  } catch {}

  return $null
}

# ---------------- CDP HTTP helpers ----------------
function Get-CdpTargets {
  try {
    $res = Invoke-RestMethod -Uri ("http://127.0.0.1:{0}/json/list" -f $DebugPort) -TimeoutSec 3 -Method Get
    return @($res)
  } catch {
    return @()
  }
}

function Get-MainPageTargets {
  $all = Get-CdpTargets
  $pages = @($all | Where-Object {
    $_.type -eq 'page' -and
    $_.url -notlike 'devtools://*' -and
    $_.url -notlike '*screenshot/index.html*' -and
    $_.url -notlike '*browser-overlay.html*'
  })
  $appPages = @($pages | Where-Object { $_.url -like '*kimi_desktop=1*' -or $_.url -like 'app://renderer/index.html*' })
  if ($appPages.Count -gt 0) { return $appPages }
  return @($pages | Where-Object { $_.url -like '*index.html*' })
}

# ---------------- CDP WebSocket helpers ----------------
function Connect-CdpWs([string]$wsUrl) {
  $ws = New-Object System.Net.WebSockets.ClientWebSocket
  $cts = New-Object System.Threading.CancellationTokenSource
  $cts.CancelAfter(8000)
  [void]$ws.ConnectAsync([Uri]$wsUrl, $cts.Token).GetAwaiter().GetResult()
  $cts.Dispose()
  return $ws
}

function Send-CdpMessage($ws, [int]$id, [string]$method, $paramsObj, [int]$timeoutSec = 10) {
  if ($ws.State -ne [System.Net.WebSockets.WebSocketState]::Open) { throw "WebSocket not open" }
  $payload = @{ id = $id; method = $method; params = $paramsObj } | ConvertTo-Json -Depth 30 -Compress
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($payload)
  $seg = [System.ArraySegment[byte]]::new($bytes)
  $ctsSend = New-Object System.Threading.CancellationTokenSource
  $ctsSend.CancelAfter(8000)
  [void]$ws.SendAsync($seg, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, $ctsSend.Token).GetAwaiter().GetResult()
  $ctsSend.Dispose()

  $ctsRecv = New-Object System.Threading.CancellationTokenSource
  $ctsRecv.CancelAfter($timeoutSec * 1000)
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  while ($sw.Elapsed.TotalSeconds -lt $timeoutSec) {
    $ms = New-Object System.IO.MemoryStream
    do {
      $buf = New-Object byte[] 262144
      $rseg = [System.ArraySegment[byte]]::new($buf)
      $res = $ws.ReceiveAsync($rseg, $ctsRecv.Token).GetAwaiter().GetResult()
      if ($res.MessageType -eq [System.Net.WebSockets.WebSocketMessageType]::Close) {
        $ms.Dispose()
        throw "WebSocket closed by peer"
      }
      $ms.Write($buf, 0, $res.Count)
    } while (-not $res.EndOfMessage)

    $text = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
    $ms.Dispose()
    try { $msg = $text | ConvertFrom-Json } catch { continue }
    if ($null -ne $msg.id -and [int]$msg.id -eq $id) {
      if ($msg.error) { throw ("CDP error: " + ($msg.error | ConvertTo-Json -Compress)) }
      return $msg
    }
  }
  throw "CDP response timeout for $method"
}

# ---------------- Process helpers ----------------
function Get-KimiMainProcesses {
  return @(Get-Process -Name 'Kimi Code' -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
}

function Get-AllKimiProcesses {
  return @(Get-Process -Name 'Kimi Code' -ErrorAction SilentlyContinue)
}

function Close-KimiGracefully {
  $mains = Get-KimiMainProcesses
  if ($mains.Count -eq 0) { return $true }
  foreach ($p in $mains) { try { [void]$p.CloseMainWindow() } catch {} }
  $deadline = (Get-Date).AddSeconds(10)
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 500
    if ((Get-AllKimiProcesses).Count -eq 0) { return $true }
  }
  return ((Get-AllKimiProcesses).Count -eq 0)
}

# ---------------- Main startup flow ----------------
Write-Log '=== Kimi Code 提示词优化器（外挂式 · 不修改官方文件） ===' 'Cyan'
Write-Log "官方文件保持原样，官方版本更新不受任何影响。按 Ctrl+C 或双击「停止插件守护.bat」可停止后台守护。"

$targets = Get-MainPageTargets
$needLaunch = ($targets.Count -eq 0)

if ($needLaunch -and $NoLaunch) {
  Write-Log "未在 127.0.0.1:$DebugPort 找到带调试端口的 Kimi Code（-NoLaunch 模式只挂载，不启动客户端）。" 'Yellow'
  exit 2
}

$launchedProc = $null
if ($needLaunch) {
  $exe = Find-KimiExe -ParamPath $ExePath
  if (-not $exe) {
    Write-Log '未找到官方 Kimi Code.exe（已取消路径选择）。可用参数 -ExePath "完整路径\Kimi Code.exe" 指定。' 'Red'
    exit 1
  }
  Save-SavedExePath $exe
  Write-Log "官方客户端路径：$exe"

  $anyKimi = Get-AllKimiProcesses
  if ($anyKimi.Count -gt 0) {
    $doRestart = $false
    if ($RestartExisting) {
      $doRestart = $true
    } else {
      Write-Host ''
      $ans = Read-Host '检测到 Kimi Code 正在运行（未开启插件调试端口）。需要关闭并重启一次才能挂载插件（不会修改官方文件）。现在重启？[Y/n]'
      if ($ans -eq '' -or $ans -match '^[Yy]') { $doRestart = $true }
    }
    if (-not $doRestart) {
      Write-Log '已取消重启。请先完全退出 Kimi Code，再重新运行本启动器。' 'Yellow'
      exit 0
    }
    Write-Log '正在优雅关闭当前 Kimi Code（通过正常关闭窗口方式，不强杀进程）…'
    if (-not (Close-KimiGracefully)) {
      Write-Log '优雅关闭超时（可能有后台任务正在运行或有确认弹窗未处理）。为保护你的任务，本启动器绝不强杀进程。' 'Red'
      Write-Log '本次已取消启动，官方客户端继续按原样运行。请手动完全退出 Kimi Code 后重新双击「启动提示词优化.bat」。' 'Yellow'
      exit 5
    }
  }

  Write-Log "启动官方 Kimi Code（仅附加 --remote-debugging-port=$DebugPort）…" 'Green'
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $exe
  $psi.Arguments = "--remote-debugging-port=$DebugPort --no-first-run"
  if (-not [string]::IsNullOrWhiteSpace($ExtraArgs)) { $psi.Arguments += ' ' + $ExtraArgs }
  $psi.WorkingDirectory = Split-Path -Parent $exe
  $psi.UseShellExecute = $false
  $launchedProc = [System.Diagnostics.Process]::Start($psi)
}

# ---------------- Injection payload ----------------
$bootObj = @{ idleSeconds = $IdleSeconds; defaultMode = $Mode }
$bootJson = $bootObj | ConvertTo-Json -Compress
$bootExpr = "window.__KPO_BOOT_CONFIG__ = $bootJson;`n" + $InjectCode

$clients = @{}
$nextId = 100

function Install-IntoTarget($t) {
  $ws = $null
  try {
    $ws = Connect-CdpWs $t.webSocketDebuggerUrl
    $script:nextId++
    [void](Send-CdpMessage $ws $script:nextId 'Page.enable' @{} 8)
    $script:nextId++
    [void](Send-CdpMessage $ws $script:nextId 'Runtime.enable' @{} 8)
    $script:nextId++
    $rNewDoc = Send-CdpMessage $ws $script:nextId 'Page.addScriptToEvaluateOnNewDocument' @{ source = $bootExpr } 15
    $script:nextId++
    $rEval = Send-CdpMessage $ws $script:nextId 'Runtime.evaluate' @{ expression = $bootExpr; returnByValue = $true } 20
    if ($rEval.result.exceptionDetails) {
      $desc = $rEval.result.exceptionDetails.exception.description
      Write-Log "注入返回异常（target $($t.id)）：$desc" 'Yellow'
    }
    $script:clients[$t.id] = @{ ws = $ws; target = $t; bootExpr = $bootExpr }
    $script:everInjected = $true
    Write-Log "已注入提示词优化到窗口：$($t.url.Substring(0, [Math]::Min(70, $t.url.Length)))" 'Green'
    return $true
  } catch {
    Write-Log "连接目标失败：$($_.Exception.Message)" 'Yellow'
    if ($ws -ne $null) { try { $ws.Dispose() } catch {} }
    return $false
  }
}

function Remove-Client([string]$id) {
  if ($script:clients.ContainsKey($id)) {
    try { $script:clients[$id].ws.Dispose() } catch {}
    $script:clients.Remove($id)
  }
}

$startTime = Get-Date
$missCount = 0
$script:everInjected = $false

while ($true) {
  if (Test-Path -LiteralPath $StopFlagPath) {
    Write-Log '收到停止信号（stop.flag），正在退出守护（不影响已打开的 Kimi Code）…'
    try { [System.IO.File]::Delete($StopFlagPath) } catch {}
    foreach ($k in @($script:clients.Keys)) { Remove-Client $k }
    exit 0
  }

  if ($MaxRunMinutes -gt 0 -and ((Get-Date) - $startTime).TotalMinutes -ge $MaxRunMinutes) {
    Write-Log "达到测试运行时长 $MaxRunMinutes 分钟，守护退出。" 'Yellow'
    foreach ($k in @($script:clients.Keys)) { Remove-Client $k }
    exit 0
  }

  $pages = Get-MainPageTargets
  if ($pages.Count -eq 0) {
    $missCount++
    if ($missCount % 12 -eq 1) {
      Write-Log "暂未找到可注入窗口（可能正在启动、重启或已关闭），持续等待中… 调试端口 $DebugPort" 'DarkGray'
    }
    if ($launchedProc -ne $null -and $launchedProc.HasExited -and $missCount -gt 20 -and $script:clients.Count -eq 0) {
      Write-Log ("由本启动器拉起的 Kimi Code 已退出（ExitCode=" + $launchedProc.ExitCode + "），守护随之干净退出。") 'Yellow'
      Write-Log '若刚才是官方自动更新重启（更新程序重启时不带调试参数），请重新双击「启动提示词优化.bat」即可。' 'Cyan'
      exit 0
    }
    if ($Once -and $missCount -gt 20) { exit 3 }
  } else {
    $missCount = 0
    $currentIds = @{}
    foreach ($t in $pages) {
      $currentIds[$t.id] = $true
      if (-not $script:clients.ContainsKey($t.id)) {
        [void](Install-IntoTarget $t)
      } else {
        $entry = $script:clients[$t.id]
        try {
          if ($entry.ws.State -ne [System.Net.WebSockets.WebSocketState]::Open) { throw 'ws closed' }
          $script:nextId++
          $chk = Send-CdpMessage $entry.ws $script:nextId 'Runtime.evaluate' @{ expression = '!!(window.__KPO_INSTANCE__ && document.querySelector(".kpo-bar"))'; returnByValue = $true } 5
          $present = $false
          if ($chk.result -and $chk.result.result) { $present = [bool]$chk.result.result.value }
          if (-not $present) {
            $script:nextId++
            [void](Send-CdpMessage $entry.ws $script:nextId 'Runtime.evaluate' @{ expression = $entry.bootExpr; returnByValue = $true } 20)
            Write-Log "检测到页面刷新或脚本丢失，已自动补注入：$($t.id)" 'Green'
          }
        } catch {
          Remove-Client $t.id
        }
      }
    }
    foreach ($k in @($script:clients.Keys)) {
      if (-not $currentIds.ContainsKey($k)) { Remove-Client $k }
    }
  }

  if ($Once -and $script:clients.Count -gt 0) {
    Write-Log '（-Once 模式）注入完成，守护退出；已注入的窗口功能仍然保留。' 'Cyan'
    foreach ($k in @($script:clients.Keys)) { Remove-Client $k }
    exit 0
  }

  Start-Sleep -Seconds 3
}
