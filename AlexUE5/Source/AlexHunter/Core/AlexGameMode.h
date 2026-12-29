#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "AlexGameMode.generated.h"

class AAlexBeastCharacter;
class AAlexRunePortal;

DECLARE_DYNAMIC_MULTICAST_DELEGATE_TwoParams(FOnHuntProgressChanged, int32, CurrentKills, int32, KillQuota);
DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnPortalUnlocked);
DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnCampaignVictory);
DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnPlayerDied);

UCLASS()
class ALEXHUNTER_API AAlexGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AAlexGameMode();

	virtual void BeginPlay() override;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Spawning")
	TSubclassOf<AAlexBeastCharacter> WolfCompanionClass;

	UPROPERTY(BlueprintReadOnly, Category = "Hunt")
	int32 LevelKills = 0;

	UPROPERTY(BlueprintReadOnly, Category = "Hunt")
	int32 LevelQuota = 0;

	UPROPERTY(BlueprintReadOnly, Category = "Hunt")
	bool bPortalOpen = false;

	UPROPERTY(BlueprintAssignable, Category = "Events")
	FOnHuntProgressChanged OnHuntProgressChanged;

	UPROPERTY(BlueprintAssignable, Category = "Events")
	FOnPortalUnlocked OnPortalUnlocked;

	UPROPERTY(BlueprintAssignable, Category = "Events")
	FOnCampaignVictory OnCampaignVictory;

	UPROPERTY(BlueprintAssignable, Category = "Events")
	FOnPlayerDied OnPlayerDied;

	UFUNCTION(BlueprintCallable, Category = "Hunt")
	void NotifyBeastKilled(AAlexBeastCharacter* Beast);

	UFUNCTION(BlueprintCallable, Category = "Hunt")
	void NotifyWolfTamed();

	UFUNCTION(BlueprintCallable, Category = "Hunt")
	void NotifyPlayerDied();

	UFUNCTION(BlueprintCallable, Category = "Hunt")
	void RestartCurrentLevel();

	UFUNCTION(BlueprintCallable, Category = "Hunt")
	void TryEnterPortal();

protected:
	void UnlockPortal();
	void SpawnPersistentWolves();

	FTimerHandle RespawnTimerHandle;
};
