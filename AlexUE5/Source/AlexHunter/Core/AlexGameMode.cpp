#include "Core/AlexGameMode.h"
#include "Core/AlexGameInstance.h"
#include "Character/AlexCharacter.h"
#include "AI/AlexBeastCharacter.h"
#include "World/AlexRunePortal.h"
#include "Kismet/GameplayStatics.h"

AAlexGameMode::AAlexGameMode()
{
	DefaultPawnClass = AAlexCharacter::StaticClass();
	WolfCompanionClass = AAlexBeastCharacter::StaticClass();
}

void AAlexGameMode::BeginPlay()
{
	Super::BeginPlay();

	if (UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>())
	{
		LevelQuota = GI->GetCurrentLevel().KillQuota;
		LevelKills = 0;
		bPortalOpen = false;
		SpawnPersistentWolves();

		if (LevelQuota == 0 && GI->TamedWolves >= 3)
		{
			UnlockPortal();
		}
	}
}

void AAlexGameMode::SpawnPersistentWolves()
{
	UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>();
	if (!GI || !WolfCompanionClass || GI->TamedWolves <= 0)
	{
		return;
	}

	APawn* PlayerPawn = UGameplayStatics::GetPlayerPawn(this, 0);
	const FVector BaseLoc = PlayerPawn ? PlayerPawn->GetActorLocation() : FVector::ZeroVector;

	for (int32 i = 0; i < GI->TamedWolves; ++i)
	{
		const FVector Offset(-320.0f + i * 320.0f, -260.0f, 50.0f);
		const FTransform SpawnTM(FRotator::ZeroRotator, BaseLoc + Offset);
		if (AAlexBeastCharacter* Wolf = GetWorld()->SpawnActorDeferred<AAlexBeastCharacter>(
			WolfCompanionClass, SpawnTM, nullptr, nullptr,
			ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn))
		{
			Wolf->SpeciesRowName = FName("wolf");
			Wolf->SetTamed(true);
			Wolf->FinishSpawning(SpawnTM);
		}
	}
}

void AAlexGameMode::NotifyBeastKilled(AAlexBeastCharacter* Beast)
{
	if (!Beast || Beast->bTamed)
	{
		return;
	}

	++LevelKills;
	if (UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>())
	{
		GI->TotalKills++;
		GI->MeatCount += Beast->MeatReward;
	}

	OnHuntProgressChanged.Broadcast(LevelKills, LevelQuota);

	if (LevelQuota > 0 && LevelKills >= LevelQuota && !bPortalOpen)
	{
		UnlockPortal();
	}
}

void AAlexGameMode::NotifyWolfTamed()
{
	UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>();
	if (!GI)
	{
		return;
	}

	GI->TamedWolves++;
	if (LevelQuota == 0 && GI->TamedWolves >= 3 && !bPortalOpen)
	{
		UnlockPortal();
	}
}

void AAlexGameMode::UnlockPortal()
{
	bPortalOpen = true;

	TArray<AActor*> Portals;
	UGameplayStatics::GetAllActorsOfClass(this, AAlexRunePortal::StaticClass(), Portals);
	for (AActor* Actor : Portals)
	{
		if (AAlexRunePortal* Portal = Cast<AAlexRunePortal>(Actor))
		{
			Portal->ActivatePortal();
		}
	}

	OnPortalUnlocked.Broadcast();
}

void AAlexGameMode::NotifyPlayerDied()
{
	OnPlayerDied.Broadcast();
	if (GetWorld() && !GetWorldTimerManager().IsTimerActive(RespawnTimerHandle))
	{
		GetWorldTimerManager().SetTimer(RespawnTimerHandle, this, &AAlexGameMode::RestartCurrentLevel, 2.5f, false);
	}
}

void AAlexGameMode::RestartCurrentLevel()
{
	GetWorldTimerManager().ClearTimer(RespawnTimerHandle);
	UGameplayStatics::SetGamePaused(this, false);
	if (UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>())
	{
		UGameplayStatics::OpenLevel(this, GI->GetCurrentLevel().MapPackageName);
	}
	else if (GetWorld())
	{
		UGameplayStatics::OpenLevel(this, FName(*GetWorld()->GetName()));
	}
}

void AAlexGameMode::TryEnterPortal()
{
	if (!bPortalOpen)
	{
		return;
	}

	UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>();
	if (!GI)
	{
		return;
	}

	if (GI->IsLastLevel())
	{
		UGameplayStatics::SetGamePaused(this, true);
		OnCampaignVictory.Broadcast();
		return;
	}

	GI->AdvanceLevel();
	UGameplayStatics::OpenLevel(this, GI->GetCurrentLevel().MapPackageName);
}
