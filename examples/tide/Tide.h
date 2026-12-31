#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "Tide.generated.h"
UCLASS()
class ATideMode : public AGameModeBase {
 GENERATED_BODY()
public:
 ATideMode();
};
UCLASS()
class ATideHUD : public AHUD {
 GENERATED_BODY()
public:
 void DrawHUD() override;
 int32 State=0, Moves=0, Step=0;
 double Start=0, Next=0;
};
