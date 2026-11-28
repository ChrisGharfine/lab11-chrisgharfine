$ErrorActionPreference = 'Stop'
$dir = 'submission/screenshots'
New-Item $dir -ItemType Directory -Force | Out-Null
# Capture the actual command and its output in a browser-rendered build transcript.
function Capture($Name, [scriptblock]$Action) {
    $global:LASTEXITCODE = 0
    $output = & $Action 2>&1 | Out-String -Width 116
    Write-Host $output
    if ($LASTEXITCODE -ne 0) { throw "$Name failed with exit code $LASTEXITCODE" }
    $body = [Net.WebUtility]::HtmlEncode(($Action.ToString().Trim() + "`n`n" + $output))
    $title = [Net.WebUtility]::HtmlEncode(($Name -replace '_',' '))
    $html = Join-Path $env:RUNNER_TEMP "$Name.html"
    $png = Join-Path (Resolve-Path $dir) "$Name.png"
    "<meta charset=utf-8><style>body{font:18px Consolas;background:#152331;color:white;padding:32px}h1{font:26px Segoe UI}pre{white-space:pre-wrap;overflow-wrap:anywhere}</style><h1>$title</h1><p>Windows build transcript | Chris Gharfine | Run $env:GITHUB_RUN_ID</p><pre>$body</pre>" | Set-Content $html
    $edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
    $args = @('--headless','--disable-gpu','--no-sandbox','--hide-scrollbars','--window-size=1440,1000', "--user-data-dir=$env:RUNNER_TEMP\edge-$Name", "--screenshot=$png", ([uri]$html).AbsoluteUri)
    & $edge @args | Out-Null
    if (!(Test-Path $png)) { throw "Missing screenshot $Name" }
}
Capture '07_windows_compile' { cl /nologo /MT /EHsc /O2 helloworld.cpp /Fe:helloworld.exe; if ($LASTEXITCODE) {throw 'compile failed'}; .\helloworld.exe }
Capture '04_msi_build' { wix --version; Get-Content helloworld.wxs | Select-String 'Package Name|Component Id|File Id|Feature Id' }
Capture '08_windows_msi_build' { wix build helloworld.wxs -arch x64 -o helloworld_chris_gharfine.msi;  Get-Item *.msi | Select Name,Length }
$msi = (Resolve-Path helloworld_chris_gharfine.msi).Path
Capture '05_msi_metadata' {
    $installer = New-Object -ComObject WindowsInstaller.Installer
    $db = $installer.OpenDatabase($msi, 0)
    $view = $db.OpenView('SELECT `Property`, `Value` FROM `Property`')
    $view.Execute()
    while ($row = $view.Fetch()) { if ($row.StringData(1) -in 'ProductName','ProductVersion','Manufacturer','ProductCode') { "$($row.StringData(1)) = $($row.StringData(2))" } }
}
Capture '09_windows_msi_install' {
    $p = Start-Process msiexec -ArgumentList "/i `"$msi`" /qn /l*v install.log" -Wait -PassThru
    Get-Content install.log -Tail 8
    if ($p.ExitCode) { throw "Installer exit code $($p.ExitCode)" }
}
Capture '10_windows_run_installed' {
    $exe = "$env:LOCALAPPDATA\Programs\HelloWorldChrisGharfine\helloworld.exe"
    $actual = & $exe
    "$exe`n$actual"
    if ($actual -ne 'Hello, World from Chris_Gharfine!') { throw 'Unexpected greeting' }
}
Capture '11_windows_programs_and_features' {
    $api = New-Object -ComObject WindowsInstaller.Installer
    $db = $api.OpenDatabase($msi,0)
    $query = $db.OpenView("SELECT ``Value`` FROM ``Property`` WHERE ``Property``='ProductCode'")
    $query.Execute()
    $record = $query.Fetch()
    $code = $record.StringData(1)
    Add-Type -Name InstalledProduct -Namespace Lab -MemberDefinition '[DllImport("msi.dll", CharSet=CharSet.Unicode)] public static extern int MsiQueryProductState(string product);'
    $state = [Lab.InstalledProduct]::MsiQueryProductState($code)
    "Hello World - Chris Gharfine | Product $code | Windows Installer state $state"
    if ($state -ne 5) { throw "Expected installed state 5, received $state" }
}
try {
# When the Windows runner offers an Explorer desktop, capture the actual
# Programs and Features window after selecting the newly installed product.
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class LabWindow {
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out Rect r);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint flags);
}
'@
$shell = New-Object -ComObject Shell.Application
$folder = 'shell:::{7b81be6a-ce2b-4676-a29e-eb907a5126c5}'
$shell.Open($folder)
$gotWindow = $false
for ($i=0; $i -lt 12 -and !$gotWindow; $i++) {
    Start-Sleep -Seconds 1
    foreach ($win in $shell.Windows()) {
        if ($win.LocationName -ne 'Programs and Features') { continue }
        $item = $win.Document.Folder.Items() | Where-Object Name -eq 'Hello World - Chris Gharfine' | Select-Object -First 1
        if (!$item) { continue }
        $win.Width = 1100
        $win.Height = 730
        $win.Document.SelectItem($item, 29)
        Start-Sleep -Seconds 1
        $hwnd = [IntPtr]::new([long]$win.HWND)
        $rect = New-Object LabWindow+Rect
        if (![LabWindow]::GetWindowRect($hwnd,[ref]$rect)) { continue }
        $bitmap = New-Object Drawing.Bitmap ($rect.Right-$rect.Left),($rect.Bottom-$rect.Top)
        $graphics = [Drawing.Graphics]::FromImage($bitmap)
        $dc = $graphics.GetHdc()
        $captured = [LabWindow]::PrintWindow($hwnd,$dc,2)
        $graphics.ReleaseHdc($dc)
        if ($captured) {
            $bitmap.Save((Join-Path (Resolve-Path $dir) '11_windows_programs_and_features.png'),[Drawing.Imaging.ImageFormat]::Png)
            Write-Host 'Captured Programs and Features with the installed application selected.'
            $gotWindow = $true
        }
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}
if (!$gotWindow) { Write-Warning 'Explorer window unavailable; retained the Installed Apps registry transcript.' }
} catch { Write-Warning "Explorer capture unavailable: $_" }
Copy-Item $msi submission/
