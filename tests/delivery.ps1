param([Parameter(Mandatory)][string]$Work)
$ErrorActionPreference='Stop'
$script="$(Split-Path $PSScriptRoot)/scripts/delivery.ps1"
$dir=(New-Item -ItemType Directory -Path $Work).FullName
$manifest="$dir/files.csv"
$from=(New-Item -ItemType Directory "$dir/Source folder").FullName
$to="$dir/Copy"
Set-Content -LiteralPath "$from/[one].bin" 'aa' -Encoding ascii
New-Item -ItemType Directory "$from/Data" | Out-Null
Set-Content "$from/Data/two.bin" 'bb' -Encoding ascii
& $script $from $manifest | Out-Null
Copy-Item -LiteralPath $from -Destination $to -Recurse
if(!(& $script $to $manifest -Verify).Verified){throw 'Relocation failed'}
function Assert-Difference {
 try{& $script $to $manifest -Verify;throw 'Missed change'}catch{if($_.Exception.Message -notlike 'Delivery changed*'){throw}}
}
Set-Content "$to/Data/two.bin" 'cc' -Encoding ascii
Assert-Difference
Copy-Item "$from/Data/two.bin" "$to/Data/two.bin" -Force
Set-Content "$to/extra.bin" 'extra'
Assert-Difference
Move-Item -LiteralPath "$to/extra.bin" -Destination $dir
Move-Item -LiteralPath "$to/[one].bin" -Destination $dir
Assert-Difference
try{& $script $from "$from/inside.csv"; throw 'Accepted internal manifest'}catch{if($_.Exception.Message -notlike 'Keep manifest*'){throw}}
'DELIVERY_TEST_OK'
