#include "Probe.h"
#include "UnrealClient.h"
#include "GameFramework/PlayerController.h"
#include "Camera/CameraActor.h"
#include "Engine/World.h"
AProbeMode::AProbeMode(){ HUDClass=AProbeHUD::StaticClass(); DefaultPawnClass=nullptr; }
void AProbeHUD::DrawHUD(){
 if(!PlayerOwner || !FParse::Param(FCommandLine::Get(), TEXT("SignalProbe"))) return;
 const double Now=FPlatformTime::Seconds();
 if(!Step){
  auto Camera=GetWorld()->SpawnActor<ACameraActor>(FVector(-154,0,90),FRotator(-11,0,0));
  PlayerOwner->SetViewTarget(Camera);
  Next=Now+2; Step=1;
 }
 if(Now<Next || FScreenshotRequest::IsScreenshotRequested()) return;
 if(Step==1){
  const FString Path=FPaths::ConvertRelativePathToFull(FPaths::ProjectSavedDir()/TEXT("Probe.png"));
  FScreenshotRequest::RequestScreenshot(Path,false,false);
  Next=Now+1; Step=2;
 }else if(Step==2){
  UE_LOG(LogTemp,Display,TEXT("CAPTURE_DONE")); Step=3;
  FPlatformMisc::RequestExit(false);
 }
}
