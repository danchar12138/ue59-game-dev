param([Parameter(Mandatory)][string[]]$Csv,
 [Parameter(Mandatory)][ValidateRange(0.001,86400)][double]$Duration,
 [ValidateRange(0.01,86400)][double]$Window=2,
 [ValidateRange(0,100)][double]$ToleranceMs=0.05,
 [ValidateRange(0.001,86400000)][double]$SpikeMs=50)
$ErrorActionPreference='Stop'
# Input is a consecutive trace, zeroed at the end of warmup. Time marks frame ends.
function Get-FrameSummary([double[]]$Values){
 [array]::Sort($Values)
 $n=$Values.Length
 $sum=($Values | Measure-Object -Sum).Sum
 [pscustomobject]@{Frames=$n;FPS=[math]::Round(1000*$n/$sum,2);
  P50=$Values[[math]::Ceiling($n*.50)-1];P95=$Values[[math]::Ceiling($n*.95)-1];
  P99=$Values[[math]::Ceiling($n*.99)-1];Max=$Values[-1]}
}
# The number of frame completions in (s,s+window] can only drop at a frame end.
# Keep a monotonic right edge so a full trace costs one pass after parsing.
function Get-SlowestWindow([double[]]$Ends,[double]$Duration,[double]$Window){
 if($Window -gt $Duration){return $null}
 $right=0;$fewest=[int]::MaxValue;$worst=0.
 for($left=0;$left -le $Ends.Length;$left++){
  $start=if($left){$Ends[$left-1]}else{0.}
  if($start+$Window -gt $Duration+1e-10){break}
  if($right -lt $left){$right=$left}
  while($right -lt $Ends.Length -and $Ends[$right] -le $start+$Window+1e-10){$right++}
  if($right-$left -lt $fewest){$fewest=$right-$left;$worst=$start}
 }
 [pscustomobject]@{Start=$worst;End=$worst+$Window;Frames=$fewest;FPS=[math]::Round($fewest/$Window,3)}
}
if(!$Csv.Count){throw 'Missing traces'}
$seen=@{}
$byWindow=@{}
$runs=foreach($file in $Csv){
 $path=(Get-Item -LiteralPath $file).FullName
 $hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
 if($seen[$hash]){throw 'Duplicate trace'}
 $seen[$hash]=$true
 $values=New-Object 'System.Collections.Generic.List[double]'
 $ends=New-Object 'System.Collections.Generic.List[double]'
 $spikes=New-Object 'System.Collections.Generic.List[object]'
 $bins=@{};$previous=0.;$peak=0.;$peakAt=0.;$line=1
 foreach($row in Import-Csv -LiteralPath $path){
  $line++
  if($row.elapsed_s -notmatch '^\d+(\.\d+)?$' -or $row.frame_ms -notmatch '^\d+(\.\d+)?$'){throw "Expected elapsed_s,frame_ms at $path line $line"}
  $end=[double]$row.elapsed_s;$ms=[double]$row.frame_ms
  if($end -le $previous -or $ms -le 0 -or [math]::Abs(($end-$previous)*1000-$ms) -gt $ToleranceMs){throw "Discontinuous trace at $path line $line"}
  if($ms -gt $SpikeMs){$spikes.Add([pscustomobject]@{Start=$previous;End=$end;Ms=$ms;CrossesEnd=($end -gt $Duration)})}
  $previous=$end
  if($end -gt $Duration){break}
  $ends.Add($end);$values.Add($ms)
  if($ms -gt $peak){$peak=$ms;$peakAt=$end}
  $index=[int]([math]::Ceiling([math]::Round($end/$Window,9))-1)
  if(!$bins.ContainsKey($index)){$bins[$index]=New-Object 'System.Collections.Generic.List[double]'}
  $bins[$index].Add($ms)
  if($end -eq $Duration){break}
 }
 if($previous -lt $Duration -or !$values.Count){throw "Incomplete trace: $path"}
 $windows=foreach($index in $bins.Keys | Sort-Object){
  $stats=Get-FrameSummary $bins[$index].ToArray()
  if($stats.Frames -ge 3){
   if(!$byWindow.ContainsKey($index)){$byWindow[$index]=New-Object 'System.Collections.Generic.List[double]'}
   $byWindow[$index].Add($stats.P50)
  }
  [pscustomobject]@{Start=$index*$Window;End=[math]::Min(($index+1)*$Window,$Duration);Frames=$stats.Frames;P50=$stats.P50;P95=$stats.P95}
 }
 [pscustomobject]@{Trace=$path;Stats=Get-FrameSummary $values.ToArray();WorstEnd=$peakAt;Windows=@($windows);
  Slowest=Get-SlowestWindow $ends.ToArray() $Duration $Window;Spikes=$spikes.ToArray()}
}
$runs=@($runs)
# Rank full windows by the lowest median across all runs. Single-frame spikes stay separate.
$ranked=foreach($index in $byWindow.Keys){
 $medians=$byWindow[$index]
 if(($index+1)*$Window -gt $Duration+1e-8 -or $medians.Count -ne $runs.Count){continue}
 [pscustomobject]@{Start=$index*$Window;End=($index+1)*$Window;MinMedian=($medians | Measure-Object -Minimum).Minimum;Medians=$medians.ToArray()}
}
[pscustomobject]@{Duration=$Duration;Window=$Window;SpikeMs=$SpikeMs;Runs=$runs;Ranked=@($ranked | Sort-Object @{Expression='MinMedian';Descending=$true},Start | Select-Object -First 3)}
