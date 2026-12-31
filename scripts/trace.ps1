# One continuous interval. Supply time in seconds and Cartesian coordinates in consistent units.
[CmdletBinding()]
param([Parameter(Mandatory)][object[]]$Samples,
 [Parameter(Mandatory)][double]$MaxGap,
 [Parameter(Mandatory)][double]$MaxSpeed,
 [Parameter(Mandatory)][double]$MinDuration,
 [Parameter(Mandatory)][double]$MinSpan,
 [switch]$RequireFrames)
$ErrorActionPreference='Stop'
foreach($limit in $MaxGap,$MaxSpeed,$MinDuration,$MinSpan){
 if($limit -lt 0 -or [double]::IsNaN($limit) -or [double]::IsInfinity($limit)){throw 'Invalid trace limits'}
}
if($Samples.Count -lt 2 -or !$MaxGap -or !$MinDuration){throw 'Insufficient interval'}
$peak=0.;$at=0;$span=0.;$gap=0.
for($i=0;$i -lt $Samples.Count;$i++){
 $s=$Samples[$i]
 if($RequireFrames){
  $frame=$s.frame
  if($frame -is [array] -or [string]$frame -notmatch '\A[0-9]+\z'){throw "Invalid frame at $i"}
  $frame=[long]$frame
  if($i -and ($frame -le $previousFrame -or $frame-$previousFrame -ne 1)){throw "Frame discontinuity at $i"}
  $previousFrame=$frame
 }
 $p=[double[]]::new(4)
 $j=0
 foreach($key in 't','x','y','z'){
  $v=$s.$key
  if($null -eq $v -or $v -is [array] -or $v -is [bool] -or [string]$v -notmatch '^-?(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:e[+-]?[0-9]+)?$'){throw "Invalid $key at $i"}
  $p[$j]=[double]$v
  if([double]::IsInfinity($p[$j])){throw "Invalid $key at $i"}
  $j++
 }
 if(!$i){$start=$p[0];$lo=$p.Clone();$hi=$p.Clone();$prev=$p;continue}
 $dt=$p[0]-$prev[0]
 if($dt -le 0 -or $dt -gt $MaxGap){throw "Sample gap at $i ($dt)"}
 $gap=[Math]::Max($gap,$dt)
 $d2=0.
 for($j=1;$j -le 3;$j++){
  $d=$p[$j]-$prev[$j];$d2+=$d*$d
  $lo[$j]=[Math]::Min($lo[$j],$p[$j]);$hi[$j]=[Math]::Max($hi[$j],$p[$j])
  $span=[Math]::Max($span,($hi[$j]-$lo[$j]))
 }
 $speed=[Math]::Sqrt($d2)/$dt
 if($speed -gt $peak){$peak=$speed;$at=$i}
 $prev=$p
}
$duration=$prev[0]-$start
if($duration -lt $MinDuration){throw "Short trace ($duration)"}
if($peak -gt $MaxSpeed){throw "Peak speed $peak at sample $at exceeds $MaxSpeed"}
if($span -lt $MinSpan){throw "Insufficient axis span ($span)"}
[pscustomobject]@{Samples=$Samples.Count;Seconds=$duration;PeakSpeed=$peak;PeakIndex=$at;AxisSpan=$span;LargestGap=$gap}
