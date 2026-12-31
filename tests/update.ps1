param([Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$source=Split-Path $PSScriptRoot
$lab=(New-Item -ItemType Directory -Path $Work).FullName
$previousHome=$env:CODEX_HOME
$previousPolicy=$env:UE59_AUTO_UPDATE
$previousOffline=$env:UE59_OFFLINE
$fixture=@{}
function curl.exe {
 $global:LASTEXITCODE=0
 $uri=$args[-1]
 if($uri -like '*/releases/latest'){return $fixture.latest}
 if($uri -like '*/releases/tags/v0.1.0'){return $fixture.old}
 if($uri -like '*/assets/123'){$global:LASTEXITCODE=28;return}
 if($uri -match '/download/v(0\.[12]\.0)/ue59-game-dev.zip$'){
  if($fixture.corrupt -and $Matches[1] -eq '0.2.0'){
   Set-Content -LiteralPath $args[-2] -Value 'corrupt' -Encoding ascii
  }else{Copy-Item -LiteralPath "$lab/$($Matches[1]).zip" -Destination $args[-2]}
  return
 }
 throw 'Unexpected URL'
}
try{
 $env:CODEX_HOME="$lab/home";$env:UE59_AUTO_UPDATE='1';$env:UE59_OFFLINE='0'
 $install="$env:CODEX_HOME/skills/ue59-game-dev"
 foreach($n in '0.1.0','0.2.0'){
  $path="$lab/$n/ue59-game-dev"
  New-Item -ItemType Directory -Path "$path/scripts" | Out-Null
  Copy-Item "$source/scripts/start.ps1","$source/scripts/version.ps1" "$path/scripts"
  @('---','name: ue59-game-dev','metadata:',('  version: "'+$n+'"'),'---') | Set-Content "$path/SKILL.md" -Encoding ascii
  "## v$n test" | Set-Content "$path/CHANGELOG.md" -Encoding ascii
  Compress-Archive -LiteralPath $path -DestinationPath "$lab/$n.zip"
  $meta=@{tag_name="v$n";draft=$false;prerelease=$false;assets=@(@{id=123;name='ue59-game-dev.zip';digest="sha256:$((Get-FileHash "$lab/$n.zip").Hash)"})} | ConvertTo-Json -Depth 4
  if($n -eq '0.1.0'){$fixture.old=$meta}else{$fixture.latest=$meta}
 }
 Expand-Archive "$lab/0.1.0.zip" "$env:CODEX_HOME/skills"
 $start="$install/scripts/start.ps1"
 if((& $start -Offline).Status -ne 'offline'){throw 'Offline mode failed'}
 if((& $start -CheckOnly).Status -ne 'update-available'){throw 'Read-only check failed'}
 $env:UE59_AUTO_UPDATE='0'
 if((& $start).Status -ne 'update-available'){throw 'Pin failed'}
 $env:UE59_AUTO_UPDATE='1'
 $stable=$fixture.latest
 $fixture.latest=$stable.Replace('v0.2.0','v0.2.0-beta')
 if((& $start).Status -ne 'unknown'){throw 'Accepted preview'}
 $fixture.latest=$stable
 Set-Content "$install/custom.txt" 'keep'
 $r=& $start
 if($r.Reason -ne 'Local changes' -or !(Test-Path "$install/custom.txt")){throw "Dirty install: $($r.Reason)"}
 Move-Item -LiteralPath "$install/custom.txt" -Destination $lab
 $fixture.corrupt=$true
 if((& $start).Reason -ne 'ZIP integrity failed'){throw 'Failed integrity test'}
 $fixture.corrupt=$false
 $r=& $start
 if(!$r.Reload -or $r.Status -ne 'updated' -or (& $start).Status -ne 'current'){throw "Upgrade failed: $($r.Reason)"}
 $fixture.latest=$fixture.old
 if((& $start).Status -ne 'local-newer'){throw 'Downgrade'}
 'UPDATE_TEST_OK'
}finally{$env:CODEX_HOME=$previousHome;$env:UE59_AUTO_UPDATE=$previousPolicy;$env:UE59_OFFLINE=$previousOffline}
