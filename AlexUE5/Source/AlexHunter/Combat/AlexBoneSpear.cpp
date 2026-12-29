#include "Combat/AlexBoneSpear.h"
#include "AI/AlexBeastCharacter.h"
#include "Components/SphereComponent.h"
#include "Components/StaticMeshComponent.h"
#include "GameFramework/ProjectileMovementComponent.h"
#include "NiagaraFunctionLibrary.h"

AAlexBoneSpear::AAlexBoneSpear()
{
	PrimaryActorTick.bCanEverTick = false;
	InitialLifeSpan = 4.0f;

	CollisionSphere = CreateDefaultSubobject<USphereComponent>(TEXT("CollisionSphere"));
	CollisionSphere->InitSphereRadius(18.0f);
	CollisionSphere->SetCollisionProfileName(TEXT("BlockAllDynamic"));
	SetRootComponent(CollisionSphere);

	SpearMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("SpearMesh"));
	SpearMesh->SetupAttachment(CollisionSphere);
	SpearMesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);

	ProjectileMovement = CreateDefaultSubobject<UProjectileMovementComponent>(TEXT("ProjectileMovement"));
	ProjectileMovement->InitialSpeed = 3400.0f;
	ProjectileMovement->MaxSpeed = 3400.0f;
	ProjectileMovement->bRotationFollowsVelocity = true;
	ProjectileMovement->ProjectileGravityScale = 1.15f;
}

void AAlexBoneSpear::BeginPlay()
{
	Super::BeginPlay();
	if (AActor* Inst = GetInstigator())
	{
		CollisionSphere->IgnoreActorWhenMoving(Inst, true);
	}
	CollisionSphere->OnComponentHit.AddDynamic(this, &AAlexBoneSpear::OnSpearHit);
}

void AAlexBoneSpear::OnSpearHit(
	UPrimitiveComponent* HitComp,
	AActor* OtherActor,
	UPrimitiveComponent* OtherComp,
	FVector NormalImpulse,
	const FHitResult& Hit)
{
	if (!OtherActor || OtherActor == GetInstigator())
	{
		return;
	}

	if (AAlexBeastCharacter* Beast = Cast<AAlexBeastCharacter>(OtherActor))
	{
		if (Beast->bTamed || Beast->SpeciesRowName == FName("wolf"))
		{
			return;
		}

		const FVector HeadLoc = Beast->GetHeadWeakPointLocation();
		const bool bIsCrit = FVector::Dist(Hit.ImpactPoint, HeadLoc) <= 85.0f * Beast->GetActorScale3D().X;
		const float FinalDamage = BaseDamage * (bIsCrit ? HeadshotCritMultiplier : 1.0f);
		Beast->ApplyHuntDamage(FinalDamage, GetInstigator(), bIsCrit);

		if (ImpactVFX)
		{
			UNiagaraFunctionLibrary::SpawnSystemAtLocation(this, ImpactVFX, Hit.ImpactPoint, Hit.ImpactNormal.Rotation());
		}

		Destroy();
		return;
	}

	ProjectileMovement->StopMovementImmediately();
	SetLifeSpan(2.0f);
}
