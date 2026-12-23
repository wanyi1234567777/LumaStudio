param([string]$Compiler='makensis.exe',[switch]$InstallTest)
. "$PSScriptRoot/environment.ps1"
$run="build/stage8/release-$(Get-Date -Format yyyyMMdd-HHmmss-fff)"
cmake --preset Release -B "$run/bin"
if($LASTEXITCODE){throw 'Configure failed'}
cmake --build "$run/bin" --parallel 4
if($LASTEXITCODE){throw 'Build failed'}
ctest --test-dir "$run/bin" --output-on-failure
if($LASTEXITCODE){throw 'Tests failed'}
& "$PSScriptRoot/deploy.ps1" -Binary "$run/bin" -Destination "$run/deploy/LumaStudio"
& "$PSScriptRoot/package.ps1" -Deploy "$run/deploy/LumaStudio" -Output "$run/dist" -Compiler $Compiler
& "$PSScriptRoot/verify-release.ps1" -Output "$run/dist" -Install:$InstallTest
"Artifacts in $run/dist"
