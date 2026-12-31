# Compare short, unchanged cues with a master mix. Time zero is the first PCM sample.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Mix,[Parameter(Mandatory)][double]$Duration,
 [Parameter(Mandatory)][double]$DurationTolerance,[Parameter(Mandatory)][object[]]$Events,
 [Parameter(Mandatory)][double]$ToleranceMs,[Parameter(Mandatory)][double]$MinCorrelation,
 [ValidateRange(0,100)][double]$MinGain=0,[ValidateRange(40,1000)][int]$SearchMs=300,[ValidateRange(40,500)][int]$ProbeMs=200)
$ErrorActionPreference='Stop'
foreach($v in $Duration,$DurationTolerance,$ToleranceMs,$MinCorrelation){if([double]::IsNaN($v) -or [double]::IsInfinity($v) -or $v -lt 0){throw 'Invalid cue limits'}}
if(!$Events.Count -or $Duration -le $DurationTolerance -or $ToleranceMs -ge $SearchMs -or !$MinCorrelation -or $MinCorrelation -gt 1){throw 'Invalid cue contract'}
if(!('UE59.CueAudio' -as [type])){Add-Type -Path "$PSScriptRoot/CueAudio.cs"}
$audio=[UE59.CueAudio]::new((Get-Item -LiteralPath $Mix).FullName)
if([math]::Abs($audio.Seconds-$Duration) -gt $DurationTolerance){throw "Mix duration $($audio.Seconds) outside contract $Duration"}
$seen=@{};$rows=foreach($event in $Events){
 if($event -isnot [Collections.IDictionary] -or $event.time -is [bool] -or $event.time -is [array] -or [string]$event.time -notmatch '^\d+(\.\d+)?$' -or $event.cue -isnot [string]){throw 'Invalid cue event'}
 $time=[double]$event.time
 $file=(Get-Item -LiteralPath $event.cue).FullName
 $cue=[UE59.CueAudio]::new($file)
 $match=$audio.Match($cue,$time,$SearchMs,$ProbeMs)
 $delta=1000*($match[0]-$time)
 if($match[1] -lt $MinCorrelation){throw "Weak cue at $time ($($match[1]))"}
 if($match[2] -lt $MinGain){throw "Low cue gain at $time ($($match[2]))"}
 if([math]::Abs($delta) -gt $ToleranceMs){throw "Cue offset at $time ($delta ms)"}
 $key="$file|$($match[0])"
 if($seen[$key]){throw "Reused cue at $time"};$seen[$key]=$true
 [pscustomobject]@{Cue=$file;Expected=$time;Found=$match[0];OffsetMs=$delta;Correlation=$match[1];EstimatedGain=$match[2]}
}
$rows
