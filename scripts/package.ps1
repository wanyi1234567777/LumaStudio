param([string]$Deploy='build/stage8/deploy/LumaStudio',[string]$Output='build/stage8/dist',[string]$Compiler='makensis.exe')
$ErrorActionPreference='Stop'
Set-Location (Split-Path $PSScriptRoot)
$version=(Get-Content VERSION.txt -Raw).Trim()
if($version -notmatch '^(\d+\.\d+\.\d+)(?:-beta\.(\d+))?$'){throw 'Version format'}
$numeric=$Matches[1]+'.'+[int]$Matches[2]
$payload=(Resolve-Path $Deploy).Path
if((Get-Item "$payload/LumaStudio.exe").VersionInfo.ProductVersion -ne $version){throw 'Wrong version'}
$dir=(New-Item -ItemType Directory -Path $Output -Force).FullName
$prefix="$dir\LumaStudio-$version-Windows-x64"
$remove="$dir\..\uninstall.nsh"
$lines=foreach($f in Get-ChildItem $payload -File -Recurse){
 $rel=$f.FullName.Substring($payload.Length+1)
 'Delete "$INSTDIR\'+$rel+'"'
}
$lines+=foreach($f in Get-ChildItem $payload -Directory -Recurse | Sort-Object FullName -Descending){
 'RMDir "$INSTDIR\'+$f.FullName.Substring($payload.Length+1)+'"'
}
$lines | Set-Content -Encoding utf8BOM $remove
& $Compiler /V2 /INPUTCHARSET UTF8 "/DVERSION=$version" "/DNUMERIC=$numeric" "/DOUTPUT=$prefix-Setup.exe" "/DPAYLOAD=$payload" "/DREMOVE=$remove" packaging/installer.nsi
if($LASTEXITCODE){throw 'Installer generation failed'}
if(Test-Path "$prefix-Portable.zip"){throw 'Choose a fresh output directory'}
[IO.Compression.ZipFile]::CreateFromDirectory($payload,"$prefix-Portable.zip",'Optimal',$true)
Get-ChildItem $dir -File | Where-Object Name -ne 'SHA256SUMS.txt' | Sort-Object Name | ForEach-Object {
  (Get-FileHash $_.FullName).Hash.ToLower()+'  '+$_.Name
} | Set-Content -Encoding ascii "$dir/SHA256SUMS.txt"
Get-ChildItem $dir | Select-Object Name,Length
