param([Parameter(Mandatory)][string]$Directory,[Parameter(Mandatory)][ValidatePattern('^[A-Z][A-Za-z0-9]{1,30}$')][string]$Name,[string]$Engine,[switch]$UseEmptyDirectory)
$ErrorActionPreference='Stop'
$exists=Test-Path -LiteralPath $Directory
if($exists -and !$UseEmptyDirectory){throw 'Choose a fresh project directory'}
if($exists){
 $target=Get-Item -LiteralPath $Directory -Force
 if(!$target.PSIsContainer -or ($target.Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Get-ChildItem -LiteralPath $Directory -Force)){throw 'Expected an empty ordinary directory'}
}
$null=& "$PSScriptRoot/ready.ps1" -Engine $Engine
$full=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Directory)
if($full -match '[^\x00-\x7F]'){Write-Warning 'Non-ASCII project path. If MSVC C1083 shows a garbled PCH path, build in an ASCII work directory and test the relocated package.'}
$base=if($exists){$target.FullName}else{(New-Item -ItemType Directory -Path $Directory).FullName}
New-Item -ItemType Directory -Path "$base/Source/$Name","$base/Content","$base/Config" | Out-Null
@"
{"FileVersion":3,"EngineAssociation":"5.9","Modules":[{"Name":"$Name","Type":"Runtime","LoadingPhase":"Default"}],"Plugins":[{"Name":"PythonScriptPlugin","Enabled":true,"TargetAllowList":["Editor"]},{"Name":"AndroidFileServer","Enabled":false}]}
"@ | Set-Content "$base/$Name.uproject" -Encoding ascii
foreach($kind in 'Game','Editor'){
 $target=if($kind -eq 'Game'){$Name}else{"${Name}Editor"}
 @"
using UnrealBuildTool;
public class ${target}Target : TargetRules {
 public ${target}Target(TargetInfo t) : base(t) {
  Type = TargetType.$kind;
  DefaultBuildSettings = BuildSettingsVersion.V8;
  IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_9;
  ExtraModuleNames.Add("$Name");
 }
}
"@ | Set-Content "$base/Source/$target.Target.cs" -Encoding ascii
}
@"
using UnrealBuildTool;
public class $Name : ModuleRules {
 public $Name(ReadOnlyTargetRules t) : base(t) {
  PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
  PublicDependencyModuleNames.AddRange(new [] {"Core","CoreUObject","Engine","InputCore"});
 }
}
"@ | Set-Content "$base/Source/$Name/$Name.Build.cs" -Encoding ascii
@"
#include "CoreMinimal.h"
IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, $Name, "$Name");
"@ | Set-Content "$base/Source/$Name/$Name.cpp" -Encoding ascii
Copy-Item "$PSScriptRoot/../assets/*.ini" "$base/Config"
"$base\$Name.uproject"
