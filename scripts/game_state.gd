extends Node

enum Phase {
	TITLE,
	INTRO,
	PLAYING,
	PREP,
	UPGRADE,
	PAUSED,
	GAMEOVER,
	PERK,
}

enum BuildMode {
	NONE,
	SENTRY,
	GATLING,
	ROCKET,
	LASER,
	WIRE,
	MINE,
	WOOD_BARRICADE,
	METAL_BARRICADE,
	SALVAGE,
}

const MAX_SENTRY_TURRETS := 4
const MAX_GATLING_TURRETS := 2
const MAX_ROCKET_TURRETS := 2
const MAX_LASER_TURRETS := 2
const MAX_BARRICADES := 5
const MAX_WIRES := 5

const BASE_TURRET_CAP := MAX_SENTRY_TURRETS + MAX_GATLING_TURRETS + MAX_ROCKET_TURRETS + MAX_LASER_TURRETS
const TURRET_COST_STEP := 15
const REPAIR_COST_RATIO := 0.50
const SALVAGE_REFUND_RATIO := 0.50

const GRENADE_RESTOCK_COST := 10
const AMMO_RESTOCK_COST := 15
const AMMO_RESTOCK_AMOUNT := 56

# Defenses always deploy at full power; weapons and armor start lower and are upgraded with Scrap.
const GEAR_LEVEL := 3
# Set to 3 to sell weapons and armor fully upgraded.
const STARTING_ITEM_LEVEL := 1
const MAX_PERK_RANK := 3
const MAX_ARMOR_LEVEL := 3
const MAX_WEAPON_LEVEL := 3
const SHOP_PHASE_DURATION := 30.0

const GEAR_ORDER := [
	"sentry",
	"gatling",
	"rocket",
	"wire",
	"mine",
	"wood_barricade",
	"metal_barricade",
	"laser",
	"grenade",
]

const GEAR_CATALOG := {
	"sentry": {
		"id": "sentry",
		"name": "Sentry Turret",
		"short": "SENTRY",
		"category": "TURRET",
		"cost": 40,
		"hotkey": "1",
		"build_mode": BuildMode.SENTRY,
		"icon": "res://assets/icons/icon_turret.png",
		"desc": "Balanced rapid-fire automated turret (Max 4).",
	},
	"gatling": {
		"id": "gatling",
		"name": "Twin-Gatling Turret",
		"short": "GATLING",
		"category": "TURRET",
		"cost": 60,
		"hotkey": "2",
		"build_mode": BuildMode.GATLING,
		"icon": "res://assets/icons/icon_gatling.png",
		"desc": "Mid-tier dual minigun that shreds sprinters and swarms (Max 2).",
	},
	"rocket": {
		"id": "rocket",
		"name": "Heavy Rocket Turret",
		"short": "ROCKET",
		"category": "TURRET",
		"cost": 80,
		"hotkey": "3",
		"build_mode": BuildMode.ROCKET,
		"icon": "res://assets/icons/icon_rocket.png",
		"desc": "Bomber turret firing AoE rockets with Brute armor pierce (Max 2).",
	},
	"laser": {
		"id": "laser",
		"name": "Laser Turret",
		"short": "LASER",
		"category": "TURRET",
		"cost": 95,
		"hotkey": "8",
		"build_mode": BuildMode.LASER,
		"icon": "res://assets/icons/icon_laser.png",
		"desc": "Precision plasma beam turret with 100% armor pierce against Juggernauts & Crushers (Max 2).",
	},
	"wire": {
		"id": "wire",
		"name": "Electric Wire",
		"short": "E-WIRE",
		"category": "TRAP",
		"cost": 20,
		"hotkey": "4",
		"build_mode": BuildMode.WIRE,
		"icon": "res://assets/icons/icon_wire.png",
		"desc": "Shocks infected for 3s on touch (lethal to standard zombies). Lasts 3 shocks (Max 5).",
	},
	"mine": {
		"id": "mine",
		"name": "Proximity Landmine",
		"short": "MINE",
		"category": "TRAP",
		"cost": 20,
		"hotkey": "5",
		"build_mode": BuildMode.MINE,
		"icon": "res://assets/icons/icon_mine.png",
		"desc": "Detonates in a lethal blast when infected step near.",
	},
	"wood_barricade": {
		"id": "wood_barricade",
		"name": "Wood Barricade",
		"short": "WOOD",
		"category": "BARRICADE",
		"cost": 15,
		"hotkey": "6",
		"build_mode": BuildMode.WOOD_BARRICADE,
		"icon": "res://assets/icons/icon_wood_barricade.png",
		"desc": "Cheap timber cover that blocks infected & acid spit (Max 5 barricades).",
	},
	"metal_barricade": {
		"id": "metal_barricade",
		"name": "Metal Barricade",
		"short": "METAL",
		"category": "BARRICADE",
		"cost": 30,
		"hotkey": "7",
		"build_mode": BuildMode.METAL_BARRICADE,
		"icon": "res://assets/icons/icon_metal_barricade.png",
		"desc": "Reinforced steel wall with high HP & Brute resistance (Max 5 barricades).",
	},
	"grenade": {
		"id": "grenade",
		"name": "Frag Grenade",
		"short": "FRAG",
		"category": "ORDNANCE",
		"cost": 0,
		"hotkey": "G/RMB",
		"build_mode": BuildMode.NONE,
		"icon": "res://assets/icons/icon_grenade.png",
		"desc": "Throwable AoE explosive that bypasses Brute shields.",
	},
}

const ARMOR_ORDER := [
	"tactical_jacket",
	"heavy_armor",
]

const ARMOR_CATALOG := {
	"tactical_jacket": {
		"id": "tactical_jacket",
		"name": "Tactical Jacket",
		"short": "TAC JACKET",
		"category": "WEARABLE",
		"price": 65,
		"upgrade_costs": [55, 85],
		"icon": "res://assets/icons/icon_tactical_jacket.png",
		"trait": "Light Kevlar Rig (+HP, Damage Red. & +Speed)",
		"levels": [
			{
				"max_hp_bonus": 25.0,
				"damage_reduction": 0.15,
				"move_speed_mult": 1.06,
				"attachment": "Padded Kevlar + Chest Rig",
			},
			{
				"max_hp_bonus": 45.0,
				"damage_reduction": 0.22,
				"move_speed_mult": 1.08,
				"attachment": "Composite Side Plates + Radio",
			},
			{
				"max_hp_bonus": 70.0,
				"damage_reduction": 0.28,
				"move_speed_mult": 1.10,
				"attachment": "Spec-Ops Ceramic Weave + Stim Rig",
			},
		],
	},
	"heavy_armor": {
		"id": "heavy_armor",
		"name": "Heavy Ballistic Armor",
		"short": "HEAVY ARMOR",
		"category": "WEARABLE",
		"price": 120,
		"upgrade_costs": [80, 125],
		"icon": "res://assets/icons/icon_heavy_armor.png",
		"trait": "Heavy Ballistic Plating (+Max HP & High Mitigation)",
		"levels": [
			{
				"max_hp_bonus": 60.0,
				"damage_reduction": 0.32,
				"move_speed_mult": 0.96,
				"attachment": "Steel Trauma Plates + Pauldrons",
			},
			{
				"max_hp_bonus": 95.0,
				"damage_reduction": 0.40,
				"move_speed_mult": 0.98,
				"attachment": "Ceramic-Titanium Double Plating",
			},
			{
				"max_hp_bonus": 140.0,
				"damage_reduction": 0.48,
				"move_speed_mult": 1.00,
				"attachment": "Juggernaut Exo-Rig + Visor Core",
			},
		],
	},
}

const SHOP_ITEMS_ORDER := [
	"pistol",
	"smg",
	"shotgun",
	"ar",
	"lmg",
	"launcher",
	"tactical_jacket",
	"heavy_armor",
	"grenade",
	"sentry",
	"gatling",
	"rocket",
	"laser",
	"wire",
	"mine",
	"wood_barricade",
	"metal_barricade",
]

const WEAPON_ORDER := [
	"pistol",
	"smg",
	"shotgun",
	"ar",
	"lmg",
	"launcher",
]

