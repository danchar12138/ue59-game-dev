param([Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$dir=(New-Item -ItemType Directory -Path $Work).FullName
$scriptFile="$(Split-Path $PSScriptRoot)/scripts/benchmark.ps1"
function Write-Trace([string]$Name,[int[]]$Times){
 $total=0
 $rows=foreach($time in $Times){
  $total+=$time
  [pscustomobject]@{elapsed_s=$total/1000;frame_ms=$time}
 }
 $rows | Export-Csv "$dir/$Name.csv" -NoTypeInformation -Encoding ascii
}
Write-Trace first @(10,10,10,10,10,10,20,20,20,100)
Write-Trace second @(30,5,5,5,5,10,19,21,20,10)
$r=& $scriptFile -Csv "$dir/first.csv","$dir/second.csv" -Duration .12 -Window .06
if($r.Runs.Count -ne 2 -or $r.Runs[0].Stats.Frames -ne 9 -or $r.Runs[0].Stats.FPS -ne 75 -or $r.Runs[0].Stats.P95 -ne 20 -or $r.Runs[1].WorstEnd -ne .03 -or $r.Ranked[0].Start -ne .06){throw 'Bad summary or window alignment'}
function Assert-InvalidTrace([string[]]$Paths,[string]$Pattern){
 try{& $scriptFile -Csv $Paths -Duration .12}catch{if($_.Exception.Message -match $Pattern){return};throw}
 throw "Missed $Pattern"
}
Write-Trace short @(10,20)
Assert-InvalidTrace "$dir/short.csv" 'Incomplete'
Assert-InvalidTrace @("$dir/first.csv","$dir/first.csv") 'Duplicate'
foreach($bad in '0.01,20','0.00,10','0.01,NaN','0.01,-1'){
 Set-Content "$dir/bad.csv" @('elapsed_s,frame_ms',$bad) -Encoding ascii
 Assert-InvalidTrace "$dir/bad.csv" 'Discontinuous|Expected'
}
'BENCHMARK_TEST_OK'
