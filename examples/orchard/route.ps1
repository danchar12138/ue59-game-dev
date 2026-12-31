param([Parameter(Mandatory)][string]$Project,[Parameter(Mandatory)][string]$Engine,[Parameter(Mandatory)][string]$Output,[switch]$Package,[string]$Archive)
$ErrorActionPreference='Stop'
$proj=Get-Item -LiteralPath $Project
$out=(New-Item -ItemType Directory -Path $Output).FullName
$exe="$Engine/Engine/Binaries/Win64/UnrealEditor-Cmd.exe"
$prefix="`"$($proj.FullName)`" -game"
$saved="$($proj.DirectoryName)/Saved"
if($Package){
 if(!$Archive){$Archive=Join-Path (Split-Path $proj.DirectoryName) 'Dist'}
 $game=Join-Path (Get-Item -LiteralPath $Archive).FullName 'Windows/Orchard'
 $exe="$game/Binaries/Win64/Orchard.exe"
 $prefix=''; $saved="$game/Saved"
}
$save="$saved/SaveGames/OrchardQA.sav"
if(Test-Path -LiteralPath $save){throw 'Use a fresh QA slot'}
foreach($phase in 'missing','start','resume'){
 $mode=if($phase -eq 'missing'){'resume'}else{$phase}
 $log="$out/$phase.log"; $time=Get-Date
 $task=Start-Process $exe -ArgumentList "$prefix -OrchardTest=$mode -RenderOffscreen -ResX=1280 -ResY=720 -ForceRes -unattended -NoSound -NoLiveCoding -NoSplash -NoP4 -abslog=`"$log`"" -WindowStyle Hidden -PassThru
 if(!$task.WaitForExit(180000)){throw "Timeout pid $($task.Id)"}
 $errors=@(Select-String -LiteralPath $log -Pattern ': Error:|Fatal error|Ensure condition failed')
 if($phase -eq 'missing'){
  if($errors.Count -ne 1 -or $errors[0].Line -notmatch 'BAD_RESUME' -or (Test-Path $save) -or (Select-String -LiteralPath $log -SimpleMatch 'ORCHARD_OK')){throw "Bad negative result: $log"}
  'MISSING_SAVE_REJECTED';continue
 }
 $steps=if($phase -eq 'start'){6}else{10}
 $expected=if($phase -eq 'start'){'start 1 3 0'}else{'resume 5 0 24'}
 if($task.ExitCode -or $errors.Count -or !(Select-String -LiteralPath $log -SimpleMatch "ORCHARD_OK $expected") -or @(Select-String -LiteralPath $log -SimpleMatch 'ORCHARD_ACTION ').Count -ne $steps){throw "Bad route: $log"}
 foreach($file in $save,"$saved/$phase.png"){
  $item=Get-Item -LiteralPath $file
  if(!$item.Length -or $item.LastWriteTime -lt $time){throw "Stale artifact: $file"}
  Copy-Item -LiteralPath $file -Destination "$out/$phase$($item.Extension)"
 }
 "ORCHARD_OK $expected"
}
