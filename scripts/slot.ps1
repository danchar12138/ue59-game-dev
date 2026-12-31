# Python commandlets can invoke UBT to validate the platform during startup.
param([Parameter(Mandatory)][scriptblock]$Operation)
$ErrorActionPreference='Stop'
$wait=[Diagnostics.Stopwatch]::StartNew()
$mutex=New-Object System.Threading.Mutex($false,'Local\UE59GameDevUAT')
$owned=$false
try{
 try{$owned=$mutex.WaitOne([TimeSpan]::FromMinutes(60))}
 catch [System.Threading.AbandonedMutexException]{$owned=$true}
 if(!$owned){throw 'Timed out waiting for build slot'}
 Write-Host "Build slot acquired after $($wait.Elapsed.TotalSeconds)s"
 & $Operation
}finally{
 if($owned){$mutex.ReleaseMutex()}
 $mutex.Dispose()
}
