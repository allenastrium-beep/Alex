#include "Character/AlexCharacter.h"
#include "Combat/AlexAttributeSet.h"
#include "Combat/AlexBoneSpear.h"
#include "AI/AlexBeastCharacter.h"
#include "Core/AlexGameInstance.h"
#include "Core/AlexGameMode.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "AbilitySystemComponent.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "Kismet/GameplayStatics.h"

AAlexCharacter::AAlexCharacter()
{
	PrimaryActorTick.bCanEverTick = true;

	bUseControllerRotationPitch = false;
	bUseControllerRotationYaw = false;
	bUseControllerRotationRoll = false;

	GetCharacterMovement()->bOrientRotationToMovement = true;
	GetCharacterMovement()->RotationRate = FRotator(0.0f, 540.0f, 0.0f);
	GetCharacterMovement()->MaxWalkSpeed = WalkSpeed;

	CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
	CameraBoom->SetupAttachment(RootComponent);
	CameraBoom->TargetArmLength = 520.0f;
	CameraBoom->SocketOffset = FVector(0.0f, 50.0f, 70.0f);
	CameraBoom->bUsePawnControlRotation = true;
	CameraBoom->bEnableCameraLag = true;
	CameraBoom->CameraLagSpeed = 10.0f;

	FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));
	FollowCamera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);
	FollowCamera->bUsePawnControlRotation = false;

	AbilitySystemComponent = CreateDefaultSubobject<UAbilitySystemComponent>(TEXT("AbilitySystemComponent"));
	AttributeSet = CreateDefaultSubobject<UAlexAttributeSet>(TEXT("AttributeSet"));
}

void AAlexCharacter::BeginPlay()
{
	Super::BeginPlay();

	if (APlayerController* PC = Cast<APlayerController>(GetController()))
	{
		if (UEnhancedInputLocalPlayerSubsystem* Sub = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(PC->GetLocalPlayer()))
		{
			if (DefaultMappingContext)
			{
				Sub->AddMappingContext(DefaultMappingContext, 0);
			}
		}
	}
}

void AAlexCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
	Super::SetupPlayerInputComponent(PlayerInputComponent);

	if (UEnhancedInputComponent* EIC = Cast<UEnhancedInputComponent>(PlayerInputComponent))
	{
		if (MoveAction)        EIC->BindAction(MoveAction, ETriggerEvent::Triggered, this, &AAlexCharacter::OnMove);
		if (LookAction)        EIC->BindAction(LookAction, ETriggerEvent::Triggered, this, &AAlexCharacter::OnLook);
		if (SprintAction)
		{
			EIC->BindAction(SprintAction, ETriggerEvent::Started, this, &AAlexCharacter::OnSprintStarted);
			EIC->BindAction(SprintAction, ETriggerEvent::Completed, this, &AAlexCharacter::OnSprintCompleted);
		}
		if (DodgeRollAction)   EIC->BindAction(DodgeRollAction, ETriggerEvent::Started, this, &AAlexCharacter::OnDodgeRoll);
		if (MeleeAttackAction) EIC->BindAction(MeleeAttackAction, ETriggerEvent::Started, this, &AAlexCharacter::OnMeleeAttack);
		if (ThrowSpearAction)  EIC->BindAction(ThrowSpearAction, ETriggerEvent::Started, this, &AAlexCharacter::OnThrowSpear);
		if (InteractAction)    EIC->BindAction(InteractAction, ETriggerEvent::Started, this, &AAlexCharacter::OnInteract);
		if (HealAction)        EIC->BindAction(HealAction, ETriggerEvent::Started, this, &AAlexCharacter::OnHeal);
		if (WhistleAction)     EIC->BindAction(WhistleAction, ETriggerEvent::Started, this, &AAlexCharacter::OnWhistle);
	}
}

