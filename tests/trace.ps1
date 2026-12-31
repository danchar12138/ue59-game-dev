$ErrorActionPreference='Stop'
$scriptPath="$(Split-Path $PSScriptRoot)/scripts/trace.ps1"
$limits=@{MaxGap=.101;MaxSpeed=51;MinDuration=.199;MinSpan=3.9}
function Get-Track($time,$x,$y,$z){
 @(@{t=0;x=0;y=0;z=0},@{t=$time;x=$x;y=$y;z=$z},@{t=.2;x=0;y=0;z=0})
}
$ok=& $scriptPath -Samples (Get-Track .1 0 3 4) @limits
if($ok.PeakSpeed -ne 50 -or $ok.AxisSpan -ne 4 -or $ok.PeakIndex -ne 1){throw 'Bad summary'}
function Assert-Rejected($data,$reason){
 try{& $scriptPath -Samples $data @limits;throw 'False pass'}catch{if($_.Exception.Message -notlike $reason){throw}}
}
Assert-Rejected (Get-Track .1 0 0 0) 'Insufficient axis*'
Assert-Rejected (Get-Track .1 4 4 0) 'Peak speed*'
Assert-Rejected (Get-Track .1 4 0 $null) 'Invalid z*'
Assert-Rejected (Get-Track .1 'NaN' 0 4) 'Invalid x*'
Assert-Rejected (Get-Track .1 '1,000' 0 4) 'Invalid x*'
Assert-Rejected (Get-Track 0 4 0 0) 'Sample gap*'
Assert-Rejected (Get-Track .13 4 0 0) 'Sample gap*'
Assert-Rejected (Get-Track .1 4 0 0)[0..1] 'Short trace*'
'TRACE_OK'
