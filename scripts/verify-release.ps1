param([string]$Output='build/stage8/dist',[switch]$Install)
$ErrorActionPreference='Stop'
$dist=(Resolve-Path $Output).Path
$v=(Get-Content "$PSScriptRoot/../VERSION.txt" -Raw).Trim()
$base="LumaStudio-$v-Windows-x64"
$sums=Get-Content "$dist/SHA256SUMS.txt"
foreach($name in "$base-Setup.exe","$base-Portable.zip"){
 $hash=(Get-FileHash "$dist/$name").Hash
 if($sums -notcontains "$hash  $name"){throw "Hash mismatch $name"}
 "$hash $name"
}
$test=(New-Item -ItemType Directory "$env:TEMP/Luma 验收 $([guid]::NewGuid())").FullName
"Test directory $test"
[IO.Compression.ZipFile]::ExtractToDirectory("$dist/$base-Portable.zip",$test)
function Invoke-ReleaseCheck([string]$exe,[string]$arguments){
 $psi=[Diagnostics.ProcessStartInfo]::new($exe,$arguments)
 $psi.WorkingDirectory=$test
 $psi.UseShellExecute=$false
 $psi.WindowStyle='Hidden'
 $psi.Environment['PATH']="$env:SystemRoot\System32;$env:SystemRoot"
 foreach($k in @($psi.Environment.Keys)){if($k -match '^(QT|QML|LUMA_|OpenCV|VSCMD|VCINSTALL|VSINSTALL|CMAKE_)'){[void]$psi.Environment.Remove($k)}}
 $proc=[Diagnostics.Process]::Start($psi)
 if(!$proc.WaitForExit(240000) -or $proc.ExitCode){throw "Failed $exe $arguments $($proc.ExitCode)"}
 "PASS $exe $arguments"
}
$portable="$test\LumaStudio\LumaStudio.exe"
if((Get-Item $portable).VersionInfo.ProductVersion -ne $v){throw 'Unexpected version'}
Invoke-ReleaseCheck $portable '--check'
Invoke-ReleaseCheck $portable '--flow'
if(!$Install){return}
$key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\LumaStudio'
$desktop=[Environment]::GetFolderPath('Desktop')+'\Luma Studio.lnk'
$menu=[Environment]::GetFolderPath('Programs')+'\Luma Studio.lnk'
foreach($path in $key,$desktop,$menu){if(Test-Path $path){throw "Existing installation or shortcut at $path"}}
$folder="$test\安装 目录"
$setup="$dist\$base-Setup.exe"
Invoke-ReleaseCheck $setup "/S /D=$folder"
if((Get-ItemProperty $key).DisplayVersion -ne $v -or !(Test-Path $desktop) -or !(Test-Path $menu)){throw 'Registration incomplete'}
Invoke-ReleaseCheck "$folder\LumaStudio.exe" '--check'
Copy-Item "$test/LumaStudio/examples/coffee.png" "$folder/个人 照片.png"
Copy-Item "$test/LumaStudio/examples/Coffee.luma" "$folder/个人 工程.luma"
$files="$folder/个人 照片.png","$folder/个人 工程.luma"
$hashes=(Get-FileHash -LiteralPath $files).Hash -join ','
Invoke-ReleaseCheck $setup "/S /D=$folder"
if($hashes -ne ((Get-FileHash -LiteralPath $files).Hash -join ',')){throw 'Upgrade data loss'}
Invoke-ReleaseCheck "$folder\LumaStudio.exe" '--flow'
Invoke-ReleaseCheck "$folder\Uninstall.exe" '/S'
for($i=0;$i -lt 90 -and (Test-Path $key);$i++){Start-Sleep 1}
foreach($path in $key,$desktop,$menu,"$folder/LumaStudio.exe"){if(Test-Path $path){throw "Not removed $path"}}
if($hashes -ne ((Get-FileHash -LiteralPath $files).Hash -join ',')){throw 'Uninstall data loss'}
'PASS registration, shortcuts, upgrade, uninstall and user data'