void AAlexCharacter::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (bIsDead || !AttributeSet)
	{
		return;
	}

	ComboWindowTimer = FMath::Max(0.0f, ComboWindowTimer - DeltaSeconds);
	AttackLockTimer = FMath::Max(0.0f, AttackLockTimer - DeltaSeconds);
	InvulnTimer = FMath::Max(0.0f, InvulnTimer - DeltaSeconds);
	SpearCooldown = FMath::Max(0.0f, SpearCooldown - DeltaSeconds);

	if (bIsRolling)
	{
		RollTimer -= DeltaSeconds;
		if (RollTimer <= 0.0f)
		{
			bIsRolling = false;
		}
	}

	float Stamina = AttributeSet->GetStamina();
	if (Stamina <= 0.5f)
	{
		bSprintExhausted = true;
	}
	else if (bSprintExhausted && Stamina >= 20.0f)
	{
		bSprintExhausted = false;
	}

	const bool bMoving = GetVelocity().SizeSquared2D() > 100.0f;
	const bool bActivelySprinting = bSprintHeld && bMoving && !bIsRolling && AttackLockTimer <= 0.0f && !bSprintExhausted && Stamina > 0.5f;
	GetCharacterMovement()->MaxWalkSpeed = bActivelySprinting ? SprintSpeed : WalkSpeed;

	if (bActivelySprinting)
	{
		AttributeSet->SetStamina(FMath::Max(0.0f, Stamina - 18.0f * DeltaSeconds));
	}
	else if (!bIsRolling && AttackLockTimer <= 0.0f)
	{
		AttributeSet->SetStamina(FMath::Min(AttributeSet->GetMaxStamina(), Stamina + 24.0f * DeltaSeconds));
	}

	const float TargetFOV = (bActivelySprinting || bIsRolling) ? 98.0f : 90.0f;
	FollowCamera->SetFieldOfView(FMath::FInterpTo(FollowCamera->FieldOfView, TargetFOV, DeltaSeconds, 7.0f));
}

void AAlexCharacter::OnMove(const FInputActionValue& Value)
{
	if (bIsDead || AttackLockTimer > 0.0f || !Controller)
	{
		return;
	}
	const FVector2D Axis = Value.Get<FVector2D>();
	const FRotator YawRot(0.0f, Controller->GetControlRotation().Yaw, 0.0f);
	const FVector Forward = FRotationMatrix(YawRot).GetUnitAxis(EAxis::X);
	const FVector Right = FRotationMatrix(YawRot).GetUnitAxis(EAxis::Y);
	AddMovementInput(Forward, Axis.Y);
	AddMovementInput(Right, Axis.X);
}

void AAlexCharacter::OnLook(const FInputActionValue& Value)
{
	const FVector2D Axis = Value.Get<FVector2D>();
	AddControllerYawInput(Axis.X);
	AddControllerPitchInput(Axis.Y);
}

void AAlexCharacter::OnSprintStarted()   { bSprintHeld = true; }
void AAlexCharacter::OnSprintCompleted() { bSprintHeld = false; }

void AAlexCharacter::OnDodgeRoll()
{
	if (bIsDead || bIsRolling || !AttributeSet || AttributeSet->GetStamina() < 22.0f)
	{
		return;
	}
	AttributeSet->SetStamina(AttributeSet->GetStamina() - 22.0f);
	bIsRolling = true;
	RollTimer = 0.42f;
	InvulnTimer = 0.45f;
	AttackLockTimer = 0.0f;

	const FVector Dir = GetLastMovementInputVector().IsNearlyZero() ? GetActorForwardVector() : GetLastMovementInputVector().GetSafeNormal();
	LaunchCharacter(Dir * 1150.0f, true, false);

	if (DodgeRollMontage)
	{
		PlayAnimMontage(DodgeRollMontage);
	}
}

