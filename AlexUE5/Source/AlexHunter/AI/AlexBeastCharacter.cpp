#include "AI/AlexBeastCharacter.h"
#include "AI/AlexBeastAIController.h"
#include "Character/AlexCharacter.h"
#include "Core/AlexGameMode.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Kismet/GameplayStatics.h"

AAlexBeastCharacter::AAlexBeastCharacter()
{
	PrimaryActorTick.bCanEverTick = true;
	AIControllerClass = AAlexBeastAIController::StaticClass();
	AutoPossessAI = EAutoPossessAI::PlacedInWorldOrSpawned;
}

void AAlexBeastCharacter::BeginPlay()
{
	Super::BeginPlay();
	InitFromSpeciesTable();
}

void AAlexBeastCharacter::InitFromSpeciesTable()
{
	if (!SpeciesDataTable)
	{
		return;
	}
	if (const FAlexSpeciesRow* Row = SpeciesDataTable->FindRow<FAlexSpeciesRow>(SpeciesRowName, TEXT("InitFromSpeciesTable")))
	{
		MaxHealth = Row->MaxHealth;
		Health = MaxHealth;
		BaseMoveSpeed = Row->MoveSpeed;
		Behavior = Row->Behavior;
		bIsBoss = Row->bIsBoss;
		AttackDamage = Row->AttackDamage;
		AttackRange = Row->AttackRange;
		TelegraphDuration = Row->TelegraphDuration;
		ExhaustDuration = Row->ExhaustDuration;
		MeatReward = Row->MeatReward;
		HeadSocketName = Row->HeadWeakPointSocket;

		SetActorScale3D(FVector(Row->MeshScale));
		GetCharacterMovement()->MaxWalkSpeed = BaseMoveSpeed;
	}
}

void AAlexBeastCharacter::SetTamed(bool bNewTamed)
{
	bTamed = bNewTamed;
	CurrentState = EAlexBeastState::Wander;
}

void AAlexBeastCharacter::RallyToTarget(AAlexBeastCharacter* Target)
{
	RallyTarget = Target;
	bRecalling = (Target == nullptr);
}

FVector AAlexBeastCharacter::GetHeadWeakPointLocation() const
{
	if (GetMesh() && GetMesh()->DoesSocketExist(HeadSocketName))
	{
		return GetMesh()->GetSocketLocation(HeadSocketName);
	}
	return GetActorLocation() + FVector(0.0f, 0.0f, 130.0f * GetActorScale3D().Z);
}

void AAlexBeastCharacter::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (bIsDead)
	{
		return;
	}
	AttackCooldown = FMath::Max(0.0f, AttackCooldown - DeltaSeconds);

	if (bTamed)
	{
		TickTamedCompanion(DeltaSeconds);
	}
	else
	{
		TickWildBeast(DeltaSeconds);
	}
}

void AAlexBeastCharacter::TickTamedCompanion(float DeltaSeconds)
{
	AAlexCharacter* Player = Cast<AAlexCharacter>(UGameplayStatics::GetPlayerCharacter(this, 0));
	AAlexBeastAIController* AIC = Cast<AAlexBeastAIController>(GetController());
	if (!Player || !AIC)
	{
		return;
	}

	AAlexBeastCharacter* Target = nullptr;
	float EngageRange = 2800.0f;

	if (!bRecalling)
	{
		if (RallyTarget.IsValid() && !RallyTarget->bIsDead)
		{
			Target = RallyTarget.Get();
			EngageRange = 4000.0f;
		}
		else
		{
			RallyTarget.Reset();
		}
	}

	if (Target && FVector::Dist(Target->GetActorLocation(), Player->GetActorLocation()) < EngageRange)
	{
		GetCharacterMovement()->MaxWalkSpeed = BaseMoveSpeed * 1.25f;
		const float Dist = FVector::Dist(GetActorLocation(), Target->GetActorLocation());
		if (Dist > 220.0f * Target->GetActorScale3D().X)
		{
			AIC->MoveToActor(Target, 160.0f);
		}
		else if (AttackCooldown <= 0.0f)
		{
			AttackCooldown = 1.05f;
			Target->ApplyHuntDamage(26.0f, this, false);
		}
		return;
	}

	const FVector FollowPos = Player->GetActorLocation() - Player->GetActorForwardVector() * 300.0f;
	const float FollowDist = FVector::Dist(GetActorLocation(), FollowPos);
	if (bRecalling && FollowDist <= 350.0f)
	{
		bRecalling = false;
	}
	GetCharacterMovement()->MaxWalkSpeed = BaseMoveSpeed * (bRecalling ? 1.45f : 1.15f);
	if (FollowDist > 220.0f)
	{
		AIC->MoveToLocation(FollowPos, 150.0f);
	}
}

