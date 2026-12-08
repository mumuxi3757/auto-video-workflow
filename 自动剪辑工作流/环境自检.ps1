# 自动剪辑开工环境自检
# 用途：Agent 每期开工第一件事运行；任何必需项不通过就停下并告知用户怎么做。
# 用法（Windows PowerShell 5.1 或 PowerShell 7 均可）：
#   powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\环境自检.ps1"
#   powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\环境自检.ps1" -Path "E:\...\4第二天"
#   powershell -NoProfile -ExecutionPolicy Bypass -File "E:\自动剪辑\工具\环境自检.ps1" -Restore
# 退出码：0 全部通过；1 存在阻塞项（需用户处理后再继续）

param(
    [string]$Path = '',
    [switch]$Restore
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

# ---------- 1. ChatCut 桌面窗口 ----------
$chatcutProcs = @(Get-Process -Name ChatCut -ErrorAction SilentlyContinue)
$visibleWin = @($chatcutProcs | Where-Object { $_.MainWindowHandle -ne 0 })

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

if ($visibleWin.Count -gt 0) {
    Add-Result 'ChatCut 桌面窗口' 'PASS' ("PID {0} 窗口「{1}」" -f $visibleWin[0].Id, $visibleWin[0].MainWindowTitle)
}
elseif ($chatcutProcs.Count -gt 0) {
    $pids = @($chatcutProcs.Id)
    $candidates = New-Object System.Collections.ArrayList
    $cb = [CCWin+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 512
        [void][CCWin]::GetWindowText($h, $sb, 512)
        $t = $sb.ToString()
        $pid2 = 0
        [void][CCWin]::GetWindowThreadProcessId($h, [ref]$pid2)
        if ($t -like 'ChatCut*' -and ($pids -contains $pid2)) {
            [void]$candidates.Add([pscustomobject]@{ Handle = $h; Title = $t; PID = $pid2 })
        }
        return $true
    }
    [void][CCWin]::EnumWindows($cb, [IntPtr]::Zero)

    if ($candidates.Count -gt 0 -and $Restore) {
        foreach ($c in $candidates) {
            [void][CCWin]::ShowWindow($c.Handle, 9)
            Start-Sleep -Milliseconds 300
            [void][CCWin]::SetWindowPos($c.Handle, [IntPtr]::Zero, 80, 60, 1500, 950, 0x0040)
            Start-Sleep -Milliseconds 300
            [void][CCWin]::SetForegroundWindow($c.Handle)
        }
        $visibleWin = @(Get-Process -Name ChatCut -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
        if ($visibleWin.Count -gt 0) {
            Add-Result 'ChatCut 桌面窗口' 'PASS' ("窗口已恢复并置顶，PID {0}" -f $visibleWin[0].Id)
        }
        else {
            Add-Result 'ChatCut 桌面窗口' 'BLOCKED' '窗口存在但无法恢复；请用户手动双击桌面 ChatCut 图标'
        }
    }
    elseif ($candidates.Count -gt 0) {
        Add-Result 'ChatCut 桌面窗口' 'BLOCKED' '窗口存在但被隐藏或移到屏幕外；加 -Restore 重跑，或请用户手动打开窗口'
    }
    else {
        Add-Result 'ChatCut 桌面窗口' 'BLOCKED' ("只有 headless 引擎在运行（PID {0}，命令行含 out/main/mcp/server.js）。GUI 与 headless 共用单实例锁不能共存：请用户结束 ChatCut 进程后手动打开桌面版" -f ($pids -join ','))
    }
}
else {
    Add-Result 'ChatCut 桌面窗口' 'BLOCKED' 'ChatCut 未运行；请用户先打开 ChatCut 桌面版，再让 Agent 开工'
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
