#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "Data/AlexSpeciesData.h"
#include "AlexBeastCharacter.generated.h"

class UDataTable;

UENUM(BlueprintType)
enum class EAlexBeastState : uint8
{
	Wander,
	Telegraph,
	Charge,
	Chase,
	Exhausted,
	Flee,
	Dead
};

UCLASS()
class ALEXHUNTER_API AAlexBeastCharacter : public ACharacter
{
	GENERATED_BODY()

public:
	AAlexBeastCharacter();

	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	TObjectPtr<UDataTable> SpeciesDataTable;

	UPROPERTY(EditAnywhere, BlueprintReadOnly, Category = "Species")
	FName SpeciesRowName = FName("mammoth");

	UPROPERTY(BlueprintReadOnly, Category = "State")
	EAlexBeastState CurrentState = EAlexBeastState::Wander;

	UPROPERTY(BlueprintReadOnly, Category = "State")
	float Health = 120.0f;

	UPROPERTY(BlueprintReadOnly, Category = "State")
	float MaxHealth = 120.0f;

	UPROPERTY(BlueprintReadOnly, Category = "State")
	bool bTamed = false;

	UPROPERTY(BlueprintReadOnly, Category = "State")
	bool bIsBoss = false;

	UPROPERTY(BlueprintReadOnly, Category = "State")
	bool bIsDead = false;

	UPROPERTY(BlueprintReadOnly, Category = "Loot")
	int32 MeatReward = 2;

	UFUNCTION(BlueprintCallable, Category = "Companion")
	void SetTamed(bool bNewTamed);

	UFUNCTION(BlueprintCallable, Category = "Companion")
	void RallyToTarget(AAlexBeastCharacter* Target);

	UFUNCTION(BlueprintPure, Category = "Combat")
	FVector GetHeadWeakPointLocation() const;

	UFUNCTION(BlueprintCallable, Category = "Combat")
	void ApplyHuntDamage(float Amount, AActor* DamageCauser, bool bIsCrit);

protected:
	void InitFromSpeciesTable();
	void TickTamedCompanion(float DeltaSeconds);
	void TickWildBeast(float DeltaSeconds);
	void Die();

	EAlexBeastBehavior Behavior = EAlexBeastBehavior::Charge;
	float BaseMoveSpeed = 620.0f;
	float AttackDamage = 20.0f;
	float AttackRange = 300.0f;
	float TelegraphDuration = 0.85f;
	float ExhaustDuration = 1.8f;
	FName HeadSocketName = TEXT("HeadSocket");

	float StateTimer = 0.0f;
	float AttackCooldown = 0.0f;
	FVector ChargeDirection = FVector::ForwardVector;
	TWeakObjectPtr<AAlexBeastCharacter> RallyTarget;
	bool bRecalling = false;
};
