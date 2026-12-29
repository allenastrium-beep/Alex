#include "World/AlexRunePortal.h"
#include "Character/AlexCharacter.h"
#include "Core/AlexGameMode.h"
#include "Components/BoxComponent.h"
#include "Components/StaticMeshComponent.h"
#include "NiagaraComponent.h"

AAlexRunePortal::AAlexRunePortal()
{
	PrimaryActorTick.bCanEverTick = false;

	GateArchMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("GateArchMesh"));
	SetRootComponent(GateArchMesh);

	TriggerVolume = CreateDefaultSubobject<UBoxComponent>(TEXT("TriggerVolume"));
	TriggerVolume->SetupAttachment(GateArchMesh);
	TriggerVolume->SetBoxExtent(FVector(260.0f, 340.0f, 360.0f));
	TriggerVolume->SetCollisionProfileName(TEXT("OverlapAllDynamic"));

	VortexVFX = CreateDefaultSubobject<UNiagaraComponent>(TEXT("VortexVFX"));
	VortexVFX->SetupAttachment(GateArchMesh);
	VortexVFX->bAutoActivate = false;
}

void AAlexRunePortal::BeginPlay()
{
	Super::BeginPlay();
	TriggerVolume->OnComponentBeginOverlap.AddDynamic(this, &AAlexRunePortal::OnTriggerBeginOverlap);
}

void AAlexRunePortal::ActivatePortal()
{
	bIsActive = true;
	if (VortexVFX)
	{
		VortexVFX->Activate(true);
	}
}

void AAlexRunePortal::OnTriggerBeginOverlap(
	UPrimitiveComponent* OverlappedComp,
	AActor* OtherActor,
	UPrimitiveComponent* OtherComp,
	int32 OtherBodyIndex,
	bool bFromSweep,
	const FHitResult& SweepResult)
{
	if (!bIsActive || !Cast<AAlexCharacter>(OtherActor))
	{
		return;
	}

	if (AAlexGameMode* GM = GetWorld()->GetAuthGameMode<AAlexGameMode>())
	{
		GM->TryEnterPortal();
	}
}
