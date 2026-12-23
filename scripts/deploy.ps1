param([string]$Binary='build/stage8/Release',[string]$Destination='build/stage8/deploy/LumaStudio')
. "$PSScriptRoot/environment.ps1"
if(Test-Path $Destination){throw 'Choose a fresh deployment directory'}
$out=(New-Item -ItemType Directory $Destination).FullName
Copy-Item "$Binary/LumaStudio.exe" $out
& "$QtRoot/bin/windeployqt.exe" --release --qmldir "$Root/qml/studio" --skip-plugin-types qmltooling,generic,networkinformation,tls --no-compiler-runtime --no-opengl-sw --no-system-d3d-compiler --no-system-dxc-compiler --no-translations "$out/LumaStudio.exe"
if($LASTEXITCODE){throw 'windeployqt failed'}
Copy-Item "$CvRoot/bin/opencv_world4120.dll" $out
$crt=Get-Item "$env:VCToolsRedistDir/x64/Microsoft.VC*.CRT"
if(@($crt).Count -ne 1){throw 'MSVC CRT missing or ambiguous'}
Copy-Item "$crt/*.dll" $out
Copy-Item LICENSE,THIRD_PARTY_NOTICES.md,docs/QuickStart.md,licenses,examples $out -Recurse
foreach($file in 'Qt6Core.dll','Qt6Quick.dll','Qt6Qml.dll','Qt6Gui.dll','Qt6QuickControls2.dll','platforms/qwindows.dll','imageformats/qjpeg.dll','imageformats/qsvg.dll','qml/QtQuick/qmldir','opencv_world4120.dll','vcruntime140.dll','msvcp140.dll','licenses/LGPL-3.0-only.txt'){
 if(!(Test-Path "$out/$file")){throw "Missing $file"}
}
if(Get-ChildItem $out -Recurse -Include *.pdb,*.obj,*.log,*.lib,Qt6Cored.dll,opencv_world*d.dll){throw 'Unexpected build artifacts'}
Get-ChildItem $out -File -Recurse | ForEach-Object {$_.FullName.Substring($out.Length+1)} | Sort-Object | Set-Content "$out/../manifest.txt"
