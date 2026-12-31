#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "Probe.generated.h"
UCLASS()
class AProbeHUD : public AHUD {
 GENERATED_BODY()
 double Next=0;
 int Step=0;
public:
 void DrawHUD() override;
};
UCLASS()
class AProbeMode : public AGameModeBase {
 GENERATED_BODY()
public:
 AProbeMode();
};
