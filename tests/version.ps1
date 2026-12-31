param([Parameter(Mandatory)][string]$Expected)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$scriptFile="$root/scripts/version.ps1"
$local=& $scriptFile
if($local.Installed -ne $Expected.TrimStart('v') -or $local.Status -ne 'local'){throw 'Release tag mismatch'}
foreach($doc in 'README.md','SKILL.md'){
 if(!(Select-String -LiteralPath "$root/$doc" -Pattern ('^# UE59 Game Dev v'+[regex]::Escape($local.Installed)+'$'))){throw "Stale version in $doc"}
}
$same=& $scriptFile -Since $local.Installed -Target $Expected
if($same.Status -ne 'current' -or $same.Changes.Count){throw 'Same version failed'}
$prev=& $scriptFile -Since v0.3.0 -Target v0.3.0
if($prev.Status -ne 'local-newer' -or !$prev.Changes.Count -or $prev.Changes[0] -notlike "## v$($local.Installed) *"){throw 'Previous version failed'}
$num=[version]$local.Installed
$newer=& $scriptFile -Target "$($num.Major).$($num.Minor+10).0"
if($newer.Status -ne 'update-available'){throw 'Numeric comparison failed'}
try{& $scriptFile -Target v0.4.1-beta; throw 'Accepted preview'}catch{if($_.Exception.Message -notlike 'Unsupported stable version*'){throw}}
$oldPath=$env:Path
try{
 $env:Path=''
 if((& $scriptFile -Latest).Status -ne 'unknown'){throw 'Offline status failed'}
}finally{$env:Path=$oldPath}
'VERSION_TEST_OK'
