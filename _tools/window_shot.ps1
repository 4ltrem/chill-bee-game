# Screenshot one running window (default: the Windows build, ChillBeeGame.exe) for play-test notes.
#   pwsh -File _tools/window_shot.ps1 [-Process ChillBeeGame] [-Out game/reports/playtest-0.3.2/shot.png]
# Brings the window forward, then copies its screen rectangle (PrintWindow returns black for GL windows).
param(
    [string]$Process = "ChillBeeGame",
    [string]$Out = ""
)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class WinShot {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
"@
[WinShot]::SetProcessDPIAware() | Out-Null
$p = Get-Process -Name $Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Error "no window for process '$Process'"; exit 1 }
$h = $p.MainWindowHandle
[WinShot]::ShowWindow($h, 9) | Out-Null
[WinShot]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 400
$r = New-Object WinShot+RECT
[WinShot]::GetWindowRect($h, [ref]$r) | Out-Null
$w = $r.R - $r.L; $hgt = $r.B - $r.T
if ($w -le 0 -or $hgt -le 0) { Write-Error "window has no size (minimised?)"; exit 1 }
if (-not $Out) {
    $dir = Join-Path (Split-Path $PSScriptRoot -Parent) "game/reports/playtest-0.3.2"
    New-Item -ItemType Directory -Force $dir | Out-Null
    $Out = Join-Path $dir ("shot-" + (Get-Date -Format "HHmmss") + ".png")
}
$bmp = New-Object System.Drawing.Bitmap $w, $hgt
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($r.L, $r.T, 0, 0, $bmp.Size)
$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Output "saved $Out (${w}x${hgt})"
