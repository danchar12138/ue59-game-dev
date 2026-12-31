param([Parameter(Mandatory)][string]$Clip,
 [ValidateSet('Video','EmbeddedAudio','Audio','Image','Text')][string[]]$Verified=@('Text'),
 [string]$Output,[switch]$ExpectSound,
 [ValidateRange(0,86400)][double]$Focus,[ValidateRange(0.1,3600)][double]$Span=3)
$ErrorActionPreference='Stop'
$file=(Get-Item -LiteralPath $Clip).FullName
$media=(& ffprobe.exe -v error -show_entries 'stream=codec_type:stream_disposition=attached_pic:format=duration' -of json $file | Out-String | ConvertFrom-Json)
if($LASTEXITCODE -or !$media.streams){throw 'Invalid recording'}
$seconds=[double]$media.format.duration
$video=@($media.streams | Where-Object {$_.codec_type -eq 'video' -and !$_.disposition.attached_pic}).Count -gt 0
$audio=$media.streams.codec_type -contains 'audio'
if(!$video -and !$audio){throw 'No media stream'}
$plan=[ordered]@{File=$file;Seconds=$seconds;Vision='none';Sound='absent';Sheet=$null;SampleSeconds=@();Wave=$null;PeakDB=$null;SilenceEvents=@();Findings=@();Reviewed=$false}
$start=0.;$length=$seconds
if($PSBoundParameters.ContainsKey('Focus')){
 if(!$video -or $Focus -ge $seconds){throw 'Focus outside video'}
 $length=[math]::Min($seconds,$Span)
 $start=[math]::Max(0.,[math]::Min($Focus-$length/2,$seconds-$length))
 $plan['VisualRange']=@($start,($start+$length))
}
if($video){
 if($Verified -contains 'Video'){$plan.Vision='native'}
 elseif($Verified -contains 'Image'){$plan.Vision='sheet'}
 else{$plan.Vision='logs-only'}
}
if($audio){
 if($plan.Vision -eq 'native' -and $Verified -contains 'EmbeddedAudio'){$plan.Sound='embedded'}
 elseif($Verified -contains 'Audio'){if($video){$plan.Sound='extract'}else{$plan.Sound='native'}}
 else{$plan.Sound='metrics'}
 if($plan.Sound -eq 'metrics' -or $ExpectSound){
  $stats=& ffmpeg.exe -nostdin -xerror -v error -i $file -map 0:a:0 -af 'silencedetect=n=-50dB:d=0.25,astats=metadata=1:reset=0:measure_perchannel=none:measure_overall=Peak_level,ametadata=print:file=-' -f null -
  if($LASTEXITCODE){throw 'Audio decode failed'}
  foreach($line in $stats){
   if($line -match '^lavfi.silence_(start|end)=(.+)'){$plan.SilenceEvents+="$($Matches[1]) $($Matches[2])"}
   if($line -match '^lavfi.astats.Overall.Peak_level=(.+)'){$plan.PeakDB=$Matches[1]}
  }
  if(!$plan.PeakDB){throw 'No decoded audio samples'}
  if($plan.PeakDB -eq '-inf' -or [double]$plan.PeakDB -lt -50){$plan.Findings+='silent-or-quiet'}
 }
}elseif($ExpectSound){$plan.Findings+='missing-audio'}
if($plan.Vision -eq 'sheet' -or $plan.Sound -eq 'extract'){
 if(!$Output){$Output=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())}
 $dir=(New-Item -ItemType Directory -Path $Output).FullName
 if($plan.Vision -eq 'sheet'){
  if($seconds -le 0){throw 'Need a finite clip for sampling'}
  $seek=@()
  if($length -lt $seconds){$seek=@('-ss',$start.ToString('G12',[cultureinfo]::InvariantCulture),'-t',$length.ToString('G12',[cultureinfo]::InvariantCulture))}
  $rate=(6/$length).ToString('G12',[cultureinfo]::InvariantCulture)
  $plan.Sheet=Join-Path $dir 'review.jpg'
  & ffmpeg.exe -nostdin -n -v error @seek -i $file -map 0:V:0 -vf "fps=${rate}:round=near,scale=400:-2,tile=3x2" -frames:v 1 -q:v 2 $plan.Sheet
  if($LASTEXITCODE -or !(Test-Path -LiteralPath $plan.Sheet)){throw 'Sampling failed'}
  $plan.SampleSeconds=@(0..5 | ForEach-Object {[math]::Round($start+($_+0.5)*$length/6,3)})
 }
 if($plan.Sound -eq 'extract'){
  $plan.Wave=Join-Path $dir 'review.wav'
  & ffmpeg.exe -nostdin -n -v error -i $file -map 0:a:0 -c:a pcm_s16le $plan.Wave
  if($LASTEXITCODE){throw 'Audio extraction failed'}
 }
}
[pscustomobject]$plan
