#pragma once

#include "CoreMinimal.h"
#include "Engine/DataTable.h"
#include "AlexSpeciesData.generated.h"

UENUM(BlueprintType)
enum class EAlexBiome : uint8
{
	Camp       UMETA(DisplayName = "Bone Hut Camp"),
	PolarIce   UMETA(DisplayName = "Polar Ice"),
	Mountain   UMETA(DisplayName = "Mountain Snowline"),
	Rainforest UMETA(DisplayName = "Emerald Rainforest")
};

UENUM(BlueprintType)
enum class EAlexBeastBehavior : uint8
{
	Timid    UMETA(DisplayName = "Timid"),
	Charge   UMETA(DisplayName = "Charge"),
	Predator UMETA(DisplayName = "Predator")
};

USTRUCT(BlueprintType)
struct ALEXHUNTER_API FAlexSpeciesRow : public FTableRowBase
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	FText DisplayName;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	float MaxHealth = 120.0f;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	float MoveSpeed = 620.0f;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	float MeshScale = 1.0f;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	EAlexBeastBehavior Behavior = EAlexBeastBehavior::Charge;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	bool bTameable = false;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	bool bIsBoss = false;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Combat")
	float AttackDamage = 20.0f;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Combat")
	float AttackRange = 300.0f;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Combat")
	float TelegraphDuration = 0.85f;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Combat")
	float ExhaustDuration = 1.8f;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Loot")
	int32 MeatReward = 2;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Combat")
	FName HeadWeakPointSocket = TEXT("HeadSocket");
};
