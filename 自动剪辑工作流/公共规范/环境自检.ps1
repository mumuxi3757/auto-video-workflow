# 自动剪辑开工环境自检
# 用途：Agent 每期开工第一件事运行；默认自动恢复隐藏窗口或自动启动 ChatCut 桌面版，仅在自动修复仍失败时阻塞。
# 用法（Windows PowerShell 5.1 或 PowerShell 7 均可）：
#   powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\环境自检.ps1"
#   powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\环境自检.ps1" -Path "E:\...\4第二天"
#   powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\环境自检.ps1" -Restore
#   powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\环境自检.ps1" -NoAutoLaunch
# 退出码：0 全部通过；1 存在阻塞项（需用户处理后再继续）

param(
    [string]$Path = '',
    [switch]$Restore,
    [switch]$NoAutoLaunch,
    [string]$ChatCutExe = '',
    [int]$LaunchTimeoutSec = 20
)

$ErrorActionPreference = 'Continue'
$results = New-Object System.Collections.ArrayList

function Add-Result([string]$name, [string]$status, [string]$detail) {
    [void]$results.Add([pscustomobject]@{ Name = $name; Status = $status; Detail = $detail })
}

function Show-Results {
    $results | Format-Table @{L='Check';E={$_.Name}}, @{L='Status';E={$_.Status}}, @{L='Detail';E={$_.Detail}} -AutoSize -Wrap |
        Out-String -Width 200 | Write-Output
}

