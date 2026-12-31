param([Parameter(Mandatory)][string]$Archive,[Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$test="$(Split-Path $PSScriptRoot)/scripts/playtest.ps1"
$dir=(New-Item -ItemType Directory -Path $Work).FullName
$game=(Get-Item -LiteralPath "$Archive/Windows/Tide").FullName
$expect=@('0 state=0 moves=0','1 state=7 moves=1','2 state=0 moves=0','3 state=3 moves=1','4 state=5 moves=2','5 state=5 moves=2','6 state=0 moves=0')
$options=@{Executable="$game/Binaries/Win64/Tide.exe";Event='TIDE_STEP';Complete='TIDE_PASS';Scenario='-TideQA';Expected=$expect;Artifacts=@("$game/Saved/Tide0.png","$game/Saved/Tide4.png")}
& $test @options -Work "$dir/good"
$expect[3]='3 state=7 moves=1'
try{& $test @options -Work "$dir/wrong";throw 'Accepted incorrect state'}catch{if($_.Exception.Message -notlike 'Unexpected event 3 *'){throw}}
$expect[3]='3 state=3 moves=1'
$options.Artifacts=@("$dir/good/Tide0.png")
try{& $test @options -Work "$dir/old";throw 'Accepted old image'}catch{if($_.Exception.Message -notlike 'Stale or empty*'){throw}}
if((Test-Path "$dir/old/result.json") -or (Test-Path "$dir/wrong/result.json")){throw 'False receipt'}
'PLAYTEST_OK'
