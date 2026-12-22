param([switch]$Test)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (!(Test-Path $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
New-Item -ItemType Directory -Force -Path build | Out-Null
$options = @('/nologo', '/optimize+', '/codepage:65001', '/platform:anycpu',
    '/win32manifest:app.manifest', '/win32icon:SecondPay.ico', '/resource:sky.png,sky.png',
    '/r:System.dll', '/r:System.Core.dll', '/r:System.Drawing.dll', '/r:System.Windows.Forms.dll',
    '/r:System.Xml.dll', 'Engine.cs', 'Main.cs', 'Widget.cs', 'Settings.cs')
& $csc /target:winexe /out:build\SecondPay.exe @options
if ($LASTEXITCODE) { throw 'Compile failed' }
if ($Test) {
    & $csc /target:exe /define:TEST /out:build\Tests.exe @options Tests.cs
    if ($LASTEXITCODE) { throw 'Test compile failed' }
    & .\build\Tests.exe
    if ($LASTEXITCODE) { throw 'Tests failed' }
    $app = Start-Process .\build\SecondPay.exe -PassThru
    try {
        if (!$app.WaitForInputIdle(15000)) { throw 'Startup timed out' }
        Start-Sleep -Seconds 2
        $app.Refresh()
        if ($app.HasExited -or !$app.Responding) { throw 'Widget is not responding' }
        Write-Host "PASS release executable startup"
    } finally {
        if (!$app.HasExited) { Stop-Process -Id $app.Id }
    }
}
Compress-Archive -Path build\SecondPay.exe, ..\LICENSE -DestinationPath build\SecondPay-Windows.zip -Force
Get-FileHash build\SecondPay-Windows.zip -Algorithm SHA256 | Format-List
