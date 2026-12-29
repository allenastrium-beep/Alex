#pragma once

#include "CoreMinimal.h"
#include "Engine/GameInstance.h"
#include "Data/AlexSpeciesData.h"
#include "AlexGameInstance.generated.h"

USTRUCT(BlueprintType)
struct ALEXHUNTER_API FAlexLevelDefinition
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Level")
	EAlexBiome Biome = EAlexBiome::Camp;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Level")
	FName MapPackageName;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Level")
	FText Title;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Level")
	int32 KillQuota = 0;
};

UCLASS()
class ALEXHUNTER_API UAlexGameInstance : public UGameInstance
{
	GENERATED_BODY()

public:
	UAlexGameInstance();

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Progression")
	TArray<FAlexLevelDefinition> Levels;

	UPROPERTY(BlueprintReadWrite, Category = "Progression")
	int32 CurrentLevelIndex = 0;

	UPROPERTY(BlueprintReadWrite, Category = "Progression")
	int32 MeatCount = 3;

	UPROPERTY(BlueprintReadWrite, Category = "Progression")
	int32 TamedWolves = 0;

	UPROPERTY(BlueprintReadWrite, Category = "Progression")
	int32 TotalKills = 0;

	UPROPERTY(BlueprintReadWrite, Category = "Progression")
	int32 BestCombo = 0;

	UFUNCTION(BlueprintPure, Category = "Progression")
	FAlexLevelDefinition GetCurrentLevel() const;

	UFUNCTION(BlueprintPure, Category = "Progression")
	bool IsLastLevel() const;

	UFUNCTION(BlueprintCallable, Category = "Progression")
	void AdvanceLevel();

	UFUNCTION(BlueprintCallable, Category = "Progression")
	void ResetCampaign();
};