const WEAPON_CATALOG := {
	"pistol": {
		"id": "pistol",
		"name": "M9 Tactical",
		"short": "M9 PISTOL",
		"category": "PISTOL",
		"slot_type": "secondary",
		"price": 0,
		"upgrade_costs": [40, 65],
		"icon": "res://assets/icons/icon_weapon_pistol.png",
		"sfx": "pistol_shot",
		"sfx_db": -3.5,
		"ammo_pickup_scale": 0.85,
		"trait": "Centered & Rear Shots Crit for +60%",
		"levels": [
			{
				"damage": 26.0,
				"fire_interval": 0.21,
				"mag_size": 15,
				"max_reserve": 90,
				"reload_time": 0.95,
				"spread_deg": 1.2,
				"move_speed_mult": 1.08,
				"ap_ratio": 0.25,
				"bullet_speed": 50.0,
				"knockback": 0.18,
				"recoil_kick": 0.65,
				"shake": 0.065,
				"flash_scale": 0.68,
				"flash_color": Color(1.0, 0.60, 0.14),
				"tracer_color": Color(1.0, 0.58, 0.08, 1.0),
				"tracer_size": Vector3(0.05, 0.05, 0.42),
				"impact_color": Color(0.88, 0.24, 0.16),
				"impact_count": 4,
				"attachment": "Tritium Iron Sights",
			},
			{
				"damage": 34.0,
				"fire_interval": 0.18,
				"mag_size": 18,
				"max_reserve": 108,
				"reload_time": 0.82,
				"spread_deg": 0.9,
				"move_speed_mult": 1.08,
				"ap_ratio": 0.32,
				"bullet_speed": 54.0,
				"knockback": 0.22,
				"recoil_kick": 0.60,
				"shake": 0.065,
				"flash_scale": 0.72,
				"flash_color": Color(1.0, 0.62, 0.14),
				"tracer_color": Color(1.0, 0.60, 0.09, 1.0),
				"tracer_size": Vector3(0.055, 0.055, 0.46),
				"impact_color": Color(0.92, 0.28, 0.18),
				"impact_count": 5,
				"attachment": "Compensator + Ext Mag",
			},
			{
				"damage": 44.0,
				"fire_interval": 0.155,
				"mag_size": 22,
				"max_reserve": 132,
				"reload_time": 0.70,
				"spread_deg": 0.5,
				"move_speed_mult": 1.10,
				"ap_ratio": 0.40,
				"bullet_speed": 58.0,
				"knockback": 0.28,
				"recoil_kick": 0.55,
				"shake": 0.060,
				"flash_scale": 0.56,
				"flash_color": Color(1.0, 0.58, 0.12),
				"tracer_color": Color(1.0, 0.62, 0.10, 1.0),
				"tracer_size": Vector3(0.055, 0.055, 0.50),
				"impact_color": Color(0.96, 0.36, 0.20),
				"impact_count": 6,
				"attachment": "Suppressor + Laser Sight",
			},
		],
	},
	"smg": {
		"id": "smg",
		"name": "PDW-45 Vector",
		"short": "PDW-45 SMG",
		"category": "SMG",
		"slot_type": "both",
		"price": 65,
		"upgrade_costs": [55, 85],
		"icon": "res://assets/icons/icon_weapon_smg.png",
		"sfx": "smg_shot",
		"sfx_db": -5.5,
		"ammo_pickup_scale": 1.35,
		"trait": "Close-Range Shredder: +35% Damage Up Close",
		"levels": [
			{
				"damage": 19.0,
				"fire_interval": 0.095,
				"mag_size": 34,
				"max_reserve": 170,
				"reload_time": 1.15,
				"spread_deg": 4.2,
				"move_speed_mult": 1.04,
				"ap_ratio": 0.20,
				"bullet_speed": 46.0,
				"knockback": 0.12,
				"recoil_kick": 0.55,
				"shake": 0.055,
				"flash_scale": 0.78,
				"flash_color": Color(1.0, 0.58, 0.14),
				"tracer_color": Color(1.0, 0.54, 0.08, 1.0),
				"tracer_size": Vector3(0.055, 0.055, 0.46),
				"impact_color": Color(1.0, 0.58, 0.14),
				"impact_count": 4,
				"attachment": "Reflex Sight + Stick Mag",
			},
			{
				"damage": 24.0,
				"fire_interval": 0.082,
				"mag_size": 42,
				"max_reserve": 210,
				"reload_time": 1.00,
				"spread_deg": 3.3,
				"move_speed_mult": 1.05,
				"ap_ratio": 0.26,
				"bullet_speed": 49.0,
				"knockback": 0.15,
				"recoil_kick": 0.52,
				"shake": 0.055,
				"flash_scale": 0.84,
				"flash_color": Color(1.0, 0.56, 0.12),
				"tracer_color": Color(1.0, 0.56, 0.08, 1.0),
				"tracer_size": Vector3(0.06, 0.06, 0.50),
				"impact_color": Color(1.0, 0.56, 0.12),
				"impact_count": 5,
				"attachment": "Drum Mag + Muzzle Brake",
			},
			{
				"damage": 31.0,
				"fire_interval": 0.070,
				"mag_size": 50,
				"max_reserve": 250,
				"reload_time": 0.85,
				"spread_deg": 2.4,
				"move_speed_mult": 1.06,
				"ap_ratio": 0.32,
				"bullet_speed": 52.0,
				"knockback": 0.18,
				"recoil_kick": 0.48,
				"shake": 0.052,
				"flash_scale": 0.90,
				"flash_color": Color(1.0, 0.54, 0.10),
				"tracer_color": Color(1.0, 0.54, 0.07, 1.0),
				"tracer_size": Vector3(0.065, 0.065, 0.54),
				"impact_color": Color(1.0, 0.54, 0.10),
				"impact_count": 6,
				"attachment": "Vented Shroud + Holo Optic",
			},
		],
	},
	"shotgun": {
		"id": "shotgun",
		"name": "M590 Breacher",
		"short": "M590 SHOTGUN",
		"category": "SHOTGUN",
		"slot_type": "primary",
		"price": 90,
		"upgrade_costs": [70, 105],
		"icon": "res://assets/icons/icon_weapon_shotgun.png",
		"sfx": "shotgun_shot",
		"sfx_db": -2.5,
		"ammo_pickup_scale": 0.35,
		"trait": "8 Pellets: Huge Up Close, Weak Past 6 m",
		"levels": [
			{
				"damage": 16.0,
				"pellets": 8,
				"fire_interval": 0.80,
				"mag_size": 6,
				"max_reserve": 42,
				"reload_time": 1.75,
				"spread_deg": 8.5,
				"move_speed_mult": 0.98,
				"ap_ratio": 0.15,
				"bullet_speed": 46.0,
				"max_range": 11.0,
				"knockback": 0.24,
				"recoil_kick": 1.6,
				"shake": 0.19,
				"flash_scale": 1.35,
				"flash_color": Color(1.0, 0.66, 0.22),
				"tracer_color": Color(1.0, 0.70, 0.24, 1.0),
				"tracer_size": Vector3(0.05, 0.05, 0.30),
				"impact_color": Color(0.90, 0.26, 0.16),
				"impact_count": 3,
				"attachment": "Pump Action + Side Saddle",
			},
			{
				"damage": 20.0,
				"pellets": 8,
				"fire_interval": 0.70,
				"mag_size": 8,
				"max_reserve": 56,
				"reload_time": 1.55,
				"spread_deg": 7.8,
				"move_speed_mult": 0.98,
				"ap_ratio": 0.20,
				"bullet_speed": 46.0,
				"max_range": 11.0,
				"knockback": 0.24,
				"recoil_kick": 1.6,
				"shake": 0.19,
				"flash_scale": 1.45,
				"flash_color": Color(1.0, 0.66, 0.22),
				"tracer_color": Color(1.0, 0.70, 0.24, 1.0),
				"tracer_size": Vector3(0.05, 0.05, 0.30),
				"impact_color": Color(0.90, 0.26, 0.16),
				"impact_count": 3,
				"attachment": "Extended Tube + Muzzle Brake",
			},
			{
				"damage": 25.0,
				"pellets": 8,
				"fire_interval": 0.60,
				"mag_size": 10,
				"max_reserve": 70,
				"reload_time": 1.35,
				"spread_deg": 7.0,
				"move_speed_mult": 0.98,
				"ap_ratio": 0.25,
				"bullet_speed": 46.0,
				"max_range": 11.0,
				"knockback": 0.24,
				"recoil_kick": 1.6,
				"shake": 0.19,
				"flash_scale": 1.55,
				"flash_color": Color(1.0, 0.66, 0.22),
				"tracer_color": Color(1.0, 0.70, 0.24, 1.0),
				"tracer_size": Vector3(0.05, 0.05, 0.30),
				"impact_color": Color(0.90, 0.26, 0.16),
				"impact_count": 3,
				"attachment": "Heat Shield + Holo Sight",
			},
		],
	},
	"ar": {
		"id": "ar",
		"name": "MK-16 Carbine",
		"short": "MK-16 AR",
		"category": "AR",
		"slot_type": "primary",
		"price": 115,
		"upgrade_costs": [75, 115],
		"icon": "res://assets/icons/icon_weapon_ar.png",
		"sfx": "gunshot",
		"sfx_db": -4.5,
		"ammo_pickup_scale": 1.0,
		"trait": "First 3 Shots of a Burst: +25% Damage, No Spread",
		"levels": [
			{
				"damage": 32.0,
				"fire_interval": 0.145,
				"mag_size": 28,
				"max_reserve": 140,
				"reload_time": 1.35,
				"spread_deg": 1.6,
				"move_speed_mult": 1.00,
				"ap_ratio": 0.30,
				"bullet_speed": 52.0,
				"knockback": 0.30,
				"recoil_kick": 0.95,
				"shake": 0.10,
				"flash_scale": 0.98,
				"flash_color": Color(1.0, 0.56, 0.12),
				"tracer_color": Color(1.0, 0.50, 0.06, 1.0),
				"tracer_size": Vector3(0.07, 0.07, 0.62),
				"impact_color": Color(0.85, 0.22, 0.16),
				"impact_count": 5,
				"attachment": "Red-Dot Sight + 5.56 Mag",
			},
			{
				"damage": 41.0,
				"fire_interval": 0.128,
				"mag_size": 34,
				"max_reserve": 170,
				"reload_time": 1.18,
				"spread_deg": 1.1,
				"move_speed_mult": 1.00,
				"ap_ratio": 0.40,
				"bullet_speed": 56.0,
				"knockback": 0.36,
				"recoil_kick": 0.90,
				"shake": 0.10,
				"flash_scale": 1.04,
				"flash_color": Color(1.0, 0.54, 0.10),
				"tracer_color": Color(1.0, 0.50, 0.06, 1.0),
				"tracer_size": Vector3(0.075, 0.075, 0.66),
				"impact_color": Color(0.94, 0.32, 0.18),
				"impact_count": 6,
				"attachment": "Angled Grip + Muzzle Brake",
			},
			{
				"damage": 52.0,
				"fire_interval": 0.112,
				"mag_size": 40,
				"max_reserve": 200,
				"reload_time": 1.02,
				"spread_deg": 0.6,
				"move_speed_mult": 1.02,
				"ap_ratio": 0.50,
				"bullet_speed": 60.0,
				"knockback": 0.44,
				"recoil_kick": 0.85,
				"shake": 0.105,
				"flash_scale": 1.10,
				"flash_color": Color(1.0, 0.52, 0.08),
				"tracer_color": Color(1.0, 0.48, 0.05, 1.0),
				"tracer_size": Vector3(0.08, 0.08, 0.72),
				"impact_color": Color(0.98, 0.45, 0.20),
				"impact_count": 7,
				"attachment": "ACOG Scope + Dual-Mag Clamp",
			},
		],
	},
	"lmg": {
		"id": "lmg",
		"name": "M249 Heavy SAW",
		"short": "M249 LMG",
		"category": "LMG",
		"slot_type": "primary",
		"price": 180,
		"upgrade_costs": [100, 150],
		"icon": "res://assets/icons/icon_weapon_lmg.png",
		"sfx": "lmg_shot",
		"sfx_db": -3.0,
		"ammo_pickup_scale": 1.90,
		"trait": "Suppression: Hits Slow the Infected",
		"levels": [
			{
				"damage": 30.0,
				"fire_interval": 0.115,
				"mag_size": 75,
				"max_reserve": 225,
				"reload_time": 2.25,
				"spread_deg": 3.4,
				"move_speed_mult": 0.92,
				"ap_ratio": 0.45,
				"bullet_speed": 54.0,
				"knockback": 0.65,
				"recoil_kick": 1.25,
				"shake": 0.135,
				"flash_scale": 1.28,
				"flash_color": Color(1.0, 0.58, 0.20),
				"tracer_color": Color(1.0, 0.52, 0.18, 1.0),
				"tracer_size": Vector3(0.09, 0.09, 0.78),
				"impact_color": Color(1.0, 0.55, 0.18),
				"impact_count": 7,
				"attachment": "75rd Box Drum + Bipod",
			},
			{
				"damage": 38.0,
				"fire_interval": 0.102,
				"mag_size": 90,
				"max_reserve": 270,
				"reload_time": 1.95,
				"spread_deg": 2.6,
				"move_speed_mult": 0.94,
				"ap_ratio": 0.58,
				"bullet_speed": 58.0,
				"knockback": 0.80,
				"recoil_kick": 1.18,
				"shake": 0.135,
				"flash_scale": 1.35,
				"flash_color": Color(1.0, 0.62, 0.22),
				"tracer_color": Color(1.0, 0.60, 0.20, 1.0),
				"tracer_size": Vector3(0.095, 0.095, 0.84),
				"impact_color": Color(1.0, 0.65, 0.22),
				"impact_count": 8,
				"attachment": "Twin Drum + Muzzle Booster",
			},
			{
				"damage": 46.0,
				"fire_interval": 0.090,
				"mag_size": 110,
				"max_reserve": 330,
				"reload_time": 1.65,
				"spread_deg": 1.9,
				"move_speed_mult": 0.96,
				"ap_ratio": 0.72,
				"bullet_speed": 62.0,
				"knockback": 1.00,
				"recoil_kick": 1.12,
				"shake": 0.14,
				"flash_scale": 1.44,
				"flash_color": Color(1.0, 0.68, 0.26),
				"tracer_color": Color(1.0, 0.72, 0.26, 1.0),
				"tracer_size": Vector3(0.10, 0.10, 0.90),
				"impact_color": Color(1.0, 0.78, 0.28),
				"impact_count": 9,
				"attachment": "Brass Belt Feed + Thermal Sight",
			},
		],
	},
	"launcher": {
		"id": "launcher",
		"name": "MGL-32 Launcher",
		"short": "MGL-32",
		"category": "LAUNCHER",
		"slot_type": "primary",
		"is_launcher": true,
		"price": 210,
		"upgrade_costs": [125, 185],
		"icon": "res://assets/icons/icon_weapon_launcher.png",
		"sfx": "launcher_shot",
		"sfx_db": -2.5,
		"ammo_pickup_scale": 0.18,
		"trait": "Armor Breaker: Blasts Shatter Plates",
		"levels": [
			{
				"damage": 115.0,
				"fire_interval": 0.92,
				"mag_size": 4,
				"max_reserve": 20,
				"reload_time": 2.10,
				"spread_deg": 1.0,
				"move_speed_mult": 0.91,
				"ap_ratio": 1.0,
				"bullet_speed": 30.0,
				"max_range": 18.0,
				"splash_radius": 3.1,
				"knockback": 2.8,
				"recoil_kick": 1.85,
				"shake": 0.24,
				"flash_scale": 1.45,
				"flash_color": Color(1.0, 0.58, 0.20),
				"tracer_color": Color(1.0, 0.62, 0.22, 1.0),
				"tracer_size": Vector3(0.12, 0.12, 0.65),
				"impact_color": Color(1.0, 0.55, 0.18),
				"impact_count": 10,
				"attachment": "4-Shot Rotary Drum + Iron Sights",
			},
			{
				"damage": 148.0,
				"fire_interval": 0.78,
				"mag_size": 6,
				"max_reserve": 30,
				"reload_time": 1.85,
				"spread_deg": 0.8,
				"move_speed_mult": 0.93,
				"ap_ratio": 1.0,
				"bullet_speed": 33.0,
				"max_range": 20.0,
				"splash_radius": 3.5,
				"knockback": 3.3,
				"recoil_kick": 1.75,
				"shake": 0.25,
				"flash_scale": 1.52,
				"flash_color": Color(1.0, 0.64, 0.22),
				"tracer_color": Color(1.0, 0.68, 0.26, 1.0),
				"tracer_size": Vector3(0.13, 0.13, 0.70),
				"impact_color": Color(1.0, 0.65, 0.22),
				"impact_count": 12,
				"attachment": "6-Shot Cylinder + Reflex Sight",
			},
			{
				"damage": 188.0,
				"fire_interval": 0.65,
				"mag_size": 8,
				"max_reserve": 40,
				"reload_time": 1.60,
				"spread_deg": 0.5,
				"move_speed_mult": 0.95,
				"ap_ratio": 1.0,
				"bullet_speed": 36.0,
				"max_range": 22.0,
				"splash_radius": 4.0,
				"knockback": 3.9,
				"recoil_kick": 1.65,
				"shake": 0.26,
				"flash_scale": 1.60,
				"flash_color": Color(1.0, 0.70, 0.26),
				"tracer_color": Color(1.0, 0.76, 0.30, 1.0),
				"tracer_size": Vector3(0.14, 0.14, 0.76),
				"impact_color": Color(1.0, 0.78, 0.28),
				"impact_count": 14,
				"attachment": "8-Shot HE Drum + Thermal Optic",
			},
		],
	},
}

