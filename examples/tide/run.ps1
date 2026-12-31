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
$options=@{Project=$project;Engine=$tools.Engine}
$saved="$root/Tide/Saved"
if($Package){
 & "$skill/scripts/ue.ps1" $project package -Engine $tools.Engine -Sdk $tools.AutoSDK -Archive "$root/Dist" *> "$root/package.log"
 $options=@{Executable="$root/Dist/Windows/Tide/Binaries/Win64/Tide.exe"}
 $saved="$root/Dist/Windows/Tide/Saved"
}
$expected=@('0 state=0 moves=0','1 state=7 moves=1','2 state=0 moves=0','3 state=3 moves=1','4 state=5 moves=2','5 state=5 moves=2','6 state=0 moves=0')
& "$skill/scripts/playtest.ps1" @options -Scenario -TideQA -Event TIDE_STEP -Complete TIDE_PASS -Expected $expected -Artifacts "$saved/Tide0.png","$saved/Tide4.png" -Work "$root/QA" | Out-Null
foreach($file in 'play.log','Tide0.png','Tide4.png'){Copy-Item -LiteralPath "$root/QA/$file" -Destination $root}
'TIDE_TEST_OK'
