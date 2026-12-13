# Shared helpers for the step scripts
$ProjectDir  = Split-Path -Parent $PSScriptRoot
$EvidenceDir = Join-Path $ProjectDir 'evidence'
$LogDir      = Join-Path $PSScriptRoot 'logs'
New-Item -ItemType Directory -Force -Path $EvidenceDir, $LogDir | Out-Null

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace Win32 -Name Dpi -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();'
[Win32.Dpi]::SetProcessDPIAware() | Out-Null

function Save-Shot([string]$name) {
    # Saves a screenshot of the whole screen to evidence\<name>.png
    Start-Sleep -Milliseconds 800
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $path = Join-Path $EvidenceDir "$name.png"
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "   [screenshot saved: evidence\$name.png]" -ForegroundColor DarkGray
}

function Title([string]$t) { Write-Host ""; Write-Host "=== $t ===" -ForegroundColor Cyan }
