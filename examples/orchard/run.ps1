param([Parameter(Mandatory)][string]$Work,[string]$Engine,[string]$Sdk,[switch]$Package)
$ErrorActionPreference='Stop'
$skill=Split-Path (Split-Path $PSScriptRoot)
if(Test-Path -LiteralPath $Work){throw 'Choose a fresh sample directory'}
$tools=& "$skill/scripts/ready.ps1" -Engine $Engine -Sdk $Sdk
$root=(New-Item -ItemType Directory -Path $Work).FullName
$p=& "$skill/scripts/new.ps1" -Directory "$root/Orchard" -Name Orchard -Engine $tools.Engine
Copy-Item "$PSScriptRoot/Orchard.*" "$root/Orchard/Source/Orchard"
Add-Content "$root/Orchard/Config/DefaultEngine.ini" 'GlobalDefaultGameMode=/Script/Orchard.OrchardMode' -Encoding ascii
& "$skill/scripts/ue.ps1" $p build -Engine $tools.Engine -Sdk $tools.AutoSDK *> "$root/build.log"
if($Package){
 & "$skill/scripts/ue.ps1" $p package -Engine $tools.Engine -Sdk $tools.AutoSDK -Archive "$root/Dist" *> "$root/package.log"
}
& "$PSScriptRoot/route.ps1" -Project $p -Engine $tools.Engine -Output "$root/QA" -Package:$Package
