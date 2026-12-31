[CmdletBinding()]
param([Parameter(Mandatory)][string]$Work,[Parameter(Mandatory)][string]$Expected,
 [string]$Root,[switch]$Quick,[switch]$Fault)
$ErrorActionPreference='Stop'
if(!$Root){$Root=Split-Path $PSScriptRoot}
$Root=(Get-Item -LiteralPath $Root).FullName
if(Test-Path -LiteralPath $Work){throw 'Use a new evidence directory'}
$lab=(New-Item -ItemType Directory -Path $Work).FullName
$offline=$env:UE59_OFFLINE
try{
$env:UE59_OFFLINE='1'
$clock=[Diagnostics.Stopwatch]::StartNew()
$rows=New-Object System.Collections.ArrayList
$mode=if($Fault){'fault'}elseif($Quick){'quick'}else{'full'}
function Invoke-Case([string]$Name,[string]$File,[string]$Marker,[string[]]$Options){
 $watch=[Diagnostics.Stopwatch]::StartNew()
 $log="$lab/$Name.log"
 $exitCode=$null
 $reason=$null
 try{
  $path=Join-Path $Root $File
  if(!(Test-Path -LiteralPath $path -PathType Leaf)){throw "Missing $File"}
  $exe="$PSHOME/powershell.exe"
  $params=@('-NoProfile','-NonInteractive','-ExecutionPolicy','Bypass','-File',$path)+$Options
  # Windows PowerShell can turn redirected stderr into a terminating error.
  $ErrorActionPreference='Continue'
  & $exe @params *> $log
  $exitCode=$LASTEXITCODE
  $ErrorActionPreference='Stop'
  if($exitCode -ne 0){throw "exit $exitCode"}
  if(!(Select-String -LiteralPath $log -Pattern $Marker -CaseSensitive -Quiet)){throw "Missing $Marker"}
 }catch{$reason=$_.Exception.Message}finally{$ErrorActionPreference='Stop'}
 $row=[pscustomobject]@{name=$Name;seconds=[math]::Round($watch.Elapsed.TotalSeconds,3);code=$exitCode;failure=$reason;log="$Name.log"}
 [void]$rows.Add($row)
 $row | ConvertTo-Json -Compress | Add-Content -LiteralPath "$lab/events.jsonl" -Encoding utf8
 Write-Host "$Name $exitCode $reason"
}
Invoke-Case 'version' 'tests/version.ps1' '^VERSION_TEST_OK$' @($Expected)
if($Fault){
 @("'MISLEADING_OK'",'exit 37') | Set-Content "$lab/error.ps1" -Encoding ascii
 $old=$Root
 $Root=$lab
 Invoke-Case 'middle' 'error.ps1' '^MISLEADING_OK$'
 'exit 0' | Set-Content "$lab/empty.ps1" -Encoding ascii
 Invoke-Case 'missing' 'empty.ps1' '^TRUE_OK$'
 $Root=$old
}
Invoke-Case 'context' 'tests/context.ps1' '^ROUTES_OK entry='
if(!$Fault){
 if($Root -eq (Split-Path $PSScriptRoot)){Invoke-Case 'attribution' 'tests/failure.ps1' '^FAILURE_TEST_OK$' @('-Work',"$lab/attribution",'-Expected',$Expected)}
 if($Root -eq (Split-Path $PSScriptRoot) -or [version]$Expected.TrimStart('v') -ge [version]'0.9.0'){Invoke-Case 'milestones' 'tests/milestones.ps1' '^MILESTONES_OK$'}
 if($Root -eq (Split-Path $PSScriptRoot) -or [version]$Expected.TrimStart('v') -ge [version]'0.10.0'){
  Invoke-Case 'cues' 'tests/cues.ps1' '^CUES_OK$' @('-Work',"$lab/cues")
  Invoke-Case 'bind' 'tests/bind.ps1' '^BIND_OK$' @('-Work',"$lab/bind")
  Invoke-Case 'trace' 'tests/trace.ps1' '^TRACE_OK$'
  Invoke-Case 'materials' 'tests/materials.ps1' '^MATERIALS_OK$' @('-Work',"$lab/materials")}
 foreach($case in 'delivery','benchmark','update','preflight','negative'){
  $mark=@{delivery='DELIVERY_TEST_OK';benchmark='BENCHMARK_TEST_OK';update='UPDATE_TEST_OK';preflight='PREFLIGHT_OK';negative='EMPTY_TARGET_OK'}[$case]
  Invoke-Case $case "tests/$case.ps1" "^$mark$" @('-Work',"$lab/$case")
 }
 if(!$Quick){
  Invoke-Case 'scene' 'tests/run.ps1' '^SIGNAL_PIPELINE_OK$' @('-Work',"$lab/scene",'-Package')
  Invoke-Case 'review' 'tests/review.ps1' '^FOCUS_TEST_OK$' @('-Clip',"$lab/scene/standalone/motion.mp4",'-Work',"$lab/review")
  Invoke-Case 'game' 'examples/tide/run.ps1' '^TIDE_TEST_OK$' @('-Work',"$lab/game",'-Package')
  Invoke-Case 'route' 'tests/playtest.ps1' '^PLAYTEST_OK$' @('-Archive',"$lab/game/Dist",'-Work',"$lab/route")
  Invoke-Case 'farm' 'examples/orchard/run.ps1' '^ORCHARD_OK resume 5 0 24$' @('-Work',"$lab/farm",'-Package')
 }
}
$failed=@($rows | Where-Object failure)
$first=$null
if($failed.Count){$first=$failed[0].name}
$report=[ordered]@{mode=$mode;expected=$Expected;entryHash=(Get-FileHash "$Root/SKILL.md").Hash;seconds=$clock.Elapsed.TotalSeconds;firstFailure=$first;failures=$failed.Count;steps=$rows}
$report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$lab/report.json" -Encoding utf8
if($failed.Count){throw "Rejected $mode run. First failure $first. See $lab/report.json"}
"SUITE_OK $mode"
}finally{$env:UE59_OFFLINE=$offline}