void AAlexBeastCharacter::TickWildBeast(float DeltaSeconds)
{
	AAlexCharacter* Player = Cast<AAlexCharacter>(UGameplayStatics::GetPlayerCharacter(this, 0));
	AAlexBeastAIController* AIC = Cast<AAlexBeastAIController>(GetController());
	if (!Player || !AIC)
	{
		return;
	}

	const float DistToPlayer = FVector::Dist(GetActorLocation(), Player->GetActorLocation());
	StateTimer = FMath::Max(0.0f, StateTimer - DeltaSeconds);

	switch (CurrentState)
	{
	case EAlexBeastState::Wander:
		if (Behavior == EAlexBeastBehavior::Charge && DistToPlayer < 2000.0f && AttackCooldown <= 0.0f)
		{
			CurrentState = EAlexBeastState::Telegraph;
			StateTimer = TelegraphDuration;
			AIC->StopMovement();
		}
		else if (Behavior == EAlexBeastBehavior::Predator && DistToPlayer < 2200.0f)
		{
			CurrentState = EAlexBeastState::Chase;
		}
		break;

	case EAlexBeastState::Telegraph:
		ChargeDirection = (Player->GetActorLocation() - GetActorLocation()).GetSafeNormal2D();
		SetActorRotation(ChargeDirection.Rotation());
		if (StateTimer <= 0.0f)
		{
			CurrentState = EAlexBeastState::Charge;
			StateTimer = 1.25f;
			GetCharacterMovement()->MaxWalkSpeed = BaseMoveSpeed * 2.15f;
		}
		break;

	case EAlexBeastState::Charge:
		AddMovementInput(ChargeDirection, 1.0f);
		if (DistToPlayer < AttackRange && AttackCooldown <= 0.0f)
		{
			AttackCooldown = 1.8f;
			Player->ReceiveHuntDamage(AttackDamage);
			CurrentState = EAlexBeastState::Exhausted;
			StateTimer = ExhaustDuration;
			GetCharacterMovement()->MaxWalkSpeed = BaseMoveSpeed;
		}
		else if (StateTimer <= 0.0f)
		{
			CurrentState = EAlexBeastState::Exhausted;
			StateTimer = ExhaustDuration;
			GetCharacterMovement()->MaxWalkSpeed = BaseMoveSpeed;
		}
		break;

	case EAlexBeastState::Chase:
		GetCharacterMovement()->MaxWalkSpeed = BaseMoveSpeed * 1.25f;
		AIC->MoveToActor(Player, AttackRange * 0.7f);
		if (DistToPlayer < AttackRange && AttackCooldown <= 0.0f)
		{
			AttackCooldown = 1.35f;
			Player->ReceiveHuntDamage(AttackDamage);
		}
		else if (DistToPlayer > 3400.0f)
		{
			CurrentState = EAlexBeastState::Wander;
		}
		break;

	case EAlexBeastState::Exhausted:
		if (StateTimer <= 0.0f)
		{
			CurrentState = EAlexBeastState::Wander;
		}
		break;

	default:
		break;
	}
}

void AAlexBeastCharacter::ApplyHuntDamage(float Amount, AActor* DamageCauser, bool bIsCrit)
{
	if (bIsDead || SpeciesRowName == FName("wolf"))
	{
		return;
	}

	Health = FMath::Max(0.0f, Health - Amount);
	if (Behavior == EAlexBeastBehavior::Predator && CurrentState == EAlexBeastState::Wander)
	{
		CurrentState = EAlexBeastState::Chase;
	}
	if (Health <= 0.0f)
	{
		Die();
	}
}

void AAlexBeastCharacter::Die()
{
	bIsDead = true;
	CurrentState = EAlexBeastState::Dead;
	GetCharacterMovement()->DisableMovement();
	SetLifeSpan(4.0f);

	if (AAlexGameMode* GM = GetWorld()->GetAuthGameMode<AAlexGameMode>())
	{
		GM->NotifyBeastKilled(this);
	}
}
