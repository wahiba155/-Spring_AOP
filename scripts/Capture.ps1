# Capture du vrai bureau Windows : aucun dessin ni reconstitution de sortie.
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
if (-not ('ConsoleNative' -as [type])) {
    Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class ConsoleNative {
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hwnd, int command);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int w, int h, uint flags);
    [DllImport("dwmapi.dll")] public static extern int DwmFlush();
    [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);
    [DllImport("user32.dll")] public static extern bool RedrawWindow(IntPtr hwnd, IntPtr rect, IntPtr region, uint flags);
}
'@
}

$console = [ConsoleNative]::GetConsoleWindow()
if ($console -ne [IntPtr]::Zero) {
    $sansAnimation = 1
    $null = [ConsoleNative]::DwmSetWindowAttribute($console, 3, [ref]$sansAnimation, 4)
    $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $null = [ConsoleNative]::SetWindowPos($console, [IntPtr](-1), 0, 0, $bounds.Width, $bounds.Height, 0x0040)
    $host.UI.RawUI.WindowTitle = 'TP AOP - executions reelles'
    $null = [ConsoleNative]::ShowWindow($console, 3)
    $taille = $host.UI.RawUI.BufferSize
    $taille.Width = $host.UI.RawUI.WindowSize.Width
    $host.UI.RawUI.BufferSize = $taille
}

function Capturer($Projet, $Nom) {
    $fenetre = [ConsoleNative]::GetConsoleWindow()
    if ($fenetre -eq [IntPtr]::Zero) { throw 'Pas de console Windows visible : conserver les sorties .txt.' }
    $ecran = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $null = [ConsoleNative]::SetForegroundWindow($fenetre)
    $null = [ConsoleNative]::RedrawWindow($fenetre, [IntPtr]::Zero, [IntPtr]::Zero, 0x0185)
    $null = [ConsoleNative]::DwmFlush()
    $bitmap = New-Object System.Drawing.Bitmap $ecran.Width, $ecran.Height
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.CopyFromScreen($ecran.Location, [System.Drawing.Point]::Empty, $ecran.Size)
        $chemin = Join-Path (Split-Path $PSScriptRoot -Parent) "screenshots/$Projet/$Nom.png"
        $bitmap.Save($chemin, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}
