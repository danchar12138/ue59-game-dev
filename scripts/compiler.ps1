param([string]$Engine,[string]$Sdk,[switch]$Install,[switch]$ResolvePackage)
$ErrorActionPreference='Stop'
$tools=& "$PSScriptRoot/ready.ps1" -Engine $Engine -Sdk $Sdk
$id='Microsoft.VisualStudio.BuildTools'
if($ResolvePackage){
 & winget.exe show --id $id --exact --source winget --disable-interactivity
 if($LASTEXITCODE){throw 'Build Tools package lookup failed'}
 return
}
if($tools.AutoSDK){
 Write-Output 'AutoSDK configured. Verify by compiling before considering another toolchain.'
 return
}
$locator="${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vc=if(Test-Path $locator){& $locator -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath}
$kits="${env:ProgramFiles(x86)}\Windows Kits\10"
$sdkPresent=(Test-Path "$kits/Include/*/um/Windows.h") -and (Test-Path "$kits/Lib/*/um/x64/kernel32.lib")
if($vc -and $sdkPresent){Write-Output 'MSVC and Windows SDK detected. Verify by compiling.';return}
if(!$Install){Write-Output 'Toolchain not confirmed. Inspect the first UBT error before using -Install.';return}
$override='--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'
& winget.exe install --id $id --exact --source winget --disable-interactivity --no-upgrade --override $override
if($LASTEXITCODE){throw "Build Tools installation exited $LASTEXITCODE. Check installer log, license or existing workload."}
Write-Output 'Installer returned success. Rerun the actual UE build.'