const UPGRADES := [
	{
		"id": "turret_overclock",
		"title": "Turret Overclock",
		"tag": "DEFENSE",
		"desc": "+30% all turret fire rate and +20% targeting range.",
		"icon": "res://assets/icons/icon_turret.png",
		"capstone": "Meltdown",
		"capstone_desc": "Capstone: another +25% turret fire rate.",
	},
	{
		"id": "reinforced_wire",
		"title": "High-Voltage Coils",
		"tag": "DEFENSE",
		"desc": "+50% electric wire shock damage and stronger 3s stun/slow.",
		"icon": "res://assets/icons/icon_wire.png",
		"capstone": "Arc Field",
		"capstone_desc": "Capstone: another +50% shock damage.",
	},
	{
		"id": "scavenger_kit",
		"title": "Scavenger Kit",
		"tag": "SURVIVAL",
		"desc": "+35 Max HP, heal 50 HP, +25% Ammo Cap, +30% ammo pickups & +20% scrap.",
		"icon": "res://assets/icons/icon_health.png",
		"capstone": "Pack Rat",
		"capstone_desc": "Capstone: another +30% Scrap from every source.",
	},
	{
		"id": "hollow_point",
		"title": "Hollow-Point Rounds",
		"tag": "FIREPOWER",
		"desc": "+30% weapon damage, +18% faster fire rate, and +20% magazine capacity.",
		"icon": "res://assets/icons/icon_wave.png",
		"capstone": "Executioner",
		"capstone_desc": "Capstone: all firearms pierce +35% armor.",
	},
	{
		"id": "tactical_reflexes",
		"title": "Tactical Reflexes",
		"tag": "MOBILITY",
		"desc": "-30% jump cooldown and +15% survivor movement speed.",
		"icon": "res://assets/icons/icon_health.png",
		"capstone": "Ghost Step",
		"capstone_desc": "Capstone: jump invulnerability lasts 0.25s longer.",
	},
	{
		"id": "ap_turrets",
		"title": "Armor-Piercing Sentries",
		"tag": "DEFENSE",
		"desc": "+35% turret damage and sentry rounds pierce 65% of Brute shields.",
		"icon": "res://assets/icons/icon_gatling.png",
		"capstone": "Tungsten Core",
		"capstone_desc": "Capstone: sentry and gatling rounds ignore armor.",
	},
	{
		"id": "demolitions_expert",
		"title": "Demolitions Expert",
		"tag": "ORDNANCE",
		"desc": "+35% Grenade, Landmine & Rocket damage, +20% blast radius, +2 Frags.",
		"icon": "res://assets/icons/icon_grenade.png",
		"capstone": "Big Bang",
		"capstone_desc": "Capstone: another +25% blast radius.",
	},
	{
		"id": "fortress_engineering",
		"title": "Fortress Engineering",
		"tag": "FORTIFICATION",
		"desc": "+40% Wood/Metal Barricade & Turret HP, plus +20% Turret Damage.",
		"icon": "res://assets/icons/icon_metal_barricade.png",
		"capstone": "Bunker Protocol",
		"capstone_desc": "Capstone: another +40% turret and barricade HP.",
	},
	{
		"id": "field_repairs",
		"title": "Salvage & Field Repair",
		"tag": "LOGISTICS",
		"desc": "Restores all defenses to 100% HP, +60 Scrap & Ammo Restock.",
		"icon": "res://assets/icons/icon_scrap.png",
	},
]

const MAP_ORDER := [
	"ruined_intersection",
	"frostbite_plaza",
]

const MAP_CATALOG := {
	"ruined_intersection": {
		"id": "ruined_intersection",
		"name": "Ruined Intersection",
		"short": "RUINED INTERSECTION",
		"tag": "URBAN CROSSROAD",
		"scene": "res://scenes/maps/ruined_intersection.tscn",
		"player_spawn": Vector3(0.0, 0.0, 0.0),
		"wave1_toast": "WAVE 1 — HOLD THE INTERSECTION!",
		"boss_toast": "PLAGUE BEHEMOTH HAS ENTERED THE INTERSECTION!",
		"desc": "Abandoned asphalt crossroad with wrecked sedans, jersey barriers, and sodium streetlamps.",
		"accent": Color(0.95, 0.63, 0.25),
		"intro_lines": [
			{
				"speaker": "PILOT // EAGLE-2",
				"text": "Drop zone's hot — Sector 4 Intersection is crawling with infected. Dropping fast-rope now!",
				"voice": "res://assets/audio/voices/intro_ruined_1.ogg",
				"emotion": "urgent",
			},
			{
				"speaker": "OVERWATCH",
				"text": "Survivor, we have to clear this land and complete the mission. Fortify the crossroads and hold the line!",
				"voice": "res://assets/audio/voices/intro_ruined_2.ogg",
				"emotion": "tactical",
			},
			{
				"speaker": "PILOT // EAGLE-2",
				"text": "Boots on the ground — Eagle-2 pulling out. Good hunting!",
				"voice": "res://assets/audio/voices/intro_ruined_3.ogg",
				"emotion": "hyped",
			},
		],
	},
	"frostbite_plaza": {
		"id": "frostbite_plaza",
		"name": "Frostbite Plaza",
		"short": "FROSTBITE PLAZA",
		"tag": "WINTER HOLIDAY SQUARE",
		"scene": "res://scenes/maps/frostbite_plaza.tscn",
		"player_spawn": Vector3(0.0, 0.0, 3.4),
		"wave1_toast": "WAVE 1 — HOLD FROSTBITE PLAZA!",
		"boss_toast": "PLAGUE BEHEMOTH HAS ENTERED THE PLAZA!",
		"desc": "Snow-dusted cobblestones & icy roads around a lit ruined Christmas tree, market stalls & frosted lamps.",
		"accent": Color(0.46, 0.82, 0.98),
		"intro_lines": [
			{
				"speaker": "PILOT // EAGLE-2",
				"text": "Whiteout closing over Frostbite Plaza — the evac square is overrun. Fast-rope away!",
				"voice": "res://assets/audio/voices/intro_frost_1.ogg",
				"emotion": "urgent",
			},
			{
				"speaker": "OVERWATCH",
				"text": "Survivor, we have to clear this plaza and secure the zone so evac can land. Deploy your defenses!",
				"voice": "res://assets/audio/voices/intro_frost_2.ogg",
				"emotion": "tactical",
			},
			{
				"speaker": "PILOT // EAGLE-2",
				"text": "Touchdown confirmed — pulling up before the blizzard hits. Stay sharp!",
				"voice": "res://assets/audio/voices/intro_frost_3.ogg",
				"emotion": "hyped",
			},
		],
	},
}

const CHARACTER_ORDER := [
	"male",
	"female",
]

const CHARACTER_CATALOG := {
	"male": {
		"id": "male",
		"name": "Male Survivor",
		"short": "MALE",
		"tag": "FACETED SCOUT / CYAN VISOR",
		"model": "res://assets/models/survivor.glb",
	},
	"female": {
		"id": "female",
		"name": "Female Survivor",
		"short": "FEMALE",
		"tag": "SHADOW BLADE / SPEC-OPS",
		"model": "res://assets/models/survivor_female.glb",
	},
}

const SKIN_ORDER := [
	"urban_scavenger",
	"frostbite_parka",
	"bio_ops",
	"night_recon",
]

const SKIN_CATALOG := {
	"urban_scavenger": {
		"id": "urban_scavenger",
		"name": "Urban Scavenger",
		"short": "URBAN",
		"tag": "OLIVE / CHARCOAL / TAN",
		"vest": Color(0.24, 0.28, 0.20),
		"sleeves": Color(0.21, 0.24, 0.19),
		"pants": Color(0.16, 0.17, 0.18),
		"boots": Color(0.11, 0.09, 0.08),
		"pack": Color(0.35, 0.29, 0.21),
		"headgear": Color(0.20, 0.22, 0.20),
		"accent": Color(0.42, 0.29, 0.19),
		"visor": Color(0.38, 0.28, 0.16),
		"visor_emission": Color(0.0, 0.0, 0.0),
		"visor_emission_energy": 0.0,
		"skin": Color(0.58, 0.45, 0.37),
		"hair": Color(0.18, 0.12, 0.09),
		"gun": Color(0.12, 0.13, 0.14),
		"sight": Color(0.95, 0.55, 0.15),
		"ui_primary": Color(0.32, 0.38, 0.26),
		"ui_accent": Color(0.76, 0.54, 0.30),
	},
	"frostbite_parka": {
		"id": "frostbite_parka",
		"name": "Frostbite Parka",
		"short": "FROSTBITE",
		"tag": "WINTER WHITE / ICE BLUE",
		"vest": Color(0.68, 0.73, 0.77),
		"sleeves": Color(0.56, 0.62, 0.68),
		"pants": Color(0.20, 0.24, 0.29),
		"boots": Color(0.12, 0.14, 0.17),
		"pack": Color(0.26, 0.34, 0.42),
		"headgear": Color(0.62, 0.68, 0.74),
		"accent": Color(0.28, 0.56, 0.74),
		"visor": Color(0.25, 0.68, 0.88),
		"visor_emission": Color(0.22, 0.62, 0.84),
		"visor_emission_energy": 0.35,
		"skin": Color(0.60, 0.47, 0.40),
		"hair": Color(0.13, 0.10, 0.10),
		"gun": Color(0.16, 0.19, 0.22),
		"sight": Color(0.35, 0.85, 1.0),
		"ui_primary": Color(0.68, 0.76, 0.82),
		"ui_accent": Color(0.34, 0.78, 0.98),
	},
	"bio_ops": {
		"id": "bio_ops",
		"name": "Bio-Ops Hazmat",
		"short": "BIO-OPS",
		"tag": "HAZARD YELLOW / CHARCOAL",
		"vest": Color(0.66, 0.52, 0.14),
		"sleeves": Color(0.54, 0.44, 0.15),
		"pants": Color(0.14, 0.15, 0.16),
		"boots": Color(0.08, 0.09, 0.09),
		"pack": Color(0.20, 0.22, 0.21),
		"headgear": Color(0.18, 0.19, 0.18),
		"accent": Color(0.72, 0.56, 0.16),
		"visor": Color(0.32, 0.74, 0.28),
		"visor_emission": Color(0.28, 0.70, 0.24),
		"visor_emission_energy": 0.40,
		"skin": Color(0.56, 0.44, 0.36),
		"hair": Color(0.14, 0.11, 0.09),
		"gun": Color(0.12, 0.13, 0.14),
		"sight": Color(0.42, 0.92, 0.30),
		"ui_primary": Color(0.74, 0.58, 0.16),
		"ui_accent": Color(0.40, 0.84, 0.32),
	},
	"night_recon": {
		"id": "night_recon",
		"name": "Night Recon",
		"short": "NIGHT RECON",
		"tag": "MATTE BLACK / CRIMSON",
		"vest": Color(0.11, 0.12, 0.14),
		"sleeves": Color(0.15, 0.16, 0.18),
		"pants": Color(0.09, 0.10, 0.12),
		"boots": Color(0.07, 0.07, 0.08),
		"pack": Color(0.18, 0.19, 0.21),
		"headgear": Color(0.10, 0.11, 0.13),
		"accent": Color(0.54, 0.13, 0.15),
		"visor": Color(0.78, 0.16, 0.18),
		"visor_emission": Color(0.72, 0.14, 0.16),
		"visor_emission_energy": 0.45,
		"skin": Color(0.56, 0.43, 0.36),
		"hair": Color(0.08, 0.08, 0.09),
		"gun": Color(0.10, 0.11, 0.12),
		"sight": Color(0.95, 0.22, 0.22),
		"ui_primary": Color(0.15, 0.16, 0.19),
		"ui_accent": Color(0.86, 0.22, 0.24),
	},
}

signal stats_changed
signal phase_changed(new_phase: Phase)
signal build_mode_changed(new_mode: BuildMode)
signal selected_map_changed(map_id: String)
signal character_appearance_changed(character_id: String, skin_id: String)
signal weapon_changed(weapon_id: String, level: int)
signal weapon_slots_changed
signal armor_changed(armor_id: String, level: int)
signal shop_item_updated(item_id: String)
signal toast_requested(message: String, color: Color)
signal repair_all_defenses_requested
signal defense_stats_changed
signal grenade_thrown_fx

var phase: Phase = Phase.TITLE
var build_mode: BuildMode = BuildMode.NONE
var selected_map_id: String = "ruined_intersection"
var selected_character_id: String = "female"
var selected_skin_id: String = "urban_scavenger"

var wave: int = 1
var score: int = 0
var scrap: int = 85
var last_wave_scrap_bonus: int = 0
var kills: int = 0
var brutes_killed: int = 0
var defenses_built: int = 0
var enemies_remaining: int = 0
var prep_time_left: float = 0.0
var shop_time_left: float = 0.0

# Player stats
var base_max_hp: float = 100.0
var player_max_hp: float = 100.0
var player_hp: float = 100.0
var player_damage: float = 26.0
var player_fire_rate_mult: float = 1.0
var player_speed_mult: float = 1.0
var jump_cooldown_mult: float = 1.0
var scrap_mult: float = 1.0

# Weapon progression & dual-slot loadout (Primary + Secondary)
var primary_weapon_id: String = ""
var secondary_weapon_id: String = "pistol"
var active_weapon_slot: String = "secondary"
var equipped_weapon_id: String = "pistol"
var weapon_state: Dictionary = {}
var weapon_damage_mult: float = 1.0
var weapon_mag_mult: float = 1.0
var weapon_reserve_mult: float = 1.0

