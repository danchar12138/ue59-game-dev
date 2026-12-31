# A row is a milestone with a stable name and project-defined numeric measurements.
[CmdletBinding()]
param([Parameter(Mandatory)][object[]]$Actual,[Parameter(Mandatory)][object[]]$Expected)
$ErrorActionPreference='Stop'
function Read-Measurement($Value,[string]$Label){
 if($null -eq $Value -or $Value -is [bool] -or $Value -is [array]){throw "Invalid number $Label"}
 if($Value -is [double] -or $Value -is [single]){
  if([double]::IsNaN($Value) -or [double]::IsInfinity($Value)){throw "Invalid number $Label"}
  return [double]$Value
 }
 $number=0.0
 if(![double]::TryParse([string]$Value,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$number) -or
   [double]::IsNaN($number) -or [double]::IsInfinity($number)){throw "Invalid number $Label"}
 return $number
}
if(!$Expected.Count -or $Actual.Count -ne $Expected.Count){throw 'Unexpected milestone count'}
$checks=0
for($i=0;$i -lt $Expected.Count;$i++){
 $a=$Actual[$i];$e=$Expected[$i]
 if($a -isnot [Collections.IDictionary] -or $e -isnot [Collections.IDictionary] -or
    $a.event -isnot [string] -or $e.event -isnot [string] -or [string]::IsNullOrWhiteSpace($e.event) -or $a.event -cne $e.event){throw "Unexpected milestone $i"}
 $diff=Compare-Object @($e.Keys) @($a.Keys) -CaseSensitive
 if($diff){throw "Unexpected fields at milestone $i"}
 foreach($key in $e.Keys){
  if($key -eq 'event'){continue}
  $bounds=$e[$key]
  if($bounds -isnot [array] -or $bounds.Count -ne 2){throw "Expected [min,max] at $i $key"}
  $min=Read-Measurement $bounds[0] "$i $key min"
  $max=Read-Measurement $bounds[1] "$i $key max"
  $value=Read-Measurement $a[$key] "$i $key"
  if($min -gt $max -or $value -lt $min -or $value -gt $max){throw "Outside bounds at $i $key ($value vs $min..$max)"}
  $checks++
 }
}
if(!$checks){throw 'No measurements'}
[pscustomobject]@{Milestones=$Actual.Count;Measurements=$checks}
