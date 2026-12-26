# 自动启动或恢复 Ego Lite 浏览器桌面窗口
# 用途：自动上传开工前运行；若窗口未打开则经由 explorer.exe 脱离终端 Job Object 自动启动，避免命令结束后窗口被连带关闭。
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\启动EgoLite.ps1"

param(
    [string]$EgoExe = '',
    [int]$TimeoutSec = 15
)

$ErrorActionPreference = 'Continue'

function Resolve-EgoExe([string]$explicitPath) {
    $cands = @(
        $explicitPath,
        'C:\Program Files\Citro Labs\ego lite\Application\ego.exe',
        (Join-Path $env:LOCALAPPDATA 'Citro Labs\ego lite\Application\ego.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\ego lite\ego.exe')
    )
    foreach ($c in $cands) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    return ''
}

$win = @(Get-Process -Name ego -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
if ($win.Count -gt 0) {
    Write-Output ("PASS: Ego Lite 桌面窗口已打开（PID {0}，标题「{1}」）" -f $win[0].Id, $win[0].MainWindowTitle)
    exit 0
}

$exe = Resolve-EgoExe $EgoExe
if (-not $exe) {
    Write-Output 'BLOCKED: 未找到 Ego Lite 安装路径 (ego.exe)'
    exit 1
}

Start-Process -FilePath 'explorer.exe' -ArgumentList ('"{0}"' -f $exe)
$sw = [System.Diagnostics.Stopwatch]::StartNew()
while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
    $win = @(Get-Process -Name ego -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
    if ($win.Count -gt 0) { break }
    Start-Sleep -Milliseconds 500
}

if ($win.Count -gt 0) {
    Write-Output ("PASS: 已自动启动 Ego Lite 桌面窗口（{0:N1}s，PID {1}，标题「{2}」）" -f $sw.Elapsed.TotalSeconds, $win[0].Id, $win[0].MainWindowTitle)
    exit 0
} else {
    Write-Output ("BLOCKED: 已尝试启动 {0}，但 {1}s 内未检测到可见窗口" -f $exe, $TimeoutSec)
    exit 1
}
