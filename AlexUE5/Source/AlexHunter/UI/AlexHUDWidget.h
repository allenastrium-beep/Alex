#pragma once

#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "AlexHUDWidget.generated.h"

class AAlexBeastCharacter;

UCLASS(Abstract)
class ALEXHUNTER_API UAlexHUDWidget : public UUserWidget
{
	GENERATED_BODY()

public:
	UFUNCTION(BlueprintImplementableEvent, Category = "HUD")
	void UpdatePlayerVitals(float HealthRatio, float StaminaRatio, float SpearReadyRatio, int32 MeatCount, int32 WolfCount);

	UFUNCTION(BlueprintImplementableEvent, Category = "HUD")
	void UpdateBossBar(bool bVisible, const FText& BeastName, float HealthRatio, bool bIsBoss);

	UFUNCTION(BlueprintImplementableEvent, Category = "HUD")
	void UpdateObjective(const FText& BiomeTitle, int32 Kills, int32 Quota, const FText& CompassText);

	UFUNCTION(BlueprintImplementableEvent, Category = "HUD")
	void ShowCombo(int32 ComboCount);

	UFUNCTION(BlueprintImplementableEvent, Category = "HUD")
	void ShowToast(const FText& Message);
};
