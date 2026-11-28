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
Capture '08_windows_msi_build' { wix build helloworld.wxs -arch x64 -sice:ICE38 -sice:ICE64 -sice:ICE91 -o helloworld_chris_gharfine.msi; if ($LASTEXITCODE) {throw 'WiX build failed'}; Get-Item *.msi | Select Name,Length }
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
    $product = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' | Where-Object DisplayName -eq 'Hello World - Chris Gharfine'
    if (!$product) {throw 'Installed Apps registration missing'}
    $product | Select DisplayName,DisplayVersion,Publisher,UninstallString | Format-List
}
Copy-Item $msi submission/
