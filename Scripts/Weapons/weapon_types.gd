extends RefCounted

enum WeaponId {
	AURA,
	AXE,
	BOOMERANG,
	HOLY_WATER,
	KNIFE,
}

const ICONS: Dictionary = {
	WeaponId.AURA: "res://PNG_Weapons/Icons/Icon_Aura.png",
	WeaponId.AXE: "res://PNG_Weapons/Icons/Icon_Axe.png",
	WeaponId.BOOMERANG: "res://PNG_Weapons/Icons/Icon_Boomerang.png",
	WeaponId.HOLY_WATER: "res://PNG_Weapons/Icons/Icon_Holy_Water.png",
	WeaponId.KNIFE: "res://PNG_Weapons/Icons/Icon_Knife.png",
}

const NAMES: Dictionary = {
	WeaponId.AURA: "Aura",
	WeaponId.AXE: "Machado",
	WeaponId.BOOMERANG: "Bumerangue",
	WeaponId.HOLY_WATER: "Água Benta",
	WeaponId.KNIFE: "Faca",
}

const MAX_LEVEL: int = 7
