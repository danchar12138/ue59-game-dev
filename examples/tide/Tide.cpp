#include "Tide.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "GameFramework/PlayerController.h"
#include "UnrealClient.h"
#include "InputKeyEventArgs.h"
IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, Tide, "Tide");
ATideMode::ATideMode(){ HUDClass=ATideHUD::StaticClass(); DefaultPawnClass=nullptr; }
void ATideHUD::DrawHUD(){
 if(!Canvas || !PlayerOwner) return;
 const double Now=FPlatformTime::Seconds(); if(!Start) Start=Now;
 const float T=Now-Start;
 auto Play=[&](int Key){ if(!Key){State=Moves=0;} else if(State!=5){State^=Key==1?3:Key==2?7:6; ++Moves;} };
 if(PlayerOwner->WasInputKeyJustPressed(EKeys::R)) Play(0);
 if(PlayerOwner->WasInputKeyJustPressed(EKeys::One)) Play(1);
 if(PlayerOwner->WasInputKeyJustPressed(EKeys::Two)) Play(2);
 if(PlayerOwner->WasInputKeyJustPressed(EKeys::Three)) Play(3);
 if(PlayerOwner->WasInputKeyJustPressed(EKeys::Escape)) FPlatformMisc::RequestExit(false);
#if !UE_BUILD_SHIPPING
 if(FParse::Param(FCommandLine::Get(),TEXT("TideQA")) && !FScreenshotRequest::IsScreenshotRequested()){
  const FKey Keys[]={EKeys::R,EKeys::Two,EKeys::R,EKeys::One,EKeys::Three,EKeys::Two,EKeys::R};
  const int Expected[]={0,7,0,3,5,5,0}, Counts[]={0,1,0,1,2,2,0};
  if(Step==0){Next=Now+1; Step=1;}
  if(Now>=Next && Step<=15){
   const int i=(Step-1)/2;
   if(Step==15){UE_LOG(LogTemp,Display,TEXT("TIDE_PASS")); FPlatformMisc::RequestExit(false);}
   else {
    bool down=Step%2!=0;
    PlayerOwner->InputKey(FInputKeyEventArgs(nullptr,FInputDeviceId::CreateFromInternalId(0),Keys[i],down?IE_Pressed:IE_Released,FPlatformTime::Cycles64()));
    if(!down){
     UE_LOG(LogTemp,Display,TEXT("TIDE_STEP %d state=%d moves=%d"),i,State,Moves);
     if(State!=Expected[i] || Moves!=Counts[i]){UE_LOG(LogTemp,Error,TEXT("TIDE_FAIL %d"),i); FPlatformMisc::RequestExit(false); Step=16;return;}
     if(i==0||i==4) FScreenshotRequest::RequestScreenshot(FPaths::ConvertRelativePathToFull(FPaths::ProjectSavedDir()/FString::Printf(TEXT("Tide%d.png"),i)),false,false);
    }
   }
   ++Step; Next=Now+.38;
  }
 }
#endif
 float W=Canvas->SizeX,H=Canvas->SizeY,S=FMath::Min(W/1280,H/720),X=(W-1280*S)/2,Y=(H-720*S)/2;
 using C=FLinearColor; C Ink(.003f,.009f,.023f),Ice(.38f,.83f,.87f),Gold(1,.58f,.18f),White(.87f,.94f,.96f);
 auto Box=[&](float x,float y,float w,float h,C c){DrawRect(c,X+x*S,Y+y*S,w*S,h*S);};
 auto Line=[&](float x,float y,float a,float b,C c,float d){DrawLine(X+x*S,Y+y*S,X+a*S,Y+b*S,c,d*S);};
 auto Dot=[&](float x,float y,int r,C c){for(int i=-r;i<=r;i++){float a=FMath::Sqrt(float(r*r-i*i));Box(x-a,y+i,a*2,1.1f,c);}};
 auto Label=[&](FString text,float x,float y,float k,C c){float w,h;auto font=GEngine->GetLargeFont();GetTextSize(text,w,h,font,k*S); DrawText(text,c,X+x*S-w/2,Y+y*S,font,k*S);};
 DrawRect(Ink,0,0,W,H);
 for(int i=0;i<420;i++){float f=i/420.f;Box(0,i,1280,1.2f,Ink+C(.026f,.14f,.19f,0)*f*f);}
 FRandomStream rng(41);
 for(int i=0;i<145;i++) Box(rng.FRand()*1278,rng.FRand()*330,2,2,C(.6f,.9f,1,rng.FRand()));
 Dot(1044,132,70,C(.96f,.78f,.50f));
 for(int j=0;j<2;j++)for(int i=0;i<1280;i+=2){float y=362+24*j+28*sin(i*.014f+j*2)+15*sin(i*.029f)+6*sin(i*.087f);Box(i,y,2,424-y,j?Ink:C(.012f,.051f,.089f));}
 for(int i=0;i<130;i++)Box(0,420+i,1280,1.2f,Ink+C(.014f,.065f,.1f,0)*(1-i/130.f));
 for(int i=0;i<400;i++){float x=rng.FRand()*1220;Box(x+6*sin(T+i),421+rng.FRand()*116,3+36*rng.FRand(),1.6f,C(.15f,.48f,.6f,rng.FRand()*.32f));}
 for(int i=0;i<3;i++){
  float x=320+i*320; bool on=State&(1<<i); C light=on?Gold:Ice;
  for(int j=0;j<80;j++)Box(x-50+rng.FRand()*80,427+rng.FRand()*86,5+20*rng.FRand(),2,C(light.R,light.G,light.B,rng.FRand()*(on?.73f:.12f)));
  Box(x-68,413,136,14,Ink);Box(x-42,400,84,18,Ink);
  for(int j=0;j<125;j++){float a=18+.085f*j;Box(x-a,280+j,2*a,1.2f,Ink);Box(x+a-6,280+j,6,1.2f,C(.07f,.19f,.22f));}
  Box(x-35,273,70,8,Ink);Box(x-23,235,46,40,Ink);Box(x-17,242,34,26,on?Gold:C(.03f,.13f,.18f));
  for(int j=0;j<23;j++)Box(x-1.3f*j,212+j,j*2.6f,1.2f,Ink);
  Box(x-1,202,2,16,Ink);Box(x-3,321,6,15,light);Box(x-3,364,6,15,light);
  if(on)for(int j=1;j<157;j++)Box(x+j,255-j*.31f,1,j*.62f,C(1,.64f,.26f,.58f*(1-j/157.f)));
  Label(FString::Printf(TEXT("[ %d ]"),i+1),x,546,1.2f,light);
  Label(i==0?TEXT("I + II"):i==1?TEXT("I + II + III"):TEXT("II + III"),x,585,1.12f,White);
 }
 Label(TEXT("T I D E   /   0 1"),640,39,1.36f,White);
 Label(State==5?TEXT("PASSAGE SAFE"):TEXT("LIGHT THE TWO OUTER TOWERS ONLY"),640,98,1.24f,Gold);
 Line(180,643,1100,643,C(.03f,.11f,.15f),1);
 Label(FString::Printf(TEXT("1  2  3    SWITCH         /         R    RESET         /         %02d    MOVES         /         ESC    EXIT"),Moves),640,665,1.07f,Ice);
}
