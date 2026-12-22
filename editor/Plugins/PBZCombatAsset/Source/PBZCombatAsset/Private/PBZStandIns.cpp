#include "PBZStandIns.h"

// Same defaults as the game's constructor (UHT dump PBZ_WeaponConfigBase.cpp).
UPBZ_WeaponConfigBase::UPBZ_WeaponConfigBase()
{
	SoftCollisionConfig = nullptr;
	TriggerDeviceProperty = nullptr;
	QualityMultiplier = 1.0f;
	ShachiQualityMultiplier = 1.0f;
}

bool UMYS_PakTools::SetFieldFromText(UObject* Object, FName FieldName, const FString& Text)
{
	FProperty* Field = Object ? Object->GetClass()->FindPropertyByName(FieldName) : nullptr;
	if (!Field)
	{
		return false;
	}
	Object->Modify();
	// Errors in the text go to the Output Log (GWarn); a null result means the text did not fit the field.
	return Field->ImportText_InContainer(*Text, Object, Object, PPF_None) != nullptr;
}

FString UMYS_PakTools::GetFieldText(UObject* Object, FName FieldName)
{
	FString Text;
	if (const FProperty* Field = Object ? Object->GetClass()->FindPropertyByName(FieldName) : nullptr)
	{
		// Object as its own delta: values equal to the default print too (pak-2b finding E3).
		Field->ExportText_InContainer(0, Text, Object, Object, Object, PPF_None);
	}
	return Text;
}

bool UMYS_PakTools::IsTagKnown(FName TagName)
{
	return FGameplayTag::RequestGameplayTag(TagName, false).IsValid();
}
