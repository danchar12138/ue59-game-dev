param([Parameter(Mandatory)][string]$Work,[string]$Engine,[string]$Sdk,[switch]$Package)
$ErrorActionPreference='Stop'
$skill=Split-Path $PSScriptRoot
if(Test-Path -LiteralPath $Work){throw 'Choose a new test directory'}
$tools=& "$skill/scripts/ready.ps1" -Media -Engine $Engine -Sdk $Sdk
$Engine=$tools.Engine
$Sdk=$tools.AutoSDK
$root=(New-Item -ItemType Directory -Path $Work).FullName
$project=& "$skill/scripts/new.ps1" -Directory "$root/Signal Lab" -Name Signal -Engine $tools.Engine
$lab=Split-Path $project
Copy-Item "$PSScriptRoot/Probe.*" "$lab/Source/Signal"
Add-Content "$lab/Config/DefaultEngine.ini" 'GlobalDefaultGameMode=/Script/Signal.ProbeMode' -Encoding ascii
& "$skill/scripts/ue.ps1" $project build -Engine $Engine -Sdk $Sdk *> "$root/build.log"
$env:UE59_FBX="$lab\Beacon.fbx"
& blender.exe -b --factory-startup --python-exit-code 7 -P "$PSScriptRoot/beacon.py" -- $env:UE59_FBX
if($LASTEXITCODE -or !(Test-Path $env:UE59_FBX)){throw 'FBX export failed'}
foreach($i in 1,2){
 & "$skill/scripts/editor.ps1" $project "$PSScriptRoot/import_probe.py" "$root/load$i.log" SIGNAL_OK -Engine $Engine
}
& "$PSScriptRoot/capture.ps1" $project "$root/render" -Engine $Engine
& "$PSScriptRoot/media.ps1" "$root/render/Probe.png" "$root/test.mp4"
& "$PSScriptRoot/motion.ps1" "$root/render"
if($Package){
 (Get-Content "$lab/Config/DefaultEngine.ini") -replace '/Engine/Maps/Entry','/Game/Probe/Bay' | Set-Content "$lab/Config/DefaultEngine.ini" -Encoding ascii
 & "$skill/scripts/ue.ps1" $project package -Sdk $Sdk -Engine $Engine -Archive "$root/Dist" *> "$root/package.log"
 & "$PSScriptRoot/capture.ps1" $project "$root/standalone" -Package "$root/Dist"
 & "$PSScriptRoot/media.ps1" "$root/standalone/Probe.png" "$root/standalone.mp4"
 & "$PSScriptRoot/motion.ps1" "$root/standalone"
}
Write-Output 'SIGNAL_PIPELINE_OK'
