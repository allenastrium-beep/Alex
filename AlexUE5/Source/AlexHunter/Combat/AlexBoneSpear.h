#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "AlexBoneSpear.generated.h"

class USphereComponent;
class UStaticMeshComponent;
class UProjectileMovementComponent;
class UNiagaraSystem;

UCLASS()
class ALEXHUNTER_API AAlexBoneSpear : public AActor
{
	GENERATED_BODY()

public:
	AAlexBoneSpear();

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Spear")
	TObjectPtr<USphereComponent> CollisionSphere;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Spear")
	TObjectPtr<UStaticMeshComponent> SpearMesh;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Spear")
	TObjectPtr<UProjectileMovementComponent> ProjectileMovement;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Combat")
	float BaseDamage = 48.0f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Combat")
	float HeadshotCritMultiplier = 1.5f;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "VFX")
	TObjectPtr<UNiagaraSystem> ImpactVFX;

protected:
	virtual void BeginPlay() override;

	UFUNCTION()
	void OnSpearHit(
		UPrimitiveComponent* HitComp,
		AActor* OtherActor,
		UPrimitiveComponent* OtherComp,
		FVector NormalImpulse,
		const FHitResult& Hit);
};
