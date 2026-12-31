param([Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$dir=(New-Item -ItemType Directory -Path $Work).FullName
$check="$(Split-Path $PSScriptRoot)/scripts/cues.ps1"
function Write-Sample([string]$Name,[int]$Frames,[int]$At){
 $writer=[IO.BinaryWriter]::new([IO.File]::Create("$dir/$Name.wav"))
 try{
  $writer.Write([Text.Encoding]::ASCII.GetBytes('RIFF'));$writer.Write([int](36+2*$Frames))
  $writer.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '));$writer.Write(16);$writer.Write([int16]1);$writer.Write([int16]1)
  $writer.Write(8000);$writer.Write(16000);$writer.Write([int16]2);$writer.Write([int16]16)
  $writer.Write([Text.Encoding]::ASCII.GetBytes('data'));$writer.Write([int](2*$Frames))
  $wave=[byte[]]::new($Frames*2)
  if($At -ge 0){[array]::Copy($noise,0,$wave,2*$At,$noise.Length)}
  if($Name -eq 'quiet'){for($i=0;$i -lt $wave.Length;$i+=2){$v=[int16]([BitConverter]::ToInt16($wave,$i)/100);[BitConverter]::GetBytes($v).CopyTo($wave,$i)}}
  $writer.Write($wave)
 }finally{$writer.Dispose()}
}
$noise=[byte[]]::new(2400);[Random]::new(907).NextBytes($noise)
Write-Sample cue 1200 0
[Random]::new(303).NextBytes($noise)
Write-Sample wrong 1200 0
[Random]::new(907).NextBytes($noise)
$event=@{time=.4;cue="$dir/cue.wav"}
$argsForRun=@{Duration=1;DurationTolerance=.01;ToleranceMs=35;MinCorrelation=.8;MinGain=.05;Events=@($event)}
$clock=[Diagnostics.Stopwatch]::StartNew()
foreach($case in @(@('ok',3320,''),@('wrongSource',3200,'Weak cue*'),@('quiet',3200,'Low cue gain*'),@('late',4000,'Cue offset*'),@('early',2400,'Cue offset*'),@('mute',-1,'Weak cue*'),@('duplicate',3200,'Reused cue*'),@('clock',3200,'Mix duration*'))){
 $name,$at,$errorPattern=$case
 $count=if($name -eq 'clock'){16000}else{8000}
 Write-Sample $name $count $at
 $argsForRun.Events=@($event)
 if($name -eq 'wrongSource'){$argsForRun.Events=@(@{time=.4;cue="$dir/wrong.wav"})}
 if($name -eq 'duplicate'){$argsForRun.Events+=@{time=.41;cue=$event.cue}}
 try{
  $r=& $check -Mix "$dir/$name.wav" @argsForRun
  if($errorPattern -or [math]::Abs($r.OffsetMs-15) -gt .01){throw "Unexpected pass or bad offset $name"}
 }catch{if(!$errorPattern -or $_.Exception.Message -notlike $errorPattern){throw}}
}
"Seconds $($clock.Elapsed.TotalSeconds)"
'CUES_OK'
