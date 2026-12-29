#include "Core/AlexGameInstance.h"

UAlexGameInstance::UAlexGameInstance()
{
	Levels = {
		{ EAlexBiome::Camp,       FName("/Game/Maps/L_01_BoneCamp"),          FText::FromString(TEXT("骨屋营地 · 微风谷地")), 0 },
		{ EAlexBiome::PolarIce,   FName("/Game/Maps/L_02_PolarIce"),          FText::FromString(TEXT("极地冰原 · 最后冰河纪")), 3 },
		{ EAlexBiome::Mountain,   FName("/Game/Maps/L_03_MountainSnowline"),  FText::FromString(TEXT("高山雪线 · 云巅圣脊")), 3 },
		{ EAlexBiome::Rainforest, FName("/Game/Maps/L_04_EmeraldRainforest"), FText::FromString(TEXT("热带雨林 · 翡翠秘境")), 4 }
	};
}

FAlexLevelDefinition UAlexGameInstance::GetCurrentLevel() const
{
	if (Levels.IsValidIndex(CurrentLevelIndex))
	{
		return Levels[CurrentLevelIndex];
	}
	return FAlexLevelDefinition();
}

bool UAlexGameInstance::IsLastLevel() const
{
	return CurrentLevelIndex >= Levels.Num() - 1;
}

void UAlexGameInstance::AdvanceLevel()
{
	CurrentLevelIndex = FMath::Min(CurrentLevelIndex + 1, Levels.Num() - 1);
	MeatCount = FMath::Max(MeatCount, 2);
}

void UAlexGameInstance::ResetCampaign()
{
	CurrentLevelIndex = 0;
	MeatCount = 3;
	TamedWolves = 0;
	TotalKills = 0;
	BestCombo = 0;
}
