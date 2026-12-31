param([Parameter(Mandatory)][string]$Work,[string]$Engine,[string]$Sdk,[switch]$Package)
$ErrorActionPreference='Stop'
$skill=Split-Path (Split-Path $PSScriptRoot)
if(Test-Path -LiteralPath $Work){throw 'Choose a fresh sample directory'}
$tools=& "$skill/scripts/ready.ps1" -Engine $Engine -Sdk $Sdk
$root=(New-Item -ItemType Directory -Path $Work).FullName
$project=& "$skill/scripts/new.ps1" -Directory "$root/Tide" -Name Tide -Engine $tools.Engine
Copy-Item "$PSScriptRoot/Tide.*" "$root/Tide/Source/Tide"
Add-Content "$root/Tide/Config/DefaultEngine.ini" 'GlobalDefaultGameMode=/Script/Tide.TideMode' -Encoding ascii
& "$skill/scripts/ue.ps1" $project build -Engine $tools.Engine -Sdk $tools.AutoSDK *> "$root/build.log"
$exe="$($tools.Engine)/Engine/Binaries/Win64/UnrealEditor-Cmd.exe"
$saved="$root/Tide/Saved"
$prefix="`"$project`" -game"
if($Package){
 & "$skill/scripts/ue.ps1" $project package -Engine $tools.Engine -Sdk $tools.AutoSDK -Archive "$root/Dist" *> "$root/package.log"
 $exe="$root/Dist/Windows/Tide/Binaries/Win64/Tide.exe"
 $saved="$root/Dist/Windows/Tide/Saved"
 $prefix=''
}
$log="$root/play.log"
$p=Start-Process $exe -ArgumentList "$prefix -TideQA -RenderOffscreen -ResX=1280 -ResY=720 -ForceRes -NoSplash -NoP4 -Unattended -NoLiveCoding -NoPause -NoSound -abslog=`"$log`"" -WindowStyle Hidden -PassThru
if(!$p.WaitForExit(180000)){throw "Timeout pid $($p.Id)"}
if($p.ExitCode -or !(Select-String -LiteralPath $log -SimpleMatch TIDE_PASS) -or (Select-String -LiteralPath $log -Pattern ': Error:|Fatal error|TIDE_FAIL|Ensure condition failed') -or @(Select-String -LiteralPath $log -SimpleMatch 'TIDE_STEP ').Count -ne 7){throw "QA failed, see $log"}
foreach($i in 0,4){Copy-Item -LiteralPath "$saved/Tide$i.png" -Destination $root}
'TIDE_TEST_OK'