function Resolve-ChatCutExe([string]$explicitPath) {
    $candidates = New-Object System.Collections.ArrayList
    if ($explicitPath) { [void]$candidates.Add($explicitPath) }
    if ($env:CHATCUT_MCP_DESKTOP_EXE_PATH) { [void]$candidates.Add($env:CHATCUT_MCP_DESKTOP_EXE_PATH) }
    [void]$candidates.Add('D:\ChatCut\ChatCut.exe')
    if ($env:LOCALAPPDATA) { [void]$candidates.Add((Join-Path $env:LOCALAPPDATA 'Programs\ChatCut\ChatCut.exe')) }
    if ($env:ProgramFiles) { [void]$candidates.Add((Join-Path $env:ProgramFiles 'ChatCut\ChatCut.exe')) }

    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    return ''
}

Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public class CCWin {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
'@

function Find-HiddenChatCutWindows([int[]]$pids) {
    $found = New-Object System.Collections.ArrayList
    if (-not $pids -or $pids.Count -eq 0) { return $found }
    $cb = [CCWin+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 512
        [void][CCWin]::GetWindowText($h, $sb, 512)
        $t = $sb.ToString()
        $pid2 = 0
        [void][CCWin]::GetWindowThreadProcessId($h, [ref]$pid2)
        if ($t -like 'ChatCut*' -and ($pids -contains $pid2)) {
            [void]$found.Add([pscustomobject]@{ Handle = $h; Title = $t; PID = $pid2 })
        }
        return $true
    }
    [void][CCWin]::EnumWindows($cb, [IntPtr]::Zero)
    return $found
}

function Restore-ChatCutWindows($windows) {
    foreach ($c in $windows) {
        [void][CCWin]::ShowWindow($c.Handle, 9)
        Start-Sleep -Milliseconds 300
        [void][CCWin]::SetWindowPos($c.Handle, [IntPtr]::Zero, 80, 60, 1500, 950, 0x0040)
        Start-Sleep -Milliseconds 300
        [void][CCWin]::SetForegroundWindow($c.Handle)
    }
    return @(Get-Process -Name ChatCut -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
}

# ---------- 1. ChatCut 桌面窗口 ----------
$chatcutProcs = @(Get-Process -Name ChatCut -ErrorAction SilentlyContinue)
$visibleWin = @($chatcutProcs | Where-Object { $_.MainWindowHandle -ne 0 })

if ($visibleWin.Count -gt 0) {
    Add-Result 'ChatCut 桌面窗口' 'PASS' ("PID {0} 窗口「{1}」" -f $visibleWin[0].Id, $visibleWin[0].MainWindowTitle)
}
else {
    $restored = $false
    if ($chatcutProcs.Count -gt 0) {
        $candidates = Find-HiddenChatCutWindows @($chatcutProcs.Id)
        if ($candidates.Count -gt 0) {
            $visibleWin = Restore-ChatCutWindows $candidates
            if ($visibleWin.Count -gt 0) {
                Add-Result 'ChatCut 桌面窗口' 'PASS' ("已自动恢复并置顶，PID {0} 窗口「{1}」" -f $visibleWin[0].Id, $visibleWin[0].MainWindowTitle)
                $restored = $true
            }
        }
    }

    if (-not $restored) {
        if (-not $NoAutoLaunch) {
            $exePath = Resolve-ChatCutExe $ChatCutExe
            if ($exePath) {
                # 经由 explorer.exe 启动，脱离当前终端 Job Object，避免命令结束后窗口被连带关闭；
                # 不结束后台 ELECTRON_RUN_AS_NODE=1 的 MCP 桥接进程，确保当前会话 MCP 连接不中断。
                Start-Process -FilePath 'explorer.exe' -ArgumentList ('"{0}"' -f $exePath)
                $sw = [System.Diagnostics.Stopwatch]::StartNew()
                while ($sw.Elapsed.TotalSeconds -lt $LaunchTimeoutSec) {
                    $visibleWin = @(Get-Process -Name ChatCut -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
                    if ($visibleWin.Count -gt 0) { break }
                    Start-Sleep -Milliseconds 500
                }
                if ($visibleWin.Count -eq 0) {
                    $procsNow = @(Get-Process -Name ChatCut -ErrorAction SilentlyContinue)
                    $hiddenNow = Find-HiddenChatCutWindows @($procsNow.Id)
                    if ($hiddenNow.Count -gt 0) {
                        $visibleWin = Restore-ChatCutWindows $hiddenNow
                    }
                }
                if ($visibleWin.Count -gt 0) {
                    [void][CCWin]::SetForegroundWindow($visibleWin[0].MainWindowHandle)
                    Add-Result 'ChatCut 桌面窗口' 'PASS' ("已自动启动桌面版（{0:N1}s），PID {1} 窗口「{2}」" -f $sw.Elapsed.TotalSeconds, $visibleWin[0].Id, $visibleWin[0].MainWindowTitle)
                }
                else {
                    $pids = @((Get-Process -Name ChatCut -ErrorAction SilentlyContinue).Id)
                    Add-Result 'ChatCut 桌面窗口' 'BLOCKED' ("已尝试自动启动 {0}，但等待 {1}s 后仍未出现可见主窗口（当前进程 PID: {2}）；请检查是否存在单实例锁冲突或手动双击打开桌面版" -f $exePath, $LaunchTimeoutSec, ($pids -join ','))
                }
            }
            else {
                Add-Result 'ChatCut 桌面窗口' 'BLOCKED' '未找到 ChatCut.exe 安装路径，无法自动启动；请传入 -ChatCutExe 或手动打开桌面版'
            }
        }
        else {
            if ($chatcutProcs.Count -gt 0) {
                $pids = @($chatcutProcs.Id)
                Add-Result 'ChatCut 桌面窗口' 'BLOCKED' ("无可见桌面窗口（当前仅后台进程 PID {0}，已指定 -NoAutoLaunch）；去掉 -NoAutoLaunch 可自动拉起桌面版" -f ($pids -join ','))
            }
            else {
                Add-Result 'ChatCut 桌面窗口' 'BLOCKED' 'ChatCut 未运行（已指定 -NoAutoLaunch）；去掉 -NoAutoLaunch 可自动拉起桌面版'
            }
        }
    }
}

# ---------- 2. ffmpeg / ffprobe ----------
foreach ($tool in @('ffmpeg', 'ffprobe')) {
    $cmd = Get-Command $tool -ErrorAction SilentlyContinue
    if ($cmd) {
        $ver = (& $cmd.Source -version 2>$null | Select-Object -First 1)
        Add-Result $tool 'PASS' ("{0} | {1}" -f $cmd.Source, $ver)
    }
    else {
        Add-Result $tool 'BLOCKED' '未在 PATH 找到；无法测量响度或读取素材参数'
    }
}

# ---------- 3. 本期项目目录 ----------
if ($Path) {
    if (Test-Path -LiteralPath $Path) {
        $inDir = Join-Path $Path '导入'
        $outDir = Join-Path $Path '导出'
        $outState = 'missing'
        if (Test-Path -LiteralPath $outDir) { $outState = 'exists' }
        $media = @()
        if (Test-Path -LiteralPath $inDir) {
            $media = @(Get-ChildItem -LiteralPath $inDir -File -ErrorAction SilentlyContinue)
        }
        $totalMb = 0
        if ($media.Count -gt 0) { $totalMb = ($media | Measure-Object -Property Length -Sum).Sum / 1MB }
        Add-Result 'Project folder' 'PASS' ("{0}; import files={1}; export dir={2}" -f $Path, $media.Count, $outState)
        if ($media.Count -eq 0) {
            Add-Result 'Source media' 'BLOCKED' '导入目录为空'
        }
        else {
            Add-Result 'Source media' 'PASS' ("{0} 个文件，合计 {1:N1} MB" -f $media.Count, $totalMb)
        }
    }
    else {
        Add-Result 'Project folder' 'BLOCKED' ("路径不存在: $Path")
    }
}

# ---------- 汇总 ----------
Write-Output ''
Write-Output '==== 自动剪辑开工自检 / Pre-flight check ===='
Show-Results

$blocked = @($results | Where-Object { $_.Status -eq 'BLOCKED' })
if ($blocked.Count -eq 0) {
    Write-Output '结论：通过，可以开始剪辑。'
    exit 0
}
else {
    Write-Output ('结论：阻塞 {0} 项。停止剪辑，先按说明让用户处理，不要绕路开工：' -f $blocked.Count)
    foreach ($b in $blocked) { Write-Output (" - {0}: {1}" -f $b.Name, $b.Detail) }
    exit 1
}
