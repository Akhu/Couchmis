# Run inside an x64 Visual Studio developer shell with Qt 6 on PATH.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
Set-Location "$PSScriptRoot/.."
$root = (Get-Location).Path
$build = "$root/build/windows"
$out = "$build/Couchmis"
New-Item -ItemType Directory -Force $build | Out-Null
if (Test-Path $out) { throw "Use a fresh output directory: $out" }
$archive = "$build/Windows-x64.zip"
curl.exe -fsSL --retry 3 https://github.com/moonlight-stream/moonlight-qt-deps/releases/download/v3/Windows-x64.zip -o $archive
if ((Get-FileHash $archive).Hash -ne '973ab1fcf6785e5a654783ca6025ac6280845beec1f61c50bfc03a2cd939a338') {
    throw 'Unexpected Moonlight dependency checksum'
}
Expand-Archive $archive "$root/libs/windows" -Force
Set-Location $build
$env:CL = '/MP /utf-8'
qmake -r "$root/vibemis.pro" CONFIG+=release
nmake /NOLOGO release
New-Item -ItemType Directory $out | Out-Null
Copy-Item app/release/Couchmis.exe, AntiHooking/release/AntiHooking.dll, "$root/libs/windows/lib/x64/*.dll" $out
windeployqt --release --compiler-runtime --qmldir "$root/app/gui" "$out/Couchmis.exe"
Copy-Item "$env:VCToolsRedistDir/x64/Microsoft.VC143.CRT/*.dll" $out -Force
Copy-Item "$root/LICENSE" $out
Set-Location $out
$env:PATH = "$env:SystemRoot/system32;$env:SystemRoot"
$test = Start-Process ./Couchmis.exe -ArgumentList 'selftest' -PassThru -NoNewWindow
if (!$test.WaitForExit(60000)) { $test.Kill(); throw 'Launcher selftest timed out' }
if ($test.ExitCode -ne 0) { throw "Launcher selftest failed: $($test.ExitCode)" }
