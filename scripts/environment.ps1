$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$QtRoot = $env:QTDIR
$CvRoot = $env:LUMA_OPENCV
if (Test-Path "$PSScriptRoot\local.ps1") { . "$PSScriptRoot\local.ps1" }
if (!(Test-Path "$QtRoot\bin\qsb.exe")) {
    throw 'Configure QtRoot and CvRoot in scripts/local.ps1. See docs/BuildGuide.md.'
}
$vswhere = "$([Environment]::GetFolderPath('ProgramFilesX86'))\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'MSVC x64 is missing' }
$devCmd = "$vs\Common7\Tools\VsDevCmd.bat"
# Import only into the current PowerShell process.
& cmd.exe /d /c "call `"$devCmd`" -no_logo -arch=x64 -host_arch=x64 >nul && set" | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process') }
}
if ($LASTEXITCODE) { throw 'VsDevCmd failed' }
$env:QTDIR = $QtRoot
$env:OpenCV_DIR = "$CvRoot\lib"
$env:Path = "$QtRoot\bin;$CvRoot\bin;$env:Path"
$env:QT_PLUGIN_PATH = "$QtRoot\plugins"
$env:QML_IMPORT_PATH = "$QtRoot\qml"
$env:QML2_IMPORT_PATH = "$QtRoot\qml"
$env:VSLANG = '1033'
Set-Location -LiteralPath $Root

if ($BuildAlias) { 
    if ((Get-Item -LiteralPath $BuildAlias).Target -ne $Root) { throw "Invalid build junction" }
    $Root = $BuildAlias
    Set-Location -LiteralPath $Root
}
