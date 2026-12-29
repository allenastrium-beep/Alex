#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "AlexRunePortal.generated.h"

class UBoxComponent;
class UStaticMeshComponent;
class UNiagaraComponent;

UCLASS()
class ALEXHUNTER_API AAlexRunePortal : public AActor
{
	GENERATED_BODY()

public:
	AAlexRunePortal();

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Portal")
	TObjectPtr<UStaticMeshComponent> GateArchMesh;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Portal")
	TObjectPtr<UBoxComponent> TriggerVolume;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Portal")
	TObjectPtr<UNiagaraComponent> VortexVFX;

	UPROPERTY(BlueprintReadOnly, Category = "Portal")
	bool bIsActive = false;

	UFUNCTION(BlueprintCallable, Category = "Portal")
	void ActivatePortal();

protected:
	virtual void BeginPlay() override;

	UFUNCTION()
	void OnTriggerBeginOverlap(
		UPrimitiveComponent* OverlappedComp,
		AActor* OtherActor,
		UPrimitiveComponent* OtherComp,
		int32 OtherBodyIndex,
		bool bFromSweep,
		const FHitResult& SweepResult);
};