# Wearable armor / jacket progression
var equipped_armor_id: String = ""
var armor_state: Dictionary = {}

# Active weapon ammo & reload state
var player_mag_size: int = 15
var player_mag_ammo: int = 15
var player_reserve_ammo: int = 90
var player_max_reserve: int = 90
var ammo_pickup_mult: float = 1.0
var player_reloading: bool = false
var player_reload_progress: float = 0.0
var player_reload_time_left: float = 0.0

# Grenade ammo & cooldown
var grenade_ammo: int = 3
var grenade_cooldown: float = 0.0

# Defense upgrade multipliers (from per-wave field perks)
var turret_fire_rate_mult: float = 1.0
var turret_range_mult: float = 1.0
var turret_damage_mult: float = 1.0
var turret_ap_ratio: float = 0.25
var wire_damage_mult: float = 1.0
var wire_slow_bonus: float = 0.0
var explosive_damage_mult: float = 1.0
var explosive_radius_mult: float = 1.0
var barricade_hp_mult: float = 1.0
var weapon_ap_bonus: float = 0.0
var jump_invuln_bonus: float = 0.0

# Perk id -> rank picked this run
var perk_ranks: Dictionary = {}

# Per-gear purchased stock
var gear_state: Dictionary = {}

# Persistent records
var best_wave: int = 0
var high_score: int = 0
var is_new_record: bool = false
var muted: bool = false
var music_volume: float = 0.80
var sfx_volume: float = 0.85
# Scales camera shake, hit-stop and flinch: 1.0 full, 0.5 low, 0.0 off
var combat_intensity: float = 1.0

var _unsub_auto_save: Callable
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_init_default_gear_state()
	_init_default_weapon_state()
	_init_default_armor_state()
	sync_equipped_weapon_stats(true)
	sync_armor_max_hp(false)
	_load_persistent_records()


func _exit_tree() -> void:
	if _unsub_auto_save.is_valid():
		_unsub_auto_save.call()


func _init_default_gear_state() -> void:
	gear_state = {
		"sentry": {"stock": 0},
		"gatling": {"stock": 0},
		"rocket": {"stock": 0},
		"laser": {"stock": 0},
		"wire": {"stock": 0},
		"mine": {"stock": 0},
		"wood_barricade": {"stock": 0},
		"metal_barricade": {"stock": 0},
		"grenade": {"stock": 0},
	}


func _init_default_weapon_state() -> void:
	primary_weapon_id = ""
	secondary_weapon_id = "pistol"
	active_weapon_slot = "secondary"
	equipped_weapon_id = "pistol"
	weapon_damage_mult = 1.0
	weapon_mag_mult = 1.0
	weapon_reserve_mult = 1.0
	weapon_state = {}
	for wid in WEAPON_ORDER:
		var lv_def: Dictionary = WEAPON_CATALOG[wid]["levels"][STARTING_ITEM_LEVEL - 1]
		var m_sz := int(lv_def["mag_size"])
		var r_sz := int(lv_def["max_reserve"])
		weapon_state[wid] = {
			"owned": (wid == "pistol"),
			"level": STARTING_ITEM_LEVEL,
			"mag_ammo": m_sz,
			"reserve_ammo": r_sz,
		}


func _init_default_armor_state() -> void:
	equipped_armor_id = ""
	armor_state = {}
	for aid in ARMOR_ORDER:
		armor_state[aid] = {
			"owned": false,
			"level": STARTING_ITEM_LEVEL,
		}


func _finite_int(val: Variant, fallback: int) -> int:
	if val is int or val is float:
		var f := float(val)
		if not is_nan(f) and not is_inf(f):
			return int(f)
	return fallback


func _finite_float(val: Variant, fallback: float) -> float:
	if val is int or val is float:
		var f := float(val)
		if not is_nan(f) and not is_inf(f):
			return f
	return fallback


func _load_persistent_records() -> void:
	var res: Dictionary = await PillowfortStorage.get_value("records", null)
	if res.get("ok", false) and res.get("data") is Dictionary:
		var d: Dictionary = res["data"]
		best_wave = maxi(0, _finite_int(d.get("best_wave"), 0))
		high_score = maxi(0, _finite_int(d.get("high_score"), 0))
		muted = bool(d.get("muted", false))
		music_volume = clampf(_finite_float(d.get("music_volume"), 0.80), 0.0, 1.0)
		sfx_volume = clampf(_finite_float(d.get("sfx_volume"), 0.85), 0.0, 1.0)
		var old_default := 1.0 if bool(d.get("screen_shake_enabled", true)) else 0.0
		combat_intensity = clampf(_finite_float(d.get("combat_intensity"), old_default), 0.0, 1.0)
		var saved_char := str(d.get("selected_character_id", "female"))
		if CHARACTER_CATALOG.has(saved_char):
			selected_character_id = saved_char
		var saved_skin := str(d.get("selected_skin_id", "urban_scavenger"))
		if SKIN_CATALOG.has(saved_skin):
			selected_skin_id = saved_skin
	character_appearance_changed.emit(selected_character_id, selected_skin_id)
	stats_changed.emit()


func start_auto_save() -> void:
	if _unsub_auto_save.is_valid():
		return
	if OS.has_feature("web"):
		var bridge := JavaScriptBridge.get_interface("pillowfortGodotBridge")
		if bridge == null or bridge.get("storageSubscribeAutoSave") == null:
			return
	_unsub_auto_save = PillowfortStorage.on_auto_save(func(_reason: String) -> Dictionary:
		best_wave = maxi(best_wave, wave)
		high_score = maxi(high_score, score)
		return {
			"records": {
				"best_wave": best_wave,
				"high_score": high_score,
				"muted": muted,
				"music_volume": music_volume,
				"sfx_volume": sfx_volume,
				"combat_intensity": combat_intensity,
				"selected_character_id": selected_character_id,
				"selected_skin_id": selected_skin_id,
			}
		}
	, {"intervalMs": 12000})


func save_records() -> void:
	best_wave = maxi(best_wave, wave)
	high_score = maxi(high_score, score)
	PillowfortStorage.set_value("records", {
		"best_wave": best_wave,
		"high_score": high_score,
		"muted": muted,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"combat_intensity": combat_intensity,
		"selected_character_id": selected_character_id,
		"selected_skin_id": selected_skin_id,
	})


func cycle_combat_intensity() -> void:
	combat_intensity = 0.5 if combat_intensity >= 1.0 else (0.0 if combat_intensity > 0.0 else 1.0)
	save_records()


func get_combat_intensity_label() -> String:
	return "FULL" if combat_intensity >= 1.0 else ("LOW" if combat_intensity > 0.0 else "OFF")


func reset_run() -> void:
	wave = 1
	score = 0
	scrap = 85
	last_wave_scrap_bonus = 0
	kills = 0
	brutes_killed = 0
	defenses_built = 0
	enemies_remaining = 0
	prep_time_left = 0.0
	shop_time_left = 0.0
	is_new_record = false

	base_max_hp = 100.0
	player_max_hp = 100.0
	player_hp = 100.0
	player_damage = 30.0
	player_fire_rate_mult = 1.0
	player_speed_mult = 1.0
	jump_cooldown_mult = 1.0
	scrap_mult = 1.0

	ammo_pickup_mult = 1.0
	player_reloading = false
	player_reload_progress = 0.0
	player_reload_time_left = 0.0

	grenade_ammo = 3
	grenade_cooldown = 0.0

	turret_fire_rate_mult = 1.0
	turret_range_mult = 1.0
	turret_damage_mult = 1.0
	turret_ap_ratio = 0.25
	wire_damage_mult = 1.0
	wire_slow_bonus = 0.0
	explosive_damage_mult = 1.0
	explosive_radius_mult = 1.0
	barricade_hp_mult = 1.0
	weapon_ap_bonus = 0.0
	jump_invuln_bonus = 0.0
	perk_ranks = {}

	_init_default_gear_state()
	_init_default_weapon_state()
	_init_default_armor_state()
	sync_equipped_weapon_stats(true)
	sync_armor_max_hp(false)
	set_build_mode(BuildMode.NONE)
	weapon_changed.emit(equipped_weapon_id, STARTING_ITEM_LEVEL)
	weapon_slots_changed.emit()
	armor_changed.emit("", STARTING_ITEM_LEVEL)
	stats_changed.emit()


func set_phase(new_phase: Phase) -> void:
	if phase == new_phase:
		return
	phase = new_phase
	if phase != Phase.PLAYING and phase != Phase.PREP:
		set_build_mode(BuildMode.NONE)
	phase_changed.emit(phase)


func set_build_mode(new_mode: BuildMode) -> void:
	if build_mode == new_mode:
		return
	build_mode = new_mode
	build_mode_changed.emit(build_mode)


func set_selected_map(map_id: String) -> void:
	if not MAP_CATALOG.has(map_id):
		return
	if selected_map_id == map_id:
		return
	selected_map_id = map_id
	selected_map_changed.emit(selected_map_id)


func get_selected_map_info() -> Dictionary:
	return MAP_CATALOG.get(selected_map_id, MAP_CATALOG["ruined_intersection"])


func set_selected_character(character_id: String) -> void:
	if not CHARACTER_CATALOG.has(character_id):
		return
	if selected_character_id == character_id:
		return
	selected_character_id = character_id
	character_appearance_changed.emit(selected_character_id, selected_skin_id)
	save_records()


func set_selected_skin(skin_id: String) -> void:
	if not SKIN_CATALOG.has(skin_id):
		return
	if selected_skin_id == skin_id:
		return
	selected_skin_id = skin_id
	character_appearance_changed.emit(selected_character_id, selected_skin_id)
	save_records()


func get_selected_character_info() -> Dictionary:
	return CHARACTER_CATALOG.get(selected_character_id, CHARACTER_CATALOG["male"])


func get_selected_skin_info(skin_id: String = "") -> Dictionary:
	var sid := skin_id if skin_id != "" else selected_skin_id
	return SKIN_CATALOG.get(sid, SKIN_CATALOG["urban_scavenger"])


func get_gear_id_for_mode(mode: BuildMode) -> String:
	match mode:
		BuildMode.SENTRY:
			return "sentry"
		BuildMode.GATLING:
			return "gatling"
		BuildMode.ROCKET:
			return "rocket"
		BuildMode.LASER:
			return "laser"
		BuildMode.WIRE:
			return "wire"
		BuildMode.MINE:
			return "mine"
		BuildMode.WOOD_BARRICADE:
			return "wood_barricade"
		BuildMode.METAL_BARRICADE:
			return "metal_barricade"
		_:
			return ""


func is_turret_gear_id(gid: String) -> bool:
	return gid == "sentry" or gid == "gatling" or gid == "rocket" or gid == "laser"


func is_turret_mode(mode: BuildMode) -> bool:
	return mode == BuildMode.SENTRY or mode == BuildMode.GATLING or mode == BuildMode.ROCKET or mode == BuildMode.LASER


func get_turret_cap() -> int:
	return BASE_TURRET_CAP


func get_turret_cap_for_id(turret_id: String) -> int:
	match turret_id:
		"sentry":
			return MAX_SENTRY_TURRETS
		"gatling":
			return MAX_GATLING_TURRETS
		"rocket":
			return MAX_ROCKET_TURRETS
		"laser":
			return MAX_LASER_TURRETS
		_:
			return 0