void AAlexCharacter::OnMeleeAttack()
{
	if (bIsDead || bIsRolling || AttackLockTimer > 0.1f || !AttributeSet || AttributeSet->GetStamina() < 12.0f)
	{
		return;
	}

	AttributeSet->SetStamina(AttributeSet->GetStamina() - 12.0f);
	ComboStep = (ComboWindowTimer > 0.0f) ? ((ComboStep % 3) + 1) : 1;
	AttackLockTimer = (ComboStep < 3) ? 0.32f : 0.48f;
	ComboWindowTimer = 0.95f;

	if (ComboMontages.IsValidIndex(ComboStep - 1) && ComboMontages[ComboStep - 1])
	{
		PlayAnimMontage(ComboMontages[ComboStep - 1]);
	}

	const float Reach = (ComboStep < 3) ? 340.0f : 430.0f;
	const float BaseDmg = (ComboStep == 1) ? 34.0f : ((ComboStep == 2) ? 44.0f : 72.0f);
	bool bHitAny = false;

	TArray<AActor*> Beasts;
	UGameplayStatics::GetAllActorsOfClass(this, AAlexBeastCharacter::StaticClass(), Beasts);
	for (AActor* Actor : Beasts)
	{
		AAlexBeastCharacter* Beast = Cast<AAlexBeastCharacter>(Actor);
		if (!Beast || Beast->bIsDead || Beast->bTamed || Beast->SpeciesRowName == FName("wolf"))
		{
			continue;
		}
		const FVector To = Beast->GetActorLocation() - GetActorLocation();
		const float Dist = To.Size2D();
		const float SelfHalfH = GetCapsuleComponent() ? GetCapsuleComponent()->GetScaledCapsuleHalfHeight() : 90.0f;
		const float BeastHalfH = Beast->GetCapsuleComponent() ? Beast->GetCapsuleComponent()->GetScaledCapsuleHalfHeight() : 90.0f;
		const float VerticalGap = FMath::Max(0.0f, FMath::Abs(To.Z) - (SelfHalfH + BeastHalfH));
		if (VerticalGap <= 150.0f && Dist < Reach + 70.0f * Beast->GetActorScale3D().X && FVector::DotProduct(GetActorForwardVector(), To.GetSafeNormal2D()) > 0.15f)
		{
			FHitResult ObstacleHit;
			FCollisionQueryParams TraceParams(SCENE_QUERY_STAT(AlexMeleeLOS), false, this);
			TraceParams.AddIgnoredActor(Beast);
			const FVector Start = GetActorLocation() + FVector(0.0f, 0.0f, 60.0f);
			const FVector End = Beast->GetActorLocation() + FVector(0.0f, 0.0f, 60.0f);
			if (GetWorld()->LineTraceSingleByChannel(ObstacleHit, Start, End, ECC_Visibility, TraceParams))
			{
				continue;
			}
			const bool bIsCrit = (ComboStep == 3) || (Beast->CurrentState == EAlexBeastState::Exhausted);
			const float FinalDmg = BaseDmg * ((Beast->CurrentState == EAlexBeastState::Exhausted) ? 1.35f : 1.0f);
			Beast->ApplyHuntDamage(FinalDmg, this, bIsCrit);
			bHitAny = true;
		}
	}

	if (bHitAny)
	{
		ComboCount++;
		if (UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>())
		{
			GI->BestCombo = FMath::Max(GI->BestCombo, ComboCount);
		}
	}
	else
	{
		ComboCount = 0;
	}
}

void AAlexCharacter::OnThrowSpear()
{
	if (bIsDead || bIsRolling || SpearCooldown > 0.0f || !BoneSpearClass || !AttributeSet || AttributeSet->GetStamina() < 15.0f)
	{
		return;
	}
	AttributeSet->SetStamina(AttributeSet->GetStamina() - 15.0f);
	SpearCooldown = SpearCooldownMax;

	if (ThrowSpearMontage)
	{
		PlayAnimMontage(ThrowSpearMontage);
	}

	const FRotator AimRot = FollowCamera ? FollowCamera->GetComponentRotation() : GetActorRotation();
	const FVector AimDir = AimRot.Vector().GetSafeNormal();
	const FVector MuzzleOrigin = GetActorLocation() + FVector(0.0f, 0.0f, 60.0f);
	FVector SpawnLoc = MuzzleOrigin + AimDir * 110.0f;
	FHitResult WallHit;
	FCollisionQueryParams SpearSpawnTrace(SCENE_QUERY_STAT(AlexSpearSpawn), false, this);
	if (GetWorld()->LineTraceSingleByChannel(WallHit, MuzzleOrigin, SpawnLoc, ECC_Visibility, SpearSpawnTrace))
	{
		const float SafeDist = FMath::Max(0.0f, WallHit.Distance - 16.0f);
		SpawnLoc = MuzzleOrigin + AimDir * SafeDist;
	}
	FActorSpawnParameters Params;
	Params.Instigator = this;
	Params.Owner = this;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
	GetWorld()->SpawnActor<AAlexBoneSpear>(BoneSpearClass, SpawnLoc, AimRot, Params);
}

void AAlexCharacter::OnInteract()
{
	UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>();
	if (!GI || GI->MeatCount <= 0)
	{
		return;
	}

	AAlexBeastCharacter* BestWolf = nullptr;
	float BestDist = 360.0f;
	TArray<AActor*> Beasts;
	UGameplayStatics::GetAllActorsOfClass(this, AAlexBeastCharacter::StaticClass(), Beasts);
	for (AActor* Actor : Beasts)
	{
		AAlexBeastCharacter* Wolf = Cast<AAlexBeastCharacter>(Actor);
		if (!Wolf || Wolf->bIsDead || Wolf->bTamed || Wolf->SpeciesRowName != FName("wolf"))
		{
			continue;
		}
		const float Dist = FVector::Dist(GetActorLocation(), Wolf->GetActorLocation());
		if (Dist < BestDist)
		{
			BestDist = Dist;
			BestWolf = Wolf;
		}
	}

	if (BestWolf)
	{
		GI->MeatCount--;
		BestWolf->SetTamed(true);
		if (AAlexGameMode* GM = GetWorld()->GetAuthGameMode<AAlexGameMode>())
		{
			GM->NotifyWolfTamed();
		}
	}
}

void AAlexCharacter::OnHeal()
{
	UAlexGameInstance* GI = GetGameInstance<UAlexGameInstance>();
	if (bIsDead || !GI || !AttributeSet || GI->MeatCount <= 0 || AttributeSet->GetHealth() >= AttributeSet->GetMaxHealth())
	{
		return;
	}
	GI->MeatCount--;
	AttributeSet->SetHealth(FMath::Min(AttributeSet->GetMaxHealth(), AttributeSet->GetHealth() + 40.0f));
}

void AAlexCharacter::OnWhistle()
{
	if (bIsDead)
	{
		return;
	}
	AAlexBeastCharacter* Target = FindAssistTarget(3500.0f);
	TArray<AActor*> Beasts;
	UGameplayStatics::GetAllActorsOfClass(this, AAlexBeastCharacter::StaticClass(), Beasts);
	for (AActor* Actor : Beasts)
	{
		if (AAlexBeastCharacter* Wolf = Cast<AAlexBeastCharacter>(Actor))
		{
			if (Wolf->bTamed && !Wolf->bIsDead)
			{
				Wolf->RallyToTarget(Target);
			}
		}
	}
}

AAlexBeastCharacter* AAlexCharacter::FindAssistTarget(float MaxRange) const
{
	AAlexBeastCharacter* Best = nullptr;
	float BestScore = FLT_MAX;
	const FVector AimFwd = FollowCamera ? FollowCamera->GetForwardVector().GetSafeNormal2D() : GetActorForwardVector();

	TArray<AActor*> Beasts;
	UGameplayStatics::GetAllActorsOfClass(this, AAlexBeastCharacter::StaticClass(), Beasts);
	for (AActor* Actor : Beasts)
	{
		AAlexBeastCharacter* Beast = Cast<AAlexBeastCharacter>(Actor);
		if (!Beast || Beast->bIsDead || Beast->bTamed || Beast->SpeciesRowName == FName("wolf"))
		{
			continue;
		}
		const FVector To = Beast->GetActorLocation() - GetActorLocation();
		const float Dist = To.Size();
		if (Dist > MaxRange)
		{
			continue;
		}
		const float Dot = FVector::DotProduct(AimFwd, To.GetSafeNormal2D());
		if (Dot < 0.15f)
		{
			continue;
		}
		const float Score = Dist * (1.3f - Dot * 0.5f);
		if (Score < BestScore)
		{
			BestScore = Score;
			Best = Beast;
		}
	}
	return Best;
}

void AAlexCharacter::ReceiveHuntDamage(float Amount)
{
	if (bIsDead || !AttributeSet)
	{
		return;
	}
	if (InvulnTimer > 0.0f)
	{
		if (bIsRolling)
		{
			AttributeSet->SetStamina(FMath::Min(AttributeSet->GetMaxStamina(), AttributeSet->GetStamina() + 28.0f));
		}
		return;
	}

	AttributeSet->SetHealth(FMath::Max(0.0f, AttributeSet->GetHealth() - Amount));
	InvulnTimer = 0.45f;
	ComboCount = 0;

	if (AttributeSet->GetHealth() <= 0.0f)
	{
		bIsDead = true;
		GetCharacterMovement()->DisableMovement();
		if (AAlexGameMode* GM = GetWorld()->GetAuthGameMode<AAlexGameMode>())
		{
			GM->NotifyPlayerDied();
		}
	}
}