func get_active_turret_count() -> int:
	if not is_inside_tree():
		return 0
	var count := 0
	for node in get_tree().get_nodes_in_group("turrets"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			var chp = node.get("hp")
			if chp == null or float(chp) > 0.0:
				count += 1
	return count


func get_active_turret_count_for_id(turret_id: String) -> int:
	if not is_inside_tree():
		return 0
	var count := 0
	for node in get_tree().get_nodes_in_group("turrets"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			var chp = node.get("hp")
			if (chp == null or float(chp) > 0.0) and node.has_method("get_turret_id"):
				if String(node.get_turret_id()) == turret_id:
					count += 1
	return count


func get_active_barricade_count() -> int:
	if not is_inside_tree():
		return 0
	var count := 0
	for node in get_tree().get_nodes_in_group("barricades"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			var chp = node.get("hp")
			if chp == null or float(chp) > 0.0:
				count += 1
	return count


func get_active_wire_count() -> int:
	if not is_inside_tree():
		return 0
	var count := 0
	for node in get_tree().get_nodes_in_group("wire_traps"):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			if node.has_method("is_depleted") and node.is_depleted():
				continue
			count += 1
	return count


func get_gear_limit(gid: String) -> int:
	match gid:
		"sentry":
			return MAX_SENTRY_TURRETS
		"gatling":
			return MAX_GATLING_TURRETS
		"rocket":
			return MAX_ROCKET_TURRETS
		"laser":
			return MAX_LASER_TURRETS
		"wire":
			return MAX_WIRES
		"wood_barricade", "metal_barricade":
			return MAX_BARRICADES
		_:
			return -1


func get_active_count_for_gear(gid: String) -> int:
	match gid:
		"sentry", "gatling", "rocket", "laser":
			return get_active_turret_count_for_id(gid)
		"wire":
			return get_active_wire_count()
		"wood_barricade", "metal_barricade":
			return get_active_barricade_count()
		_:
			return 0


func is_gear_cap_reached(gid: String) -> bool:
	var lim := get_gear_limit(gid)
	if lim < 0:
		return false
	return get_active_count_for_gear(gid) >= lim


func is_mode_cap_reached(mode: BuildMode) -> bool:
	var gid := get_gear_id_for_mode(mode)
	if gid == "":
		return false
	return is_gear_cap_reached(gid)


func get_cap_reached_message(gid: String) -> String:
	var cur := get_active_count_for_gear(gid)
	var lim := get_gear_limit(gid)
	match gid:
		"wood_barricade", "metal_barricade":
			return "Barricade Limit Reached (%d/%d) — Salvage [X] a barricade first!" % [cur, lim]
		"wire":
			return "Electric Wire Limit Reached (%d/%d) — Salvage [X] a wire first!" % [cur, lim]
		_:
			var gname := String(GEAR_CATALOG.get(gid, {}).get("name", "Defense"))
			return "%s Limit Reached (%d/%d) — Salvage [X] one first!" % [gname, cur, lim]


func get_gear_level(_gear_id: String) -> int:
	return GEAR_LEVEL


func get_gear_stock(gear_id: String) -> int:
	if gear_id == "grenade":
		return grenade_ammo
	return maxi(0, int(gear_state.get(gear_id, {}).get("stock", 0)))


func get_total_committed_for_gear(gid: String) -> int:
	if gid == "wood_barricade" or gid == "metal_barricade":
		return get_active_barricade_count() + get_gear_stock("wood_barricade") + get_gear_stock("metal_barricade")
	if gid == "grenade":
		return grenade_ammo
	return get_active_count_for_gear(gid) + get_gear_stock(gid)


func is_gear_purchase_cap_reached(gid: String) -> bool:
	if gid == "grenade":
		return grenade_ammo >= get_grenade_max_ammo()
	var lim := get_gear_limit(gid)
	if lim < 0:
		return false
	return get_total_committed_for_gear(gid) >= lim


func get_gear_buy_cost(gid: String) -> int:
	if gid == "grenade":
		return GRENADE_RESTOCK_COST
	if not GEAR_CATALOG.has(gid):
		return 0
	return int(GEAR_CATALOG[gid]["cost"])


func buy_gear(gid: String) -> bool:
	if not GEAR_CATALOG.has(gid):
		return false
	if gid == "grenade":
		return purchase_grenade_restock()
	if is_gear_purchase_cap_reached(gid):
		return false
	var cost := get_gear_buy_cost(gid)
	if not spend_scrap(cost):
		return false
	if not gear_state.has(gid):
		gear_state[gid] = {"stock": 0}
	gear_state[gid]["stock"] = get_gear_stock(gid) + 1
	shop_item_updated.emit(gid)
	stats_changed.emit()
	return true


func consume_gear_stock(gid: String) -> bool:
	var cur := get_gear_stock(gid)
	if cur <= 0:
		return false
	gear_state[gid]["stock"] = cur - 1
	shop_item_updated.emit(gid)
	stats_changed.emit()
	return true


func get_gear_build_cost(_gid: String) -> int:
	# Applying/deploying purchased defenses is free (0 post-purchase cost).
	return 0


func get_build_cost(_mode: BuildMode) -> int:
	return 0


func get_grenade_max_ammo() -> int:
	return 4 + (get_gear_level("grenade") - 1)


func get_turret_stats(turret_id: String) -> Dictionary:
	var lv := get_gear_level(turret_id)
	var lv_f := float(lv - 1)
	match turret_id:
		"gatling":
			return {
				"range": (11.0 + lv_f * 0.5) * turret_range_mult,
				"fire_interval": maxf(0.06, (0.145 - lv_f * 0.013) / turret_fire_rate_mult),
				"damage": (12.5 + lv_f * 2.5) * turret_damage_mult,
				"max_hp": (165.0 + lv_f * 35.0) * barricade_hp_mult,
				"ap_ratio": turret_ap_ratio,
			}
		"rocket":
			return {
				"range": (14.5 + lv_f * 0.65) * turret_range_mult,
				"fire_interval": maxf(0.55, (1.45 - lv_f * 0.12) / turret_fire_rate_mult),
				"damage": (82.0 + lv_f * 18.0) * turret_damage_mult * explosive_damage_mult,
				"splash_radius": (3.0 + lv_f * 0.25) * explosive_radius_mult,
				"max_hp": (190.0 + lv_f * 40.0) * barricade_hp_mult,
				"ap_ratio": maxf(0.85, turret_ap_ratio),
			}
		"laser":
			return {
				"range": (13.5 + lv_f * 0.65) * turret_range_mult,
				"fire_interval": maxf(0.24, (0.58 - lv_f * 0.055) / turret_fire_rate_mult),
				"damage": (52.0 + lv_f * 13.0) * turret_damage_mult,
				"max_hp": (175.0 + lv_f * 35.0) * barricade_hp_mult,
				"ap_ratio": 1.0,
			}
		_: # sentry
			return {
				"range": (11.5 + lv_f * 0.5) * turret_range_mult,
				"fire_interval": maxf(0.10, (0.35 - lv_f * 0.03) / turret_fire_rate_mult),
				"damage": (19.0 + lv_f * 4.0) * turret_damage_mult,
				"max_hp": (135.0 + lv_f * 30.0) * barricade_hp_mult,
				"ap_ratio": turret_ap_ratio,
			}


func get_wire_stats() -> Dictionary:
	var lv := get_gear_level("wire")
	var lv_f := float(lv - 1)
	return {
		"shock_duration": 3.0,
		"dps": (32.0 + lv_f * 8.0) * wire_damage_mult,
		"slow_factor": maxf(0.06, (0.14 - lv_f * 0.015) - wire_slow_bonus),
		"max_shocks": 3,
	}


func get_mine_stats() -> Dictionary:
	var lv := get_gear_level("mine")
	var lv_f := float(lv - 1)
	return {
		"damage": (135.0 + lv_f * 32.0) * explosive_damage_mult,
		"trigger_radius": 1.15 + lv_f * 0.08,
		"blast_radius": (3.4 + lv_f * 0.32) * explosive_radius_mult,
	}


func get_barricade_stats(barricade_id: String) -> Dictionary:
	var lv := get_gear_level(barricade_id)
	var lv_f := float(lv - 1)
	if barricade_id == "metal_barricade":
		return {
			"max_hp": (460.0 + lv_f * 105.0) * barricade_hp_mult,
			"brute_resist": 0.45, # takes only 45% of Brute smash damage
			"reflect_dmg": 18.0 + lv_f * 6.0,
		}
	return {
		"max_hp": (185.0 + lv_f * 42.0) * barricade_hp_mult,
		"brute_resist": 0.90,
		"reflect_dmg": 0.0,
	}


func get_grenade_stats() -> Dictionary:
	var lv := get_gear_level("grenade")
	var lv_f := float(lv - 1)
	return {
		"damage": (120.0 + lv_f * 35.0) * explosive_damage_mult,
		"blast_radius": (3.6 + lv_f * 0.35) * explosive_radius_mult,
		"max_ammo": get_grenade_max_ammo(),
	}


func get_wave_clear_scrap_bonus(cleared_wave: int) -> int:
	return 15 + maxi(1, cleared_wave) * 5


func add_scrap(amount: int) -> int:
	var gained := maxi(1, int(round(float(amount) * scrap_mult)))
	scrap += gained
	stats_changed.emit()
	return gained


func spend_scrap(amount: int) -> bool:
	if scrap < amount:
		return false
	scrap -= amount
	stats_changed.emit()
	return true


func add_score(points: int) -> void:
	score += points
	if score > high_score:
		high_score = score
		is_new_record = true
	stats_changed.emit()


func heal_player(amount: float) -> void:
	player_hp = minf(player_max_hp, player_hp + amount)
	stats_changed.emit()


func restock_grenades(amount: int) -> int:
	var max_a := get_grenade_max_ammo()
	var before := grenade_ammo
	grenade_ammo = mini(max_a, grenade_ammo + amount)
	stats_changed.emit()
	return grenade_ammo - before


func is_weapon_owned(wid: String) -> bool:
	return bool(weapon_state.get(wid, {}).get("owned", false))


func get_weapon_level(wid: String) -> int:
	return clampi(int(weapon_state.get(wid, {}).get("level", STARTING_ITEM_LEVEL)), 1, MAX_WEAPON_LEVEL)


func get_weapon_buy_cost(wid: String) -> int:
	if not WEAPON_CATALOG.has(wid):
		return 0
	return int(WEAPON_CATALOG[wid].get("price", 0))


# Returns -1 when the item is not owned or already at max level.
func get_weapon_upgrade_cost(wid: String) -> int:
	if not is_weapon_owned(wid):
		return -1
	return _get_next_level_cost(WEAPON_CATALOG[wid], get_weapon_level(wid))


func _get_next_level_cost(catalog_entry: Dictionary, level: int) -> int:
	var costs: Array = catalog_entry.get("upgrade_costs", [])
	if level < 1 or level > costs.size():
		return -1
	return int(costs[level - 1])


func get_weapon_slot_type(wid: String) -> String:
	return String(WEAPON_CATALOG.get(wid, {}).get("slot_type", "primary"))


func get_slot_for_weapon(wid: String) -> String:
	if wid == "":
		return ""
	if primary_weapon_id == wid:
		return "primary"
	if secondary_weapon_id == wid:
		return "secondary"
	return ""


func get_weapon_in_slot(slot: String) -> String:
	if slot == "primary":
		return primary_weapon_id
	if slot == "secondary":
		return secondary_weapon_id
	return ""


func get_inactive_weapon_slot() -> String:
	return "secondary" if active_weapon_slot == "primary" else "primary"


func has_swappable_weapon() -> bool:
	return primary_weapon_id != "" and secondary_weapon_id != "" and primary_weapon_id != secondary_weapon_id


func get_weapon_ammo_pair(wid: String) -> Vector2i:
	if wid == "" or not WEAPON_CATALOG.has(wid):
		return Vector2i.ZERO
	if wid == equipped_weapon_id:
		return Vector2i(player_mag_ammo, player_reserve_ammo)
	var ws: Dictionary = weapon_state.get(wid, {})
	var st := get_weapon_stats(wid)
	return Vector2i(
		clampi(int(ws.get("mag_ammo", int(st["mag_size"]))), 0, int(st["mag_size"])),
		clampi(int(ws.get("reserve_ammo", int(st["max_reserve"]))), 0, int(st["max_reserve"]))
	)


func get_weapon_stats(wid: String = "", override_level: int = -1) -> Dictionary:
	var target_id := wid if (wid != "" and WEAPON_CATALOG.has(wid)) else equipped_weapon_id
	var cat: Dictionary = WEAPON_CATALOG.get(target_id, WEAPON_CATALOG["pistol"])
	var lv := clampi(override_level if override_level > 0 else get_weapon_level(target_id), 1, MAX_WEAPON_LEVEL)
	var levels: Array = cat["levels"]
	var base: Dictionary = levels[lv - 1]
	var is_launcher := bool(cat.get("is_launcher", false))
	var mag := maxi(1, int(round(float(base["mag_size"]) * weapon_mag_mult)))
	var res := maxi(mag, int(round(float(base["max_reserve"]) * weapon_reserve_mult)))
	var dmg := float(base["damage"]) * weapon_damage_mult * (explosive_damage_mult if is_launcher else 1.0)
	var interval := maxf(0.045, float(base["fire_interval"]) / player_fire_rate_mult)
	var splash := float(base.get("splash_radius", 0.0)) * (explosive_radius_mult if is_launcher else 1.0)
	return {
		"id": target_id,
		"name": String(cat["name"]),
		"short": String(cat["short"]),
		"category": String(cat["category"]),
		"slot_type": String(cat.get("slot_type", "primary")),
		"is_launcher": is_launcher,
		"level": lv,
		"damage": dmg,
		"pellets": int(base.get("pellets", 1)),
		"fire_interval": interval,
		"rpm": int(round(60.0 / interval)),
		"mag_size": mag,
		"max_reserve": res,
		"reload_time": float(base["reload_time"]),
		"spread_deg": float(base["spread_deg"]),
		"move_speed_mult": float(base["move_speed_mult"]),
		"ap_ratio": minf(1.0, float(base["ap_ratio"]) + weapon_ap_bonus),
		"bullet_speed": float(base["bullet_speed"]),
		"max_range": float(base.get("max_range", 30.0)),
		"splash_radius": splash,
		"knockback": float(base["knockback"]),
		"recoil_kick": float(base["recoil_kick"]),
		"shake": float(base["shake"]),
		"flash_scale": float(base["flash_scale"]),
		"flash_color": base["flash_color"],
		"tracer_color": base["tracer_color"],
		"tracer_size": base["tracer_size"],
		"impact_color": base["impact_color"],
		"impact_count": int(base["impact_count"]),
		"attachment": String(base["attachment"]),
		"sfx": String(cat["sfx"]),
		"sfx_db": float(cat["sfx_db"]),
		"ammo_pickup_scale": float(cat.get("ammo_pickup_scale", 1.0)),
		"trait": String(cat.get("trait", "")),
	}


func save_active_weapon_ammo() -> void:
	if not weapon_state.has(equipped_weapon_id):
		return
	weapon_state[equipped_weapon_id]["mag_ammo"] = player_mag_ammo
	weapon_state[equipped_weapon_id]["reserve_ammo"] = player_reserve_ammo


func sync_equipped_weapon_stats(refill_mag: bool = false) -> void:
	var st := get_weapon_stats(equipped_weapon_id)
	player_damage = float(st["damage"])
	player_mag_size = int(st["mag_size"])
	player_max_reserve = int(st["max_reserve"])
	var ws: Dictionary = weapon_state.get(equipped_weapon_id, {})
	if refill_mag:
		player_mag_ammo = player_mag_size
		player_reserve_ammo = mini(player_max_reserve, maxi(int(ws.get("reserve_ammo", player_max_reserve)), player_mag_size * 2))
		ws["mag_ammo"] = player_mag_ammo
		ws["reserve_ammo"] = player_reserve_ammo
	else:
		player_mag_ammo = clampi(int(ws.get("mag_ammo", player_mag_size)), 0, player_mag_size)
		player_reserve_ammo = clampi(int(ws.get("reserve_ammo", player_max_reserve)), 0, player_max_reserve)


func _resolve_target_slot_for_weapon(wid: String, preferred_slot: String = "") -> String:
	var stype := get_weapon_slot_type(wid)
	if preferred_slot == "primary" or preferred_slot == "secondary":
		if stype == "both" or stype == preferred_slot:
			return preferred_slot
	if stype == "primary":
		return "primary"
	if stype == "secondary":
		return "secondary"
	# "both" (SMG)
	if primary_weapon_id == "":
		return "primary"
	if secondary_weapon_id == "" or secondary_weapon_id == "pistol":
		return "secondary"
	return "primary"


func _assign_weapon_to_slot(wid: String, target_slot: String) -> void:
	if target_slot == "primary":
		# If SMG was in Primary and player equips a Primary-only weapon, shift SMG down to Secondary!
		if primary_weapon_id != "" and primary_weapon_id != wid and get_weapon_slot_type(primary_weapon_id) == "both":
			secondary_weapon_id = primary_weapon_id
		elif secondary_weapon_id == wid:
			secondary_weapon_id = "pistol" if is_weapon_owned("pistol") else ""
		primary_weapon_id = wid
	else:
		if primary_weapon_id == wid:
			primary_weapon_id = ""
		secondary_weapon_id = wid


func switch_weapon_slot(slot: String) -> bool:
	if slot != "primary" and slot != "secondary":
		return false
	var target_wid := get_weapon_in_slot(slot)
	if target_wid == "" or not WEAPON_CATALOG.has(target_wid) or not is_weapon_owned(target_wid):
		return false
	if active_weapon_slot == slot and equipped_weapon_id == target_wid:
		return true
	save_active_weapon_ammo()
	active_weapon_slot = slot
	equipped_weapon_id = target_wid
	player_reloading = false
	player_reload_progress = 0.0
	player_reload_time_left = 0.0
	sync_equipped_weapon_stats(false)
	weapon_changed.emit(equipped_weapon_id, get_weapon_level(equipped_weapon_id))
	weapon_slots_changed.emit()
	stats_changed.emit()
	return true


func swap_active_weapon() -> bool:
	if not has_swappable_weapon():
		return false
	return switch_weapon_slot(get_inactive_weapon_slot())


func buy_weapon(wid: String, preferred_slot: String = "") -> bool:
	if not WEAPON_CATALOG.has(wid) or is_weapon_owned(wid):
		return false
	var cost := get_weapon_buy_cost(wid)
	if not spend_scrap(cost):
		return false
	save_active_weapon_ammo()
	var st := get_weapon_stats(wid, STARTING_ITEM_LEVEL)
	weapon_state[wid] = {
		"owned": true,
		"level": STARTING_ITEM_LEVEL,
		"mag_ammo": int(st["mag_size"]),
		"reserve_ammo": int(st["max_reserve"]),
	}
	var slot := _resolve_target_slot_for_weapon(wid, preferred_slot)
	_assign_weapon_to_slot(wid, slot)
	active_weapon_slot = slot
	equipped_weapon_id = wid
	player_reloading = false
	player_reload_progress = 0.0
	player_reload_time_left = 0.0
	sync_equipped_weapon_stats(true)
	weapon_changed.emit(equipped_weapon_id, get_weapon_level(equipped_weapon_id))
	weapon_slots_changed.emit()
	stats_changed.emit()
	return true


func equip_weapon(wid: String, preferred_slot: String = "") -> bool:
	if not WEAPON_CATALOG.has(wid) or not is_weapon_owned(wid):
		return false
	var existing_slot := get_slot_for_weapon(wid)
	var target_slot := existing_slot
	if preferred_slot == "primary" or preferred_slot == "secondary":
		var stype := get_weapon_slot_type(wid)
		if stype == "both" or stype == preferred_slot:
			target_slot = preferred_slot
	if target_slot == "":
		target_slot = _resolve_target_slot_for_weapon(wid, preferred_slot)
	if existing_slot == target_slot and equipped_weapon_id == wid and active_weapon_slot == target_slot:
		return true
	save_active_weapon_ammo()
	_assign_weapon_to_slot(wid, target_slot)
	active_weapon_slot = target_slot
	equipped_weapon_id = wid
	player_reloading = false
	player_reload_progress = 0.0
	player_reload_time_left = 0.0
	sync_equipped_weapon_stats(false)
	weapon_changed.emit(equipped_weapon_id, get_weapon_level(equipped_weapon_id))
	weapon_slots_changed.emit()
	stats_changed.emit()
	return true


func upgrade_weapon(wid: String) -> bool:
	var cost := get_weapon_upgrade_cost(wid)
	if cost < 0 or not spend_scrap(cost):
		return false
	save_active_weapon_ammo()
	var old_reserve := int(get_weapon_stats(wid)["max_reserve"])
	var ws: Dictionary = weapon_state[wid]
	ws["level"] = get_weapon_level(wid) + 1
	var st := get_weapon_stats(wid)
	ws["mag_ammo"] = int(st["mag_size"])
	ws["reserve_ammo"] = mini(int(st["max_reserve"]), int(ws["reserve_ammo"]) + int(st["max_reserve"]) - old_reserve)
	if wid == equipped_weapon_id:
		player_reloading = false
		player_reload_progress = 0.0
		player_reload_time_left = 0.0
		sync_equipped_weapon_stats(false)
		weapon_changed.emit(wid, get_weapon_level(wid))
	shop_item_updated.emit(wid)
	stats_changed.emit()
	return true


func get_ammo_restock_amount(wid: String = "") -> int:
	var target_id := wid if (wid != "" and WEAPON_CATALOG.has(wid)) else equipped_weapon_id
	var st := get_weapon_stats(target_id)
	var m_sz := int(st["mag_size"])
	var r_max := int(st["max_reserve"])
	if bool(st.get("is_launcher", false)):
		return maxi(m_sz * 2, int(ceil(float(r_max) * 0.45)))
	return maxi(30, m_sz * 2)


func _add_ammo_to_weapon(wid: String, raw_amount: int) -> int:
	if wid == "" or not WEAPON_CATALOG.has(wid) or not is_weapon_owned(wid):
		return 0
	var st := get_weapon_stats(wid)
	var w_scale := float(st.get("ammo_pickup_scale", 1.0))
	var scaled := maxi(1, int(round(float(raw_amount) * ammo_pickup_mult * w_scale)))
	var m_sz := int(st["mag_size"])
	var r_max := int(st["max_reserve"])
	if wid == equipped_weapon_id:
		var before := player_reserve_ammo
		player_reserve_ammo = mini(r_max, player_reserve_ammo + scaled)
		var gained := player_reserve_ammo - before
		if gained == 0 and player_mag_ammo < m_sz:
			var mag_before := player_mag_ammo
			player_mag_ammo = mini(m_sz, player_mag_ammo + scaled)
			gained = player_mag_ammo - mag_before
		save_active_weapon_ammo()
		return gained
	var ws: Dictionary = weapon_state.get(wid, {})
	var cur_res := int(ws.get("reserve_ammo", 0))
	var new_res := mini(r_max, cur_res + scaled)
	var gained_other := new_res - cur_res
	ws["reserve_ammo"] = new_res
	if gained_other == 0:
		var cur_mag := int(ws.get("mag_ammo", m_sz))
		var new_mag := mini(m_sz, cur_mag + scaled)
		gained_other = new_mag - cur_mag
		ws["mag_ammo"] = new_mag
	return gained_other


func add_ammo(amount: int) -> int:
	var gained := _add_ammo_to_weapon(equipped_weapon_id, amount)
	var holstered_id := get_weapon_in_slot(get_inactive_weapon_slot())
	if holstered_id != "" and holstered_id != equipped_weapon_id:
		gained += _add_ammo_to_weapon(holstered_id, maxi(1, int(round(float(amount) * 0.5))))
	stats_changed.emit()
	return gained


func refill_ammo_between_waves() -> void:
	player_reloading = false
	player_reload_progress = 0.0
	player_reload_time_left = 0.0
	for wid in WEAPON_ORDER:
		if is_weapon_owned(wid):
			var st := get_weapon_stats(wid)
			var m_sz := int(st["mag_size"])
			var r_max := int(st["max_reserve"])
			var cur_res := int(weapon_state[wid].get("reserve_ammo", 0))
			weapon_state[wid]["mag_ammo"] = m_sz
			weapon_state[wid]["reserve_ammo"] = mini(r_max, maxi(cur_res + m_sz * 2, m_sz * 3))
	sync_equipped_weapon_stats(true)
	stats_changed.emit()


func is_any_carried_weapon_needing_ammo() -> bool:
	if player_reserve_ammo < player_max_reserve or player_mag_ammo < player_mag_size:
		return true
	var other_id := get_weapon_in_slot(get_inactive_weapon_slot())
	if other_id != "" and other_id != equipped_weapon_id:
		var st := get_weapon_stats(other_id)
		var pair := get_weapon_ammo_pair(other_id)
		if pair.x < int(st["mag_size"]) or pair.y < int(st["max_reserve"]):
			return true
	return false


func purchase_ammo_restock() -> bool:
	if not is_any_carried_weapon_needing_ammo():
		return false
	if not spend_scrap(AMMO_RESTOCK_COST):
		return false
	player_mag_ammo = player_mag_size
	player_reserve_ammo = mini(player_max_reserve, player_reserve_ammo + get_ammo_restock_amount(equipped_weapon_id))
	save_active_weapon_ammo()
	var other_id := get_weapon_in_slot(get_inactive_weapon_slot())
	if other_id != "" and other_id != equipped_weapon_id and weapon_state.has(other_id):
		var ost := get_weapon_stats(other_id)
		var m_sz := int(ost["mag_size"])
		var r_max := int(ost["max_reserve"])
		weapon_state[other_id]["mag_ammo"] = m_sz
		weapon_state[other_id]["reserve_ammo"] = mini(r_max, int(weapon_state[other_id].get("reserve_ammo", 0)) + get_ammo_restock_amount(other_id))
	stats_changed.emit()
	return true


func purchase_grenade_restock() -> bool:
	if grenade_ammo >= get_grenade_max_ammo():
		return false
	if not spend_scrap(GRENADE_RESTOCK_COST):
		return false
	restock_grenades(1)
	shop_item_updated.emit("grenade")
	return true


func is_armor_owned(aid: String) -> bool:
	return bool(armor_state.get(aid, {}).get("owned", false))


func get_armor_level(aid: String) -> int:
	return clampi(int(armor_state.get(aid, {}).get("level", STARTING_ITEM_LEVEL)), 1, MAX_ARMOR_LEVEL)


func get_armor_buy_cost(aid: String) -> int:
	return int(ARMOR_CATALOG.get(aid, {}).get("price", 0))


func get_armor_upgrade_cost(aid: String) -> int:
	if not is_armor_owned(aid):
		return -1
	return _get_next_level_cost(ARMOR_CATALOG[aid], get_armor_level(aid))


func get_armor_stats(aid: String = "", override_level: int = -1) -> Dictionary:
	var target_id := aid if (aid != "" and ARMOR_CATALOG.has(aid)) else equipped_armor_id
	if target_id == "" or not ARMOR_CATALOG.has(target_id):
		return {
			"id": "",
			"name": "None",
			"level": 0,
			"max_hp_bonus": 0.0,
			"damage_reduction": 0.0,
			"move_speed_mult": 1.0,
			"attachment": "",
		}
	var cat: Dictionary = ARMOR_CATALOG[target_id]
	var lv := clampi(override_level if override_level > 0 else get_armor_level(target_id), 1, MAX_ARMOR_LEVEL)
	var levels: Array = cat["levels"]
	var base: Dictionary = levels[lv - 1]
	return {
		"id": target_id,
		"name": String(cat["name"]),
		"short": String(cat["short"]),
		"category": String(cat["category"]),
		"level": lv,
		"max_hp_bonus": float(base["max_hp_bonus"]),
		"damage_reduction": float(base["damage_reduction"]),
		"move_speed_mult": float(base["move_speed_mult"]),
		"attachment": String(base["attachment"]),
		"trait": String(cat.get("trait", "")),
	}


func get_armor_max_hp_bonus() -> float:
	if equipped_armor_id == "":
		return 0.0
	return float(get_armor_stats(equipped_armor_id).get("max_hp_bonus", 0.0))


func get_armor_damage_reduction() -> float:
	if equipped_armor_id == "":
		return 0.0
	return float(get_armor_stats(equipped_armor_id).get("damage_reduction", 0.0))


func get_armor_speed_mult() -> float:
	if equipped_armor_id == "":
		return 1.0
	return float(get_armor_stats(equipped_armor_id).get("move_speed_mult", 1.0))


func sync_armor_max_hp(heal_delta: bool = true) -> void:
	var old_max := player_max_hp
	var new_max := base_max_hp + get_armor_max_hp_bonus()
	player_max_hp = maxf(25.0, new_max)
	if heal_delta and player_max_hp > old_max:
		player_hp = minf(player_max_hp, player_hp + (player_max_hp - old_max))
	else:
		player_hp = minf(player_max_hp, player_hp)


func buy_armor(aid: String) -> bool:
	if not ARMOR_CATALOG.has(aid) or is_armor_owned(aid):
		return false
	var cost := get_armor_buy_cost(aid)
	if not spend_scrap(cost):
		return false
	armor_state[aid] = {"owned": true, "level": STARTING_ITEM_LEVEL}
	equipped_armor_id = aid
	sync_armor_max_hp(true)
	armor_changed.emit(equipped_armor_id, STARTING_ITEM_LEVEL)
	shop_item_updated.emit(aid)
	stats_changed.emit()
	return true


func equip_armor(aid: String) -> bool:
	if not ARMOR_CATALOG.has(aid) or not is_armor_owned(aid):
		return false
	if equipped_armor_id == aid:
		return true
	equipped_armor_id = aid
	sync_armor_max_hp(true)
	armor_changed.emit(equipped_armor_id, get_armor_level(aid))
	shop_item_updated.emit(aid)
	stats_changed.emit()
	return true


func upgrade_armor(aid: String) -> bool:
	var cost := get_armor_upgrade_cost(aid)
	if cost < 0 or not spend_scrap(cost):
		return false
	armor_state[aid]["level"] = get_armor_level(aid) + 1
	if aid == equipped_armor_id:
		sync_armor_max_hp(true)
		armor_changed.emit(aid, get_armor_level(aid))
	shop_item_updated.emit(aid)
	stats_changed.emit()
	return true


func get_shop_item_info(item_id: String) -> Dictionary:
	if WEAPON_CATALOG.has(item_id):
		var cat: Dictionary = WEAPON_CATALOG[item_id]
		var owned := is_weapon_owned(item_id)
		var equipped := (equipped_weapon_id == item_id)
		var assigned_slot := get_slot_for_weapon(item_id)
		var slot_type := get_weapon_slot_type(item_id)
		var slot_cap := "PRI/SEC" if slot_type == "both" else slot_type.to_upper()
		var lv := get_weapon_level(item_id)
		var st := get_weapon_stats(item_id, lv)
		var buy_cost := get_weapon_buy_cost(item_id)
		var p_label := ""
		var p_cost := 0
		var can_p := false
		if not owned:
			p_label = "BUY (%d)" % buy_cost
			p_cost = buy_cost
			can_p = scrap >= buy_cost
		elif equipped:
			p_label = "%s ACTIVE" % (assigned_slot.to_upper() if assigned_slot != "" else "EQUIPPED")
			can_p = false
		elif assigned_slot != "":
			p_label = "SWAP TO %s" % assigned_slot.to_upper()
			can_p = true
		else:
			p_label = "EQUIP (%s)" % slot_cap
			can_p = true

		var up_cost := get_weapon_upgrade_cost(item_id)
		var s_label := ""
		if up_cost >= 0:
			s_label = "UPGRADE TO LV %d (%d)" % [lv + 1, up_cost]
		elif owned:
			s_label = "MAX LEVEL"
		var s_cost := maxi(0, up_cost)
		var can_s := up_cost >= 0 and scrap >= up_cost

		var stats_line := ""
		if bool(st.get("is_launcher", false)):
			stats_line = "BLAST %d | %.1fm RAD | MAG %d | 100%% AP | RLD %.2fs" % [
				int(round(float(st["damage"]))),
				float(st["splash_radius"]),
				int(st["mag_size"]),
				float(st["reload_time"]),
			]
		else:
			stats_line = "DMG %s | %d RPM | MAG %d | %d%% AP | RLD %.2fs" % [
				("%dx" % st["pellets"] if int(st["pellets"]) > 1 else "") + str(roundi(float(st["damage"]))),
				int(st["rpm"]),
				int(st["mag_size"]),
				int(round(float(st["ap_ratio"]) * 100.0)),
				float(st["reload_time"]),
			]

		var status_tag := ""
		if equipped:
			status_tag = "%s ACTIVE" % (assigned_slot.to_upper() if assigned_slot != "" else "EQUIPPED")
		elif assigned_slot != "":
			status_tag = "%s SLOT" % assigned_slot.to_upper()
		elif owned:
			status_tag = "OWNED (%s)" % slot_cap
		else:
			status_tag = "%d SCRAP • %s SLOT" % [buy_cost, slot_cap]

		var status_col := Color(0.32, 0.94, 0.52) if equipped else (Color(0.45, 0.86, 0.98) if assigned_slot != "" else (Color(0.98, 0.74, 0.26) if owned else (Color(0.36, 0.86, 0.98) if scrap >= buy_cost else Color(0.58, 0.44, 0.36))))
		return {
			"id": item_id,
			"kind": "weapon",
			"name": "%s LV %d" % [String(cat["name"]), lv],
			"short": String(cat["short"]),
			"category": String(cat["category"]),
			"icon": String(cat["icon"]),
			"owned": owned,
			"equipped": equipped,
			"assigned_slot": assigned_slot,
			"slot_type": slot_type,
			"level": lv,
			"max_level": MAX_WEAPON_LEVEL,
			"stats_line": stats_line,
			"desc": "%s — %s" % [String(st["attachment"]), String(cat["trait"])],
			"status_tag": status_tag,
			"primary_label": p_label,
			"primary_cost": p_cost,
			"can_primary": can_p,
			"secondary_label": s_label,
			"secondary_cost": s_cost,
			"can_secondary": can_s,
			"accent_color": status_col,
		}

	if ARMOR_CATALOG.has(item_id):
		var cat: Dictionary = ARMOR_CATALOG[item_id]
		var owned := is_armor_owned(item_id)
		var equipped := (equipped_armor_id == item_id)
		var lv := get_armor_level(item_id)
		var st := get_armor_stats(item_id, lv)
		var buy_cost := get_armor_buy_cost(item_id)
		var p_label := ""
		var p_cost := 0
		var can_p := false
		if not owned:
			p_label = "BUY (%d)" % buy_cost
			p_cost = buy_cost
			can_p = scrap >= buy_cost
		elif equipped:
			p_label = "EQUIPPED"
			can_p = false
		else:
			p_label = "EQUIP"
			can_p = true

		var up_cost := get_armor_upgrade_cost(item_id)
		var s_label := ""
		if up_cost >= 0:
			s_label = "UPGRADE TO LV %d (%d)" % [lv + 1, up_cost]
		elif owned:
			s_label = "MAX LEVEL"
		var s_cost := maxi(0, up_cost)
		var can_s := up_cost >= 0 and scrap >= up_cost

		var spd_pct := int(round((float(st["move_speed_mult"]) - 1.0) * 100.0))
		var spd_str := ("+%d%% SPD" % spd_pct) if spd_pct >= 0 else ("%d%% SPD" % spd_pct)
		var status_col := Color(0.32, 0.94, 0.52) if equipped else (Color(0.98, 0.74, 0.26) if owned else (Color(0.36, 0.86, 0.98) if scrap >= buy_cost else Color(0.58, 0.44, 0.36)))
		return {
			"id": item_id,
			"kind": "armor",
			"name": "%s LV %d" % [String(cat["name"]), lv],
			"short": String(cat["short"]),
			"category": "WEARABLE",
			"icon": String(cat["icon"]),
			"owned": owned,
			"equipped": equipped,
			"level": lv,
			"max_level": MAX_ARMOR_LEVEL,
			"stats_line": "+%d MAX HP | %d%% DMG RED | %s" % [
				int(round(float(st["max_hp_bonus"]))),
				int(round(float(st["damage_reduction"]) * 100.0)),
				spd_str,
			],
			"desc": "%s — %s" % [String(st["attachment"]), String(cat["trait"])],
			"status_tag": "EQUIPPED" if equipped else ("OWNED" if owned else "%d SCRAP" % buy_cost),
			"primary_label": p_label,
			"primary_cost": p_cost,
			"can_primary": can_p,
			"secondary_label": s_label,
			"secondary_cost": s_cost,
			"can_secondary": can_s,
			"accent_color": status_col,
		}

	if GEAR_CATALOG.has(item_id):
		var info: Dictionary = GEAR_CATALOG[item_id]
		var stock := get_gear_stock(item_id)
		var active_cnt := get_active_count_for_gear(item_id)
		var lim := get_gear_limit(item_id)
		var committed := get_total_committed_for_gear(item_id)
		var cap_reached := is_gear_purchase_cap_reached(item_id)
		var buy_cost := get_gear_buy_cost(item_id)
		var p_label := ""
		var p_cost := 0
		var can_p := false

		if item_id == "grenade":
			var max_f := get_grenade_max_ammo()
			if grenade_ammo < max_f:
				p_label = "BUY +1 (%d)" % buy_cost
				p_cost = buy_cost
				can_p = scrap >= buy_cost
			else:
				p_label = "FULL (%d/%d)" % [grenade_ammo, max_f]
				can_p = false
		else:
			if cap_reached:
				p_label = "CAP MAX (%d/%d)" % [committed, lim]
				can_p = false
			else:
				p_label = "BUY (%d)" % buy_cost
				p_cost = buy_cost
				can_p = scrap >= buy_cost

		var stats_line := ""
		match item_id:
			"sentry", "gatling":
				var st := get_turret_stats(item_id)
				stats_line = "DMG %d | %.2fs CD | RNG %.1fm | HP %d | FREE DEPLOY" % [
					int(round(float(st["damage"]))),
					float(st["fire_interval"]),
					float(st["range"]),
					int(round(float(st["max_hp"]))),
				]
			"rocket":
				var st := get_turret_stats("rocket")
				stats_line = "AOE %d | %.2fs CD | RNG %.1fm | HP %d | FREE DEPLOY" % [
					int(round(float(st["damage"]))),
					float(st["fire_interval"]),
					float(st["range"]),
					int(round(float(st["max_hp"]))),
				]
			"laser":
				var st := get_turret_stats("laser")
				stats_line = "BEAM %d | %.2fs CD | RNG %.1fm | 100%% AP | FREE DEPLOY" % [
					int(round(float(st["damage"]))),
					float(st["fire_interval"]),
					float(st["range"]),
				]
			"wire":
				var st := get_wire_stats()
				stats_line = "SHOCK %d/s | 3s STUN x3 | FREE DEPLOY" % int(round(float(st["dps"])))
			"mine":
				var st := get_mine_stats()
				stats_line = "BLAST %d | %.1fm RAD | FREE DEPLOY" % [int(round(float(st["damage"]))), float(st["blast_radius"])]
			"wood_barricade", "metal_barricade":
				var st := get_barricade_stats(item_id)
				stats_line = "WALL HP %d | %d%% BRUTE DMG | FREE DEPLOY" % [
					int(round(float(st["max_hp"]))),
					int(round(float(st["brute_resist"]) * 100.0)),
				]
			"grenade":
				var st := get_grenade_stats()
				stats_line = "DMG %d | %.1fm RAD | CARRIED %d/%d" % [
					int(round(float(st["damage"]))),
					float(st["blast_radius"]),
					grenade_ammo,
					int(st["max_ammo"]),
				]

		var status_tag := ""
		var status_col := Color(0.36, 0.86, 0.98)
		if item_id == "grenade":
			status_tag = "CARRIED %d/%d • %d SCRAP" % [grenade_ammo, get_grenade_max_ammo(), buy_cost]
			status_col = Color(0.96, 0.64, 0.24)
		elif lim > 0:
			status_tag = "READY: %d • ACTIVE: %d/%d • %d SCRAP" % [stock, active_cnt, lim, buy_cost]
			if stock > 0:
				status_col = Color(0.32, 0.94, 0.52)
			elif cap_reached:
				status_col = Color(0.96, 0.42, 0.34)
			else:
				status_col = Color(0.36, 0.86, 0.98) if scrap >= buy_cost else Color(0.58, 0.44, 0.36)
		else:
			status_tag = "READY: %d • %d SCRAP • FREE DEPLOY" % [stock, buy_cost]
			status_col = Color(0.32, 0.94, 0.52) if stock > 0 else (Color(0.36, 0.86, 0.98) if scrap >= buy_cost else Color(0.58, 0.44, 0.36))

		return {
			"id": item_id,
			"kind": "gear",
			"name": String(info["name"]),
			"short": String(info["short"]),
			"category": String(info["category"]),
			"icon": String(info["icon"]),
			"owned": (stock > 0 or active_cnt > 0 or item_id == "grenade"),
			"equipped": stock > 0,
			"stock": stock,
			"stats_line": stats_line,
			"desc": "%s (Deploy free with [%s])" % [String(info["desc"]), String(info["hotkey"])],
			"status_tag": status_tag,
			"primary_label": p_label,
			"primary_cost": p_cost,
			"can_primary": can_p,
			"accent_color": status_col,
		}

	return {}


func execute_shop_primary(item_id: String) -> Dictionary:
	if WEAPON_CATALOG.has(item_id):
		if not is_weapon_owned(item_id):
			if buy_weapon(item_id):
				var slot_lbl := get_slot_for_weapon(item_id).to_upper()
				return {"ok": true, "action": "weapon_buy", "sfx": "weapon_upgrade", "msg": "Purchased %s (%s Slot)!" % [String(WEAPON_CATALOG[item_id]["name"]), slot_lbl]}
			return {"ok": false, "msg": "Need %d Scrap!" % get_weapon_buy_cost(item_id)}
		elif equipped_weapon_id != item_id:
			equip_weapon(item_id)
			var slot_lbl := get_slot_for_weapon(item_id).to_upper()
			return {"ok": true, "action": "equip", "sfx": "weapon_swap", "msg": "Equipped %s in %s Slot!" % [String(WEAPON_CATALOG[item_id]["name"]), slot_lbl]}
		return {"ok": false, "msg": "%s is already equipped!" % String(WEAPON_CATALOG[item_id]["name"])}

	if ARMOR_CATALOG.has(item_id):
		if not is_armor_owned(item_id):
			if buy_armor(item_id):
				return {"ok": true, "action": "armor_gear", "sfx": "armor_clang", "msg": "Purchased & Equipped %s!" % String(ARMOR_CATALOG[item_id]["name"])}
			return {"ok": false, "msg": "Need %d Scrap!" % get_armor_buy_cost(item_id)}
		elif equipped_armor_id != item_id:
			equip_armor(item_id)
			return {"ok": true, "action": "equip", "sfx": "armor_clang", "msg": "Equipped %s!" % String(ARMOR_CATALOG[item_id]["name"])}
		return {"ok": false, "msg": "%s is already equipped!" % String(ARMOR_CATALOG[item_id]["name"])}

	if GEAR_CATALOG.has(item_id):
		if item_id == "grenade":
			if purchase_grenade_restock():
				return {"ok": true, "action": "defense_gear", "sfx": "pickup", "msg": "Bought +1 Frag Grenade! (%d/%d)" % [grenade_ammo, get_grenade_max_ammo()]}
			if grenade_ammo >= get_grenade_max_ammo():
				return {"ok": false, "msg": "Frag Grenades full!"}
			return {"ok": false, "msg": "Need %d Scrap!" % GRENADE_RESTOCK_COST}
		if is_gear_purchase_cap_reached(item_id):
			var lim := get_gear_limit(item_id)
			return {"ok": false, "msg": "%s cap reached (%d max)! Salvage [X] one to buy more." % [String(GEAR_CATALOG[item_id]["name"]), lim]}
		if buy_gear(item_id):
			return {
				"ok": true,
				"action": "defense_gear",
				"sfx": "crate_open",
				"msg": "Bought %s (+1 Ready • %d total)! Deploy free with [%s]" % [
					String(GEAR_CATALOG[item_id]["name"]),
					get_gear_stock(item_id),
					String(GEAR_CATALOG[item_id]["hotkey"]),
				],
			}
		return {"ok": false, "msg": "Need %d Scrap!" % get_gear_buy_cost(item_id)}

	return {"ok": false, "msg": "Unknown item."}


func execute_shop_secondary(item_id: String) -> Dictionary:
	var is_weapon := WEAPON_CATALOG.has(item_id)
	if not is_weapon and not ARMOR_CATALOG.has(item_id):
		return {"ok": false, "msg": "This item can't be upgraded."}
	var item_name := String((WEAPON_CATALOG if is_weapon else ARMOR_CATALOG)[item_id]["name"])
	if not (is_weapon_owned(item_id) if is_weapon else is_armor_owned(item_id)):
		return {"ok": false, "msg": "Buy %s first!" % item_name}
	var cost := get_weapon_upgrade_cost(item_id) if is_weapon else get_armor_upgrade_cost(item_id)
	if cost < 0:
		return {"ok": false, "msg": "%s is at max level!" % item_name}
	if not (upgrade_weapon(item_id) if is_weapon else upgrade_armor(item_id)):
		return {"ok": false, "msg": "Need %d Scrap!" % cost}
	var lv := get_weapon_level(item_id) if is_weapon else get_armor_level(item_id)
	return {
		"ok": true,
		"action": "weapon_upgrade" if is_weapon else "armor_gear",
		"sfx": "weapon_upgrade" if is_weapon else "armor_clang",
		"msg": "%s upgraded to Level %d!" % [item_name, lv],
	}


func get_defense_gear_id(def: Node) -> String:
	if not is_instance_valid(def):
		return ""
	if def.is_in_group("turrets") and def.has_method("get_turret_id"):
		return String(def.get_turret_id())
	if def.is_in_group("barricades") and def.has_method("get_barricade_id"):
		return String(def.get_barricade_id())
	if def.is_in_group("wire_traps"):
		return "wire"
	if def.is_in_group("landmines"):
		return "mine"
	return ""


func get_defense_repair_cost(def: Node) -> int:
	if not is_instance_valid(def) or def.is_queued_for_deletion():
		return 0
	if def.is_in_group("landmines") or def.is_in_group("wire_traps"):
		return 0
	var hp_val = def.get("hp")
	var max_hp_val = def.get("max_hp")
	if hp_val == null or max_hp_val == null:
		return 0
	var cur_hp := float(hp_val)
	var m_hp := float(max_hp_val)
	if cur_hp <= 0.0 or m_hp <= 0.0 or cur_hp >= m_hp - 0.5:
		return 0
	var gid := get_defense_gear_id(def)
	var base_cost := int(GEAR_CATALOG.get(gid, {}).get("cost", 20))
	var missing_ratio := clampf((m_hp - cur_hp) / m_hp, 0.0, 1.0)
	return maxi(2, int(ceil(float(base_cost) * REPAIR_COST_RATIO * missing_ratio)))


func get_defense_salvage_value(def: Node) -> int:
	if not is_instance_valid(def) or def.is_queued_for_deletion():
		return 0
	var gid := get_defense_gear_id(def)
	var base_cost := int(GEAR_CATALOG.get(gid, {}).get("cost", 0))
	if base_cost <= 0:
		return 0
	return maxi(5, int(floor(float(base_cost) * SALVAGE_REFUND_RATIO)))


func get_maintenance_summary() -> Dictionary:
	var summary := {
		"turret_count": 0,
		"turret_cap": get_turret_cap(),
		"damaged_turrets": 0,
		"turret_repair_cost": 0,
		"barricade_count": 0,
		"barricade_cap": MAX_BARRICADES,
		"wire_count": get_active_wire_count(),
		"wire_cap": MAX_WIRES,
		"damaged_barricades": 0,
		"barricade_repair_cost": 0,
		"total_damaged": 0,
		"total_repair_cost": 0,
	}
	if not is_inside_tree():
		return summary

	for def in get_tree().get_nodes_in_group("defenses"):
		if not is_instance_valid(def) or def.is_queued_for_deletion():
			continue
		var chp = def.get("hp")
		if chp != null and float(chp) <= 0.0:
			continue
		var rep_cost := get_defense_repair_cost(def)
		if def.is_in_group("turrets"):
			summary["turret_count"] = int(summary["turret_count"]) + 1
			if rep_cost > 0:
				summary["damaged_turrets"] = int(summary["damaged_turrets"]) + 1
				summary["turret_repair_cost"] = int(summary["turret_repair_cost"]) + rep_cost
		elif def.is_in_group("barricades"):
			summary["barricade_count"] = int(summary["barricade_count"]) + 1
			if rep_cost > 0:
				summary["damaged_barricades"] = int(summary["damaged_barricades"]) + 1
				summary["barricade_repair_cost"] = int(summary["barricade_repair_cost"]) + rep_cost

	summary["total_damaged"] = int(summary["damaged_turrets"]) + int(summary["damaged_barricades"])
	summary["total_repair_cost"] = int(summary["turret_repair_cost"]) + int(summary["barricade_repair_cost"])
	return summary


func purchase_repair_all() -> int:
	var sum := get_maintenance_summary()
	var cost := int(sum["total_repair_cost"])
	if cost <= 0:
		return 0
	if not spend_scrap(cost):
		return -1
	var repaired := 0
	for def in get_tree().get_nodes_in_group("defenses"):
		if get_defense_repair_cost(def) > 0 and def.has_method("repair_full"):
			def.repair_full()
			repaired += 1
	stats_changed.emit()
	return repaired


func salvage_defense(def: Node) -> int:
	if not is_instance_valid(def) or def.is_queued_for_deletion():
		return 0
	var refund := get_defense_salvage_value(def)
	for grp in ["turrets", "barricades", "wire_traps", "landmines", "defenses"]:
		if def.is_in_group(grp):
			def.remove_from_group(grp)
	if def is CollisionObject3D:
		def.collision_layer = 0
	if def.has_node("CollisionShape3D"):
		def.get_node("CollisionShape3D").set_deferred("disabled", true)
	scrap += refund
	def.queue_free()
	stats_changed.emit()
	return refund


func is_perk_repeatable(upgrade_id: String) -> bool:
	return upgrade_id == "field_repairs"


func get_perk_rank(upgrade_id: String) -> int:
	return int(perk_ranks.get(upgrade_id, 0))


func is_perk_maxed(upgrade_id: String) -> bool:
	return not is_perk_repeatable(upgrade_id) and get_perk_rank(upgrade_id) >= MAX_PERK_RANK


func apply_upgrade(upgrade_id: String) -> void:
	if is_perk_maxed(upgrade_id):
		return
	perk_ranks[upgrade_id] = get_perk_rank(upgrade_id) + 1
	match upgrade_id:
		"turret_overclock":
			turret_fire_rate_mult *= 1.30
			turret_range_mult *= 1.20
		"reinforced_wire":
			wire_damage_mult *= 1.50
			wire_slow_bonus = minf(0.08, wire_slow_bonus + 0.04)
		"scavenger_kit":
			base_max_hp += 35.0
			sync_armor_max_hp(false)
			player_hp = minf(player_max_hp, player_hp + 50.0)
			scrap_mult *= 1.20
			weapon_reserve_mult *= 1.25
			ammo_pickup_mult *= 1.30
			sync_equipped_weapon_stats(false)
			add_ammo(get_ammo_restock_amount())
		"hollow_point":
			weapon_damage_mult *= 1.30
			player_fire_rate_mult *= 1.18
			weapon_mag_mult *= 1.20
			sync_equipped_weapon_stats(true)
		"tactical_reflexes":
			jump_cooldown_mult *= 0.70
			player_speed_mult *= 1.15
		"ap_turrets":
			turret_damage_mult *= 1.35
			turret_ap_ratio = minf(0.85, turret_ap_ratio + 0.40)
		"demolitions_expert":
			explosive_damage_mult *= 1.35
			explosive_radius_mult *= 1.20
			restock_grenades(2)
		"fortress_engineering":
			barricade_hp_mult *= 1.40
			turret_damage_mult *= 1.20
		"field_repairs":
			scrap += 60
			add_ammo(get_ammo_restock_amount())
			repair_all_defenses_requested.emit()
	if is_perk_maxed(upgrade_id):
		_apply_perk_capstone(upgrade_id)
	defense_stats_changed.emit()
	stats_changed.emit()
	save_records()


func _apply_perk_capstone(upgrade_id: String) -> void:
	match upgrade_id:
		"turret_overclock":
			turret_fire_rate_mult *= 1.25
		"reinforced_wire":
			wire_damage_mult *= 1.50
		"scavenger_kit":
			scrap_mult *= 1.30
		"hollow_point":
			weapon_ap_bonus = 0.35
		"tactical_reflexes":
			jump_invuln_bonus = 0.25
		"ap_turrets":
			turret_ap_ratio = 1.0
		"demolitions_expert":
			explosive_radius_mult *= 1.25
		"fortress_engineering":
			barricade_hp_mult *= 1.40


func pick_random_upgrades(count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for item in UPGRADES:
		if not is_perk_maxed(String(item["id"])):
			pool.append(item)
	pool.shuffle()
	var result: Array[Dictionary] = []
	for i in mini(count, pool.size()):
		result.append(pool[i])
	return result


func emit_toast(message: String, color: Color = Color(0.95, 0.72, 0.30)) -> void:
	toast_requested.emit(message, color)
