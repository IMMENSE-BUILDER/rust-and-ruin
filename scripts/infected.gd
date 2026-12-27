extends CharacterBody3D

signal died_enemy(world_pos: Vector3, scrap_drop: int, score_val: int, was_brute: bool, enemy_kind: int)
signal spawn_minion_requested(enemy_kind: int, spawn_pos: Vector3)

enum Kind {
	SHAMBLER,
	RUNNER,
	BRUTE,
	SPITTER,
	BLOATER,
	JUGGERNAUT,
	CRUSHER,
	BEHEMOTH,
}

const ACID_SCENE := preload("res://scenes/acid_projectile.tscn")
const BEHEMOTH_SLAM_RADIUS := 4.6

const WEAPON_FLINCH := {
	"pistol": 0.5,
	"smg": 0.2,
	"ar": 0.4,
	"lmg": 0.3,
	"shotgun": 0.9,
	"launcher": 1.0,
	"grenade": 1.0,
	"sword": 0.7,
	"sword_heavy": 1.0,
}
const WEAK_POINT_HALF_WIDTH := 0.14
# Frontal armor breaks after absorbing this share of max HP, then its meshes fall off.
const PLATE_HP_RATIO := 1.6
const PLATE_DAMAGE_MULT := {"launcher": 4.0, "grenade": 2.0, "sword_heavy": 1.5}
const PLATE_MESHES := {
	Kind.BRUTE: ["ShieldMain", "ShieldRustPanel", "ShieldHazardBar", "ShieldRimTop"],
	Kind.JUGGERNAUT: ["ChestBulwarkCenter", "ChestPlateL", "ChestPlateR", "AbdomenArmor", "FacePlate"],
	Kind.CRUSHER: ["HornBase_L", "HornTip_L", "HornBase_R", "HornTip_R"],
}

const WEDGE_CHECK_INTERVAL := 3.0
const WEDGE_MIN_TRAVEL := 1.0
const KNOCKBACK_DECAY := 9.0
const STUCK_CHECK_INTERVAL := 0.7
const STUCK_MIN_TRAVEL := 0.30

@export var kind: Kind = Kind.SHAMBLER
@export var max_hp: float = 65.0
@export var move_speed: float = 3.2
@export var attack_damage: float = 14.0

var hp: float = 65.0
var _player_ref: Node3D
var _slow_timer: float = 0.0
var _slow_factor: float = 1.0
var _shock_timer: float = 0.0
var _shock_dps: float = 0.0
var _shock_slow_factor: float = 1.0
var _shock_spark_cd: float = 0.0
var _shock_audio_cd: float = 0.0
var _attack_cooldown: float = 0.0
var _smash_windup: float = 0.0
var _smash_target: Node3D = null
var _spit_windup: float = 0.0
var _spit_cooldown: float = 1.2
var _bloater_fuse: float = -1.0

# Siege Crusher charge state
var _charge_windup: float = 0.0
var _charge_time: float = 0.0
var _charge_recover: float = 0.0
var _charge_cooldown: float = 1.0
var _charge_dir: Vector3 = Vector3.FORWARD
var _charge_hits: Array[int] = []

# Plague Behemoth boss state
var _slam_windup: float = 0.0
var _slam_cooldown: float = 3.0
var _summon_windup: float = 0.0
var _summon_cooldown: float = 5.5

var _wobble_t: float = 0.0
var _anim_t: float = 0.0
var _flank_phase: float = 0.0
var _hit_flash_t: float = 0.0
var _hit_stagger_t: float = 0.0
var _hit_tilt_local: Vector3 = Vector3.BACK
var _knockback_vel: Vector3 = Vector3.ZERO
var _hit_dir: Vector3 = Vector3.FORWARD
var _hit_force: float = 0.0
var _flinch_t: float = 0.0
var _flinch_cooldown: float = 0.0
var _stagger_scale: float = 1.0
var _last_weapon: String = ""
var _plate_hp: float = 0.0
# Set by Main on the last few enemies of a wave so they stop keeping their distance
var is_hunting: bool = false
var _stuck_check_t: float = 0.0
var _stuck_check_pos: Vector3 = Vector3.ZERO
var _detour_t: float = 0.0
var _detour_side: float = 1.0
var _detour_count: int = 0
var _wedge_t: float = 0.0
var _wedge_pos: Vector3 = Vector3.ZERO
var _wedge_touched: bool = false
var _squeeze_t: float = 0.0
var _melee_anim_t: float = 0.0
var _melee_side: bool = false
var _spit_recoil_t: float = 0.0
var _slam_impact_t: float = 0.0
var _dead: bool = false
var is_flanker: bool = false
var _escort_leader: Node3D = null
var _escort_offset: Vector3 = Vector3.ZERO
var _aggro_scale: float = 1.0
var _spit_target_pos: Vector3 = Vector3.ZERO

# Procedural rig pivots for the active model
var _rigged_kind: int = -1
var _hip_l: Node3D
var _hip_r: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _arm_l_pivot: Node3D
var _arm_r_pivot: Node3D
var _jaw_pivot: Node3D
var _pulse_parts: Array[Node3D] = []
var _pulse_base_scales: Array[Vector3] = []
var _meshes: Array[MeshInstance3D] = []
var _flash_mat: StandardMaterial3D
var _armor_flash_mat: StandardMaterial3D
var _shock_flash_mat: StandardMaterial3D

@onready var runner_model: Node3D = $RunnerModel
@onready var sprinter_model: Node3D = $SprinterModel
@onready var brute_model: Node3D = $BruteModel
@onready var spitter_model: Node3D = $SpitterModel
@onready var bloater_model: Node3D = $BloaterModel
@onready var juggernaut_model: Node3D = $JuggernautModel
@onready var crusher_model: Node3D = $CrusherModel
@onready var behemoth_model: Node3D = $BehemothModel
@onready var charge_telegraph: MeshInstance3D = $ChargeTelegraph
@onready var slam_telegraph: MeshInstance3D = $SlamTelegraph
@onready var body_collider: CollisionShape3D = $CollisionShape3D
@onready var hp_bar_bg: MeshInstance3D = $HealthBarBG
@onready var hp_bar_fill: MeshInstance3D = $HealthBarBG/HealthBarFill


func _ready() -> void:
	_wobble_t = randf() * TAU
	_anim_t = randf() * TAU
	_flank_phase = randf() * TAU
	_flash_mat = RigHelper.create_flash_material(Color(1.0, 0.90, 0.80, 0.60))
	_armor_flash_mat = RigHelper.create_flash_material(Color(1.0, 0.82, 0.28, 0.72))
	_shock_flash_mat = RigHelper.create_flash_material(Color(0.32, 0.92, 1.0, 0.76))
	_apply_kind_visuals()


func is_boss() -> bool:
	return kind == Kind.BEHEMOTH


func get_boss_display_name() -> String:
	return "PLAGUE BEHEMOTH"


# Weapons start at level 1, so the first waves are softer.
func _get_early_wave_hp_mult(wave_num: int) -> float:
	match wave_num:
		1:
			return 0.65
		2:
			return 0.75
		3:
			return 0.88
		_:
			return 1.0


func setup(enemy_kind: Kind, wave_num: int, player_node: Node3D, flank_defenses: bool = false, escort_leader: Node3D = null, escort_offset: Vector3 = Vector3.ZERO) -> void:
	kind = enemy_kind
	_player_ref = player_node
	is_flanker = flank_defenses and (kind == Kind.RUNNER)
	_escort_leader = escort_leader
	_escort_offset = escort_offset
	_aggro_scale = maxf(0.72, 1.0 - float(maxi(0, wave_num - 2)) * 0.045)
	var wave_scale := (1.0 + float(maxi(0, wave_num - 1)) * 0.14) * _get_early_wave_hp_mult(wave_num)

	match kind:
		Kind.SHAMBLER:
			max_hp = 62.0 * wave_scale
			move_speed = 3.15 + minf(1.15, float(wave_num - 1) * 0.09)
			attack_damage = 14.0
		Kind.RUNNER:
			max_hp = 42.0 * wave_scale
			move_speed = 5.35 + minf(1.30, float(wave_num - 1) * 0.10)
			if is_flanker:
				move_speed *= 1.07
			attack_damage = 11.0
		Kind.BRUTE:
			max_hp = 235.0 * (1.0 + float(maxi(0, wave_num - 2)) * 0.18) * _get_early_wave_hp_mult(wave_num)
			move_speed = 2.45 + minf(0.80, float(wave_num - 2) * 0.07)
			attack_damage = 28.0
		Kind.SPITTER:
			max_hp = 54.0 * wave_scale
			move_speed = 2.85 + minf(0.75, float(wave_num - 2) * 0.06)
			attack_damage = 14.0
			_spit_cooldown = randf_range(0.9, 1.8) * _aggro_scale
		Kind.BLOATER:
			max_hp = 130.0 * (1.0 + float(maxi(0, wave_num - 3)) * 0.15) * _get_early_wave_hp_mult(wave_num)
			move_speed = 2.25 + minf(0.65, float(wave_num - 3) * 0.06)
			attack_damage = 38.0
		Kind.JUGGERNAUT:
			max_hp = 420.0 * (1.0 + float(maxi(0, wave_num - 3)) * 0.20) * _get_early_wave_hp_mult(wave_num)
			move_speed = 1.95 + minf(0.55, float(wave_num - 3) * 0.06)
			attack_damage = 40.0
		Kind.CRUSHER:
			max_hp = 290.0 * (1.0 + float(maxi(0, wave_num - 4)) * 0.18)
			move_speed = 3.05 + minf(0.70, float(wave_num - 4) * 0.06)
			attack_damage = 30.0
			_charge_cooldown = 0.35
		Kind.BEHEMOTH:
			max_hp = 1350.0 * (1.0 + float(maxi(0, wave_num - 5)) * 0.22)
			move_speed = 1.85 + minf(0.45, float(wave_num - 5) * 0.05)
			attack_damage = 44.0
			_slam_cooldown = 3.0
			_summon_cooldown = 5.5

	hp = max_hp
	_plate_hp = max_hp * PLATE_HP_RATIO if PLATE_MESHES.has(kind) else 0.0
	if is_inside_tree():
		_apply_kind_visuals()
		_prune_unused_models()


func _active_model() -> Node3D:
	match kind:
		Kind.RUNNER:
			return sprinter_model
		Kind.BRUTE:
			return brute_model
		Kind.SPITTER:
			return spitter_model
		Kind.BLOATER:
			return bloater_model
		Kind.JUGGERNAUT:
			return juggernaut_model
		Kind.CRUSHER:
			return crusher_model
		Kind.BEHEMOTH:
			return behemoth_model
		_:
			return runner_model


func _base_model_scale() -> Vector3:
	return Vector3.ONE


func _apply_kind_visuals() -> void:
	if is_instance_valid(runner_model): runner_model.visible = (kind == Kind.SHAMBLER)
	if is_instance_valid(sprinter_model): sprinter_model.visible = (kind == Kind.RUNNER)
	if is_instance_valid(brute_model): brute_model.visible = (kind == Kind.BRUTE)
	if is_instance_valid(spitter_model): spitter_model.visible = (kind == Kind.SPITTER)
	if is_instance_valid(bloater_model): bloater_model.visible = (kind == Kind.BLOATER)
	if is_instance_valid(juggernaut_model): juggernaut_model.visible = (kind == Kind.JUGGERNAUT)
	if is_instance_valid(crusher_model): crusher_model.visible = (kind == Kind.CRUSHER)
	if is_instance_valid(behemoth_model): behemoth_model.visible = (kind == Kind.BEHEMOTH)
	charge_telegraph.visible = false
	slam_telegraph.visible = false


func _prune_unused_models() -> void:
	var keep := _active_model()
	for m in [runner_model, sprinter_model, brute_model, spitter_model, bloater_model, juggernaut_model, crusher_model, behemoth_model]:
		if is_instance_valid(m) and m != keep:
			m.queue_free()

	var cap := CapsuleShape3D.new()
	match kind:
		Kind.BRUTE:
			cap.radius = 0.68
			cap.height = 2.2
			hp_bar_bg.position.y = 2.55
		Kind.JUGGERNAUT:
			cap.radius = 0.78
			cap.height = 2.35
			hp_bar_bg.position.y = 2.75
		Kind.CRUSHER:
			cap.radius = 0.72
			cap.height = 2.35
			hp_bar_bg.position.y = 2.80
		Kind.BEHEMOTH:
			cap.radius = 0.96
			cap.height = 2.95
			hp_bar_bg.position.y = 3.45
		Kind.RUNNER:
			cap.radius = 0.38
			cap.height = 1.65
			hp_bar_bg.position.y = 1.95
		Kind.SPITTER:
			cap.radius = 0.42
			cap.height = 1.75
			hp_bar_bg.position.y = 2.05
		Kind.BLOATER:
			cap.radius = 0.62
			cap.height = 1.95
			hp_bar_bg.position.y = 2.35
		_:
			cap.radius = 0.44
			cap.height = 1.75
			hp_bar_bg.position.y = 2.0
	body_collider.shape = cap
	body_collider.position.y = cap.height * 0.5
	hp_bar_bg.visible = false

	_rig_active_model()


func _register_pulse_part(m: Node3D, part_name: String) -> void:
	var part := m.find_child(part_name, true, false) as Node3D
	if part:
		_pulse_parts.append(part)
		_pulse_base_scales.append(part.scale)


func _rig_active_model() -> void:
	if _rigged_kind == int(kind):
		return
	_rigged_kind = int(kind)
	RigHelper.set_meshes_overlay(_meshes, null)
	var m := _active_model()
	if not is_instance_valid(m):
		return

	_hip_l = null
	_hip_r = null
	_torso_pivot = null
	_head_pivot = null
	_arm_l_pivot = null
	_arm_r_pivot = null
	_jaw_pivot = null
	_pulse_parts.clear()
	_pulse_base_scales.clear()

	var xf := RigHelper.snapshot_transforms(m)
	match kind:
		Kind.SHAMBLER:
			_hip_l = RigHelper.create_pivot(m, m, "HipL", Vector3(-0.13, 0.66, 0.0), ["LegL"], xf)
			_hip_r = RigHelper.create_pivot(m, m, "HipR", Vector3(0.13, 0.66, 0.0), ["LegR"], xf)
			_torso_pivot = RigHelper.create_pivot(m, m, "TorsoPivot", Vector3(0.0, 0.68, 0.0), ["Torso", "WoundPatch"], xf)
			var tx := _torso_pivot.transform
			_head_pivot = RigHelper.create_pivot(m, _torso_pivot, "HeadPivot", Vector3(0.0, 1.22, -0.06), ["Head", "EyeL", "EyeR"], xf, tx)
			_arm_l_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmLPivot", Vector3(-0.23, 1.12, -0.08), ["ArmL"], xf, tx)
			_arm_r_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmRPivot", Vector3(0.23, 1.10, -0.08), ["ArmR"], xf, tx)
		Kind.RUNNER:
			_hip_l = RigHelper.create_pivot(m, m, "HipL", Vector3(-0.15, 0.72, 0.0), ["LegL"], xf)
			_hip_r = RigHelper.create_pivot(m, m, "HipR", Vector3(0.15, 0.72, 0.0), ["LegR"], xf)
			_torso_pivot = RigHelper.create_pivot(m, m, "TorsoPivot", Vector3(0.0, 0.74, 0.0), ["Torso", "Shoulders"], xf)
			var tx := _torso_pivot.transform
			_head_pivot = RigHelper.create_pivot(m, _torso_pivot, "HeadPivot", Vector3(0.0, 1.26, -0.22), ["Head", "EyeL", "EyeR"], xf, tx)
			_arm_l_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmLPivot", Vector3(-0.26, 1.12, -0.18), ["ArmL"], xf, tx)
			_arm_r_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmRPivot", Vector3(0.26, 1.08, -0.20), ["ArmR"], xf, tx)
		Kind.BRUTE:
			_hip_l = RigHelper.create_pivot(m, m, "HipL", Vector3(-0.24, 0.76, 0.0), ["LegL"], xf)
			_hip_r = RigHelper.create_pivot(m, m, "HipR", Vector3(0.24, 0.76, 0.0), ["LegR"], xf)
			_torso_pivot = RigHelper.create_pivot(m, m, "TorsoPivot", Vector3(0.0, 0.78, 0.0), ["Torso", "ChestPlate", "PauldronL", "PauldronR"], xf)
			var tx := _torso_pivot.transform
			_head_pivot = RigHelper.create_pivot(m, _torso_pivot, "HeadPivot", Vector3(0.0, 1.62, -0.14), ["Head", "HelmetTop", "EyeL", "EyeR"], xf, tx)
			_arm_l_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmLPivot", Vector3(-0.46, 1.30, -0.10), ["ArmL", "ShieldMain", "ShieldRustPanel", "ShieldHazardBar", "ShieldRimTop"], xf, tx)
			_arm_r_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmRPivot", Vector3(0.46, 1.30, -0.10), ["ArmR"], xf, tx)
		Kind.SPITTER:
			_hip_l = RigHelper.create_pivot(m, m, "HipL", Vector3(-0.15, 0.74, 0.0), ["LegL"], xf)
			_hip_r = RigHelper.create_pivot(m, m, "HipR", Vector3(0.15, 0.74, 0.0), ["LegR"], xf)
			_torso_pivot = RigHelper.create_pivot(m, m, "TorsoPivot", Vector3(0.0, 0.76, 0.0), ["Torso", "SacMain", "SacSide", "SacNeck"], xf)
			var tx := _torso_pivot.transform
			_head_pivot = RigHelper.create_pivot(m, _torso_pivot, "HeadPivot", Vector3(0.0, 1.38, -0.16), ["Head", "EyeL", "EyeR"], xf, tx)
			_jaw_pivot = RigHelper.create_pivot(m, _head_pivot, "JawPivot", Vector3(0.0, 1.40, -0.22), ["Jaw"], xf, tx * _head_pivot.transform)
			_arm_l_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmLPivot", Vector3(-0.25, 1.04, -0.06), ["ArmL"], xf, tx)
			_arm_r_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmRPivot", Vector3(0.25, 0.98, -0.08), ["ArmR"], xf, tx)
			for sname in ["SacMain", "SacSide", "SacNeck"]:
				_register_pulse_part(m, sname)
		Kind.BLOATER:
			_hip_l = RigHelper.create_pivot(m, m, "HipL", Vector3(-0.24, 0.66, 0.0), ["LegL"], xf)
			_hip_r = RigHelper.create_pivot(m, m, "HipR", Vector3(0.24, 0.66, 0.0), ["LegR"], xf)
			_torso_pivot = RigHelper.create_pivot(m, m, "TorsoPivot", Vector3(0.0, 0.68, 0.0), ["Belly", "UpperChest", "BoilFront", "BoilLeft", "BoilRight", "BoilBack", "BoilTop"], xf)
			var tx := _torso_pivot.transform
			_head_pivot = RigHelper.create_pivot(m, _torso_pivot, "HeadPivot", Vector3(0.0, 1.54, -0.14), ["Head", "EyeL", "EyeR"], xf, tx)
			_arm_l_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmLPivot", Vector3(-0.46, 1.04, -0.12), ["ArmL"], xf, tx)
			_arm_r_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmRPivot", Vector3(0.46, 1.04, -0.12), ["ArmR"], xf, tx)
			for bname in ["BoilFront", "BoilLeft", "BoilRight", "BoilBack", "BoilTop"]:
				_register_pulse_part(m, bname)
		Kind.JUGGERNAUT:
			_hip_l = RigHelper.create_pivot(m, m, "HipL", Vector3(-0.32, 0.84, 0.0), ["Leg_L", "Greave_L", "Boot_L"], xf)
			_hip_r = RigHelper.create_pivot(m, m, "HipR", Vector3(0.32, 0.84, 0.0), ["Leg_R", "Greave_R", "Boot_R"], xf)
			_torso_pivot = RigHelper.create_pivot(
				m, m, "TorsoPivot", Vector3(0.0, 0.86, 0.0),
				["TorsoCore", "SpineNode_0", "SpineNode_1", "SpineNode_2", "SpineNode_3", "BackMuscleL", "BackMuscleR", "ChestBulwarkCenter", "ChestPlateL", "ChestPlateR", "AbdomenArmor", "CollarGuard", "HazardStripe", "Pauldron_L", "PauldronTrim_L", "Spike_L_1", "Spike_L_2", "Pauldron_R", "PauldronTrim_R", "Spike_R_1", "Spike_R_2"],
				xf
			)
			var tx := _torso_pivot.transform
			_head_pivot = RigHelper.create_pivot(m, _torso_pivot, "HeadPivot", Vector3(0.0, 1.82, -0.12), ["HeadBase", "HelmetDome", "FacePlate", "VisorSlit"], xf, tx)
			_arm_l_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmLPivot", Vector3(-0.66, 1.44, -0.05), ["UpperArm_L", "Forearm_L", "GauntletPlate_L"], xf, tx)
			_arm_r_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmRPivot", Vector3(0.66, 1.44, -0.05), ["UpperArm_R", "Forearm_R", "GauntletPlate_R"], xf, tx)
		Kind.CRUSHER:
			_hip_l = RigHelper.create_pivot(m, m, "HipL", Vector3(-0.34, 0.92, 0.14), ["Thigh_L", "Shin_L"], xf)
			_hip_r = RigHelper.create_pivot(m, m, "HipR", Vector3(0.34, 0.92, 0.14), ["Thigh_R", "Shin_R"], xf)
			_torso_pivot = RigHelper.create_pivot(
				m, m, "TorsoPivot", Vector3(0.0, 0.94, 0.0),
				["HunchTorso", "ShoulderHump", "WeakspotCore", "WeakspotNodeL", "WeakspotNodeR", "Rebar_0", "Rebar_1", "Rebar_2", "Rebar_3"],
				xf
			)
			var tx := _torso_pivot.transform
			_head_pivot = RigHelper.create_pivot(m, _torso_pivot, "HeadPivot", Vector3(0.0, 1.56, -0.45), ["SkullRam", "Jaw", "EyeL", "EyeR", "HornBase_L", "HornTip_L", "HornBase_R", "HornTip_R"], xf, tx)
			_arm_l_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmLPivot", Vector3(-0.68, 1.56, -0.22), ["Shoulder_L", "ArmUpper_L", "CrusherFist_L"], xf, tx)
			_arm_r_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmRPivot", Vector3(0.68, 1.56, -0.22), ["Shoulder_R", "ArmUpper_R", "CrusherFist_R"], xf, tx)
			for wname in ["WeakspotCore", "WeakspotNodeL", "WeakspotNodeR"]:
				_register_pulse_part(m, wname)
		Kind.BEHEMOTH:
			_hip_l = RigHelper.create_pivot(m, m, "HipL", Vector3(-0.44, 1.06, 0.0), ["Leg_L", "Shackle_L"], xf)
			_hip_r = RigHelper.create_pivot(m, m, "HipR", Vector3(0.44, 1.06, 0.0), ["Leg_R", "Shackle_R"], xf)
			_torso_pivot = RigHelper.create_pivot(
				m, m, "TorsoPivot", Vector3(0.0, 1.08, 0.0),
				["BellyMass", "UpperChest", "ChestRibFlesh", "BoneCrest_0", "BoneCrest_1", "BoneCrest_2", "BoneCrest_3", "BoneCrest_4", "Pustule_0", "Pustule_1", "Pustule_2", "Pustule_3", "Pustule_4", "Pustule_5", "Pustule_6", "Pustule_7", "Pustule_8", "Pustule_9", "IronCollar"],
				xf
			)
			var tx := _torso_pivot.transform
			_head_pivot = RigHelper.create_pivot(m, _torso_pivot, "HeadPivot", Vector3(0.0, 2.40, -0.22), ["BossHead", "BossBrow", "BossEyeL", "BossEyeR", "BossMaw"], xf, tx)
			_arm_l_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmLPivot", Vector3(-0.92, 2.00, -0.08), ["UpperArm_L", "Forearm_L", "WristIron_L", "SlamFist_L", "FistPustule_L"], xf, tx)
			_arm_r_pivot = RigHelper.create_pivot(m, _torso_pivot, "ArmRPivot", Vector3(0.92, 2.00, -0.08), ["UpperArm_R", "Forearm_R", "WristIron_R", "SlamFist_R", "FistPustule_R"], xf, tx)
			for i in range(10):
				_register_pulse_part(m, "Pustule_%d" % i)

	_meshes = RigHelper.collect_meshes(m)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if GameState.phase != GameState.Phase.PLAYING:
		velocity = Vector3.ZERO
		return

	_apply_knockback_motion(delta)

	_anim_t += delta
	if _attack_cooldown > 0.0:
		_attack_cooldown -= delta
	if _spit_cooldown > 0.0:
		_spit_cooldown -= delta
	if _charge_cooldown > 0.0:
		_charge_cooldown -= delta
	if _slam_cooldown > 0.0:
		_slam_cooldown -= delta
	if _summon_cooldown > 0.0:
		_summon_cooldown -= delta
	if _melee_anim_t > 0.0:
		_melee_anim_t = maxf(0.0, _melee_anim_t - delta)
	if _spit_recoil_t > 0.0:
		_spit_recoil_t = maxf(0.0, _spit_recoil_t - delta)
	if _slam_impact_t > 0.0:
		_slam_impact_t = maxf(0.0, _slam_impact_t - delta)
	if _hit_stagger_t > 0.0:
		_hit_stagger_t = maxf(0.0, _hit_stagger_t - delta)
	_flinch_t = maxf(0.0, _flinch_t - delta)
	_flinch_cooldown = maxf(0.0, _flinch_cooldown - delta)
	if _slow_timer > 0.0:
		_slow_timer -= delta
		if _slow_timer <= 0.0:
			_slow_factor = 1.0
	if _hit_flash_t > 0.0:
		_hit_flash_t -= delta
		if _hit_flash_t <= 0.0:
			_reset_scale()
			RigHelper.set_meshes_overlay(_meshes, _shock_flash_mat if _shock_timer > 0.0 else null)
	if _shock_timer > 0.0:
		_shock_timer -= delta
		hp -= _shock_dps * delta
		_update_hp_bar()
		if hp <= 0.0:
			_last_weapon = ""
			_spawn_electric_sparks(global_position + Vector3(0.0, 0.85, 0.0), 14)
			_die()
			return
		_shock_spark_cd -= delta
		if _shock_spark_cd <= 0.0:
			_shock_spark_cd = 0.18
			_spawn_electric_sparks(global_position + Vector3(0.0, 0.85, 0.0), 4)
		_shock_audio_cd -= delta
		if _shock_audio_cd <= 0.0:
			_shock_audio_cd = 0.34
			AudioManager.play_sfx("electric_crackle", -9.5, 0.14, 130)
		if _hit_flash_t <= 0.0:
			var pulse_on := int(_anim_t * 24.0) % 2 == 0
			RigHelper.set_meshes_overlay(_meshes, _shock_flash_mat if pulse_on else null)
		if _shock_timer <= 0.0:
			_shock_timer = 0.0
			_shock_dps = 0.0
			_shock_slow_factor = 1.0
			if _hit_flash_t <= 0.0:
				RigHelper.set_meshes_overlay(_meshes, null)

	# Brute / Juggernaut / Behemoth smash windup
	if _smash_windup > 0.0:
		_smash_windup -= delta
		var m := _active_model()
		var p := clampf((0.28 - _smash_windup) / 0.28, 0.0, 1.0)
		m.position.y = sin(p * PI) * 0.35
		if _arm_l_pivot and _arm_r_pivot:
			if kind == Kind.BRUTE:
				_arm_r_pivot.rotation.x = lerpf(_arm_r_pivot.rotation.x, 1.65, minf(1.0, delta * 18.0))
				_arm_l_pivot.rotation.x = lerpf(_arm_l_pivot.rotation.x, -0.15, minf(1.0, delta * 14.0))
			else:
				_arm_l_pivot.rotation.x = lerpf(_arm_l_pivot.rotation.x, 1.60, minf(1.0, delta * 18.0))
				_arm_r_pivot.rotation.x = lerpf(_arm_r_pivot.rotation.x, 1.60, minf(1.0, delta * 18.0))
		if _torso_pivot:
			_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, 0.24 * p, minf(1.0, delta * 16.0))
		velocity = Vector3.ZERO
		if _smash_windup <= 0.0:
			m.position.y = 0.0
			_execute_heavy_smash()
		return

	# Bloater proximity detonation fuse
	if _bloater_fuse > 0.0:
		_bloater_fuse -= delta
		var t_fuse := (0.58 - _bloater_fuse) / 0.58
		var pulse := 1.0 + 0.18 * absf(sin(t_fuse * 22.0)) + t_fuse * 0.22
		bloater_model.scale = Vector3(pulse, pulse, pulse)
		if _torso_pivot:
			_torso_pivot.rotation.z = sin(t_fuse * 45.0) * 0.16
			_torso_pivot.rotation.x = 0.25 * t_fuse
		if _arm_l_pivot and _arm_r_pivot:
			_arm_l_pivot.rotation.z = -0.6 * t_fuse
			_arm_r_pivot.rotation.z = 0.6 * t_fuse
		velocity = Vector3.ZERO
		if _bloater_fuse <= 0.0:
			_die()
		return

	if _player_ref == null or not is_instance_valid(_player_ref):
		return

	var player_pos := _player_ref.global_position
	var player_dist := global_position.distance_to(player_pos)

	# Acid Spitter ranged AI
	if kind == Kind.SPITTER:
		_process_spitter(delta, player_pos, player_dist)
		return

	# Siege Crusher charging AI
	if kind == Kind.CRUSHER:
		if _process_crusher_states(delta, player_pos, player_dist):
			return

	# Plague Behemoth boss slam & summon AI
	if kind == Kind.BEHEMOTH:
		if _process_behemoth_abilities(delta, player_pos, player_dist):
			return

	# Bloater proximity fuse trigger
	if kind == Kind.BLOATER:
		var near_def := _find_nearby_defense(1.9, true)
		if player_dist <= 2.15 or (near_def != null and global_position.distance_to(near_def.global_position) <= 1.85):
			_bloater_fuse = 0.58
			AudioManager.play_sfx("zombie_groan", -3.0, 0.20)
			return

	# Target selection:
	var target_pos := player_pos
	var defense_target: Node3D = null
	var escorting := false

	if kind == Kind.RUNNER and _escort_leader != null:
		if is_instance_valid(_escort_leader) and float(_escort_leader.get("hp")) > 0.0:
			var leader_pos: Vector3 = _escort_leader.global_position
			var near_turret_or_barricade := _find_nearby_defense(5.5, true)
			var leader_near_def := false
			for def in get_tree().get_nodes_in_group("defenses"):
				if is_instance_valid(def) and (def.is_in_group("barricades") or def.is_in_group("turrets")):
					if leader_pos.distance_to(def.global_position) <= 6.8:
						leader_near_def = true
						break
			if player_dist <= 5.2 or near_turret_or_barricade != null or leader_near_def or leader_pos.distance_to(player_pos) <= 6.5:
				_escort_leader = null
			else:
				escorting = true
				target_pos = leader_pos + _escort_offset
		else:
			_escort_leader = null

	if not escorting:
		if kind == Kind.RUNNER and is_flanker:
			defense_target = _find_closest_in_group("turrets", 60.0)
			if defense_target == null:
				defense_target = _find_closest_in_group("barricades", 60.0)
			if defense_target == null:
				defense_target = _find_nearby_defense(60.0, false)
			if defense_target != null:
				var blocker := _find_blocking_barricade(defense_target.global_position)
				if blocker != null and blocker != defense_target:
					defense_target = blocker
				target_pos = defense_target.global_position
		elif kind == Kind.BRUTE or kind == Kind.JUGGERNAUT:
			defense_target = _find_nearby_defense(6.5, false)
			if defense_target != null:
				target_pos = defense_target.global_position
		elif kind == Kind.CRUSHER:
			defense_target = _find_nearby_defense(48.0, true)
			if defense_target != null:
				target_pos = defense_target.global_position
		elif kind == Kind.BEHEMOTH:
			defense_target = _find_blocking_defense(player_pos, 3.0)
			if defense_target != null:
				target_pos = defense_target.global_position
		else:
			defense_target = _find_blocking_barricade(player_pos)
			if defense_target != null:
				target_pos = defense_target.global_position

	var to_target := target_pos - global_position
	to_target.y = 0.0
	var dist := to_target.length()

	# Crusher charge trigger when in medium-long range of a turret/barricade
	if kind == Kind.CRUSHER and defense_target != null and _charge_cooldown <= 0.0 and dist >= 1.5 and dist <= 12.5:
		_begin_crusher_telegraph(to_target.normalized())
		return

	# Heavy smash trigger against defenses
	if (kind == Kind.BRUTE or kind == Kind.JUGGERNAUT or kind == Kind.BEHEMOTH) and defense_target != null:
		var smash_dist := 2.2 if kind == Kind.BEHEMOTH else (1.95 if kind == Kind.JUGGERNAUT else 1.85)
		if dist <= smash_dist:
			_smash_target = defense_target
			_smash_windup = 0.28
			if to_target.length_squared() > 0.01:
				look_at(Vector3(target_pos.x, global_position.y, target_pos.z), Vector3.UP)
			return

	# Flanking Runner rapid strike against turrets & defenses
	if kind == Kind.RUNNER and is_flanker and defense_target != null and dist <= 1.55 and _attack_cooldown <= 0.0:
		_attack_cooldown = 0.72 * _aggro_scale
		_trigger_melee_anim()
		if defense_target.has_method("take_defense_damage"):
			defense_target.take_defense_damage(attack_damage * 1.25, self)
		if to_target.length_squared() > 0.01:
			look_at(Vector3(target_pos.x, global_position.y, target_pos.z), Vector3.UP)

	# Melee against player
	var melee_range := 1.25
	var melee_cd := 0.85 * _aggro_scale
	match kind:
		Kind.BRUTE:
			melee_range = 1.65
			melee_cd = 1.05 * _aggro_scale
		Kind.JUGGERNAUT:
			melee_range = 1.85
			melee_cd = 1.15 * _aggro_scale
		Kind.CRUSHER:
			melee_range = 1.75
			melee_cd = 0.95 * _aggro_scale
		Kind.BEHEMOTH:
			melee_range = 2.25
			melee_cd = 1.15 * _aggro_scale

	if player_dist <= melee_range and _attack_cooldown <= 0.0:
		_attack_cooldown = melee_cd
		_trigger_melee_anim()
		if kind == Kind.BEHEMOTH:
			AudioManager.play_sfx("behemoth_slam", -2.5, 0.06, 100)
		elif kind == Kind.JUGGERNAUT or kind == Kind.CRUSHER:
			AudioManager.play_sfx("heavy_slam", -2.5, 0.07, 90)
		elif kind == Kind.BRUTE:
			AudioManager.play_sfx("brute_smash", -3.0, 0.08, 90)
		if _player_ref.has_method("take_hit"):
			_player_ref.take_hit(attack_damage)

	var desired_dir := to_target.normalized() if dist > 0.05 else Vector3.FORWARD

	# Runners weave/flank from medium distance to pressure players and dodge turret fire
	if kind == Kind.RUNNER and not escorting:
		if defense_target == null and player_dist > 3.8:
			_flank_phase += delta * 2.4
			var perp := Vector3(-desired_dir.z, 0.0, desired_dir.x)
			desired_dir = (desired_dir + perp * sin(_flank_phase) * 0.42).normalized()
		elif is_flanker and defense_target != null and dist > 4.8:
			_flank_phase += delta * 2.6
			var perp := Vector3(-desired_dir.z, 0.0, desired_dir.x)
			desired_dir = (desired_dir + perp * sin(_flank_phase) * 0.28).normalized()

	var steer_dir := _steer_around_cover(desired_dir)
	var eff_slow := minf(_slow_factor, _shock_slow_factor)
	var current_speed := move_speed * eff_slow * (0.25 if _flinch_t > 0.0 else 1.0)
	if escorting and is_instance_valid(_escort_leader):
		var leader_spd := float(_escort_leader.get("move_speed"))
		if dist < 1.4:
			current_speed = minf(current_speed, leader_spd * 1.05)
	_update_stuck_state(delta, player_dist > melee_range + 0.4 and _attack_cooldown <= 0.0)
	velocity = steer_dir * current_speed
	move_and_slide()
	global_position.y = 0.0

	# Check if we collided with a barricade/turret during slide and bash it
	if not (kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.BEHEMOTH]) and _attack_cooldown <= 0.0:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i).get_collider()
			if col and col.has_method("take_defense_damage"):
				_attack_cooldown = 0.80 * _aggro_scale
				_trigger_melee_anim()
				col.take_defense_damage(attack_damage * (1.25 if is_flanker else 1.0), self)
				break

	if steer_dir.length_squared() > 0.01:
		var target_yaw := atan2(-steer_dir.x, -steer_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 9.0))

	_animate_locomotion(delta, true)


func _trigger_melee_anim() -> void:
	_melee_anim_t = 0.28
	_melee_side = not _melee_side


func _animate_locomotion(delta: float, is_moving: bool) -> void:
	var m := _active_model()
	if not is_instance_valid(m):
		return

	var wobble_speed := 6.0
	var leg_amp := 0.50
	var bob_amp := 0.06
	var sway_amp := 0.08
	var forward_lean := -0.14
	var arm_base_x := -0.22
	var arm_swing_amp := 0.25

	match kind:
		Kind.SHAMBLER:
			wobble_speed = 5.8
			leg_amp = 0.48
			bob_amp = 0.05
			sway_amp = 0.14
			forward_lean = -0.15
			arm_base_x = -0.30
			arm_swing_amp = 0.24
		Kind.RUNNER:
			wobble_speed = 13.5
			leg_amp = 0.85
			bob_amp = 0.11
			sway_amp = 0.08
			forward_lean = -0.28
			arm_base_x = -0.18
			arm_swing_amp = 0.65
		Kind.BRUTE:
			wobble_speed = 5.0
			leg_amp = 0.44
			bob_amp = 0.05
			sway_amp = 0.05
			forward_lean = -0.06
			arm_base_x = -0.10
			arm_swing_amp = 0.26
		Kind.SPITTER:
			wobble_speed = 6.6
			leg_amp = 0.48
			bob_amp = 0.065
			sway_amp = 0.07
			forward_lean = -0.20
			arm_base_x = -0.14
			arm_swing_amp = 0.24
		Kind.BLOATER:
			wobble_speed = 4.6
			leg_amp = 0.38
			bob_amp = 0.05
			sway_amp = 0.11
			forward_lean = -0.10
			arm_base_x = -0.08
			arm_swing_amp = 0.22
		Kind.JUGGERNAUT:
			wobble_speed = 4.3
			leg_amp = 0.42
			bob_amp = 0.06
			sway_amp = 0.06
			forward_lean = -0.08
			arm_base_x = -0.12
			arm_swing_amp = 0.38
		Kind.CRUSHER:
			wobble_speed = 6.8
			leg_amp = 0.52
			bob_amp = 0.07
			sway_amp = 0.07
			forward_lean = -0.18
			arm_base_x = -0.14
			arm_swing_amp = 0.44
		Kind.BEHEMOTH:
			wobble_speed = 3.8
			leg_amp = 0.40
			bob_amp = 0.065
			sway_amp = 0.06
			forward_lean = -0.08
			arm_base_x = -0.12
			arm_swing_amp = 0.36

	var eff_slow := minf(_slow_factor, _shock_slow_factor)
	if is_moving:
		_wobble_t += delta * wobble_speed * eff_slow
	var stride := sin(_wobble_t) if is_moving else 0.0
	var cos_s := cos(_wobble_t) if is_moving else 0.0
	var bounce := absf(stride) * bob_amp

	# Distinct Shambler limp hitch on left leg
	var leg_l := stride * leg_amp
	var leg_r := -stride * leg_amp
	if kind == Kind.SHAMBLER and is_moving:
		leg_l = stride * (leg_amp * 0.78) - 0.10
		leg_r = -stride * (leg_amp * 1.12) + 0.06
		bounce += maxf(0.0, stride) * 0.045

	var torso_x := forward_lean + (cos_s * 0.04 if is_moving else sin(_anim_t * 2.4) * 0.03)
	var torso_y := -stride * (0.08 if kind in [Kind.RUNNER, Kind.JUGGERNAUT, Kind.BEHEMOTH] else 0.05)
	var torso_z := stride * sway_amp
	var head_x := -forward_lean * 0.5
	var head_z := sin(_anim_t * 2.1) * 0.12 if kind == Kind.SHAMBLER else (-torso_z * 0.5)
	var arm_l_x := arm_base_x - stride * arm_swing_amp
	var arm_r_x := arm_base_x + stride * arm_swing_amp
	var arm_l_z := 0.0
	var arm_r_z := 0.0
	var model_z_offset := 0.0
	var shock_jitter_x := 0.0

	if _shock_timer > 0.0:
		shock_jitter_x = sin(_anim_t * 68.0) * 0.06
		torso_z += cos(_anim_t * 54.0) * 0.15
		head_z += sin(_anim_t * 72.0) * 0.18
		arm_l_z -= absf(sin(_anim_t * 46.0)) * 0.25
		arm_r_z += absf(cos(_anim_t * 46.0)) * 0.25

	if kind == Kind.BRUTE:
		arm_l_x = -0.06 + cos_s * 0.05

	# Melee swipe / lunge overlay
	if _melee_anim_t > 0.0:
		var mp := 1.0 - (_melee_anim_t / 0.28)
		if mp < 0.32:
			var t := mp / 0.32
			torso_x += 0.20 * t
			torso_y += (-0.28 if _melee_side else 0.28) * t
			if _melee_side:
				arm_r_x = lerpf(arm_r_x, 0.95, t)
			else:
				arm_l_x = lerpf(arm_l_x, 0.95, t)
		elif mp < 0.72:
			var t := (mp - 0.32) / 0.40
			var whip := sin(t * PI)
			torso_x -= 0.32 * whip
			torso_y += (0.34 if _melee_side else -0.34) * whip
			model_z_offset = -0.22 * whip
			if kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.BEHEMOTH]:
				arm_r_x = lerpf(0.95, -1.35, t)
				arm_l_x = lerpf(arm_l_x, -0.75, t)
			elif _melee_side:
				arm_r_x = lerpf(0.95, -1.45, t)
			else:
				arm_l_x = lerpf(0.95, -1.45, t)
		else:
			var t := (mp - 0.72) / 0.28
			if _melee_side:
				arm_r_x = lerpf(-1.45, arm_r_x, t)
			else:
				arm_l_x = lerpf(-1.45, arm_l_x, t)

	# Slam impact follow-through (Brute / Juggernaut / Behemoth)
	if _slam_impact_t > 0.0:
		var sp := _slam_impact_t / 0.34
		torso_x -= 0.42 * sp
		arm_l_x = lerpf(arm_l_x, -1.05, sp)
		arm_r_x = lerpf(arm_r_x, -1.05, sp)
		var sq := sp * 0.14
		m.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
	elif _hit_flash_t <= 0.0 and _charge_windup <= 0.0:
		m.scale = m.scale.lerp(_base_model_scale(), minf(1.0, delta * 14.0))

	# Hit-stagger knockback tilt
	if _hit_stagger_t > 0.0:
		var hp_t := sin((_hit_stagger_t / 0.16) * PI) * _stagger_scale * GameState.combat_intensity
		torso_x += -_hit_tilt_local.z * 0.24 * hp_t
		torso_z += -_hit_tilt_local.x * 0.22 * hp_t
		head_x += -_hit_tilt_local.z * 0.26 * hp_t

	var blend := minf(1.0, delta * 18.0)
	m.position.x = shock_jitter_x if _shock_timer > 0.0 else lerpf(m.position.x, 0.0, blend)
	m.position.y = lerpf(m.position.y, bounce, blend)
	m.position.z = lerpf(m.position.z, model_z_offset, blend)

	if _hip_l and _hip_r:
		_hip_l.rotation.x = lerpf(_hip_l.rotation.x, leg_l, blend)
		_hip_r.rotation.x = lerpf(_hip_r.rotation.x, leg_r, blend)
	if _torso_pivot:
		_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, torso_x, blend)
		_torso_pivot.rotation.y = lerpf(_torso_pivot.rotation.y, torso_y, blend)
		_torso_pivot.rotation.z = lerpf(_torso_pivot.rotation.z, torso_z, blend)
	if _head_pivot:
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, head_x, blend)
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, head_z, blend)
	if _arm_l_pivot:
		_arm_l_pivot.rotation.x = lerpf(_arm_l_pivot.rotation.x, arm_l_x, blend)
		_arm_l_pivot.rotation.z = lerpf(_arm_l_pivot.rotation.z, arm_l_z, blend)
	if _arm_r_pivot:
		_arm_r_pivot.rotation.x = lerpf(_arm_r_pivot.rotation.x, arm_r_x, blend)
		_arm_r_pivot.rotation.z = lerpf(_arm_r_pivot.rotation.z, arm_r_z, blend)

	# Organic pulsing on boils / acid sacs / weakspots / pustules
	if not _pulse_parts.is_empty():
		var p_amp := 0.10 if kind == Kind.BEHEMOTH else 0.08
		for i in range(_pulse_parts.size()):
			var pn := _pulse_parts[i]
			if is_instance_valid(pn):
				var s := 1.0 + p_amp * sin(_anim_t * 4.8 + float(i) * 0.9)
				var base_s := _pulse_base_scales[i] if i < _pulse_base_scales.size() else Vector3.ONE
				pn.scale = base_s * s


# ==========================================================
# SIEGE CRUSHER TELEGRAPH & CHARGE
# ==========================================================
func _begin_crusher_telegraph(dir: Vector3) -> void:
	_charge_dir = Vector3(dir.x, 0.0, dir.z).normalized()
	if _charge_dir.length_squared() < 0.01:
		_charge_dir = -global_transform.basis.z
	_charge_windup = 0.68
	_charge_hits.clear()
	rotation.y = atan2(-_charge_dir.x, -_charge_dir.z)
	charge_telegraph.visible = true
	velocity = Vector3.ZERO
	AudioManager.play_sfx("crusher_roar", -2.5, 0.06, 150)


func _process_crusher_states(delta: float, player_pos: Vector3, player_dist: float) -> bool:
	if _charge_recover > 0.0:
		_charge_recover -= delta
		velocity = Vector3.ZERO
		crusher_model.rotation.x = lerpf(crusher_model.rotation.x, 0.0, minf(1.0, delta * 10.0))
		if _torso_pivot:
			_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, 0.12 * sin(_anim_t * 14.0), minf(1.0, delta * 10.0))
		if _head_pivot:
			_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.18, minf(1.0, delta * 10.0))
		if _arm_l_pivot and _arm_r_pivot:
			_arm_l_pivot.rotation.x = lerpf(_arm_l_pivot.rotation.x, 0.0, minf(1.0, delta * 10.0))
			_arm_r_pivot.rotation.x = lerpf(_arm_r_pivot.rotation.x, 0.0, minf(1.0, delta * 10.0))
		return true

	if _charge_windup > 0.0:
		_charge_windup -= delta
		velocity = Vector3.ZERO
		var t := (0.68 - _charge_windup) / 0.68
		crusher_model.scale = Vector3(1.0 + 0.10 * sin(t * 16.0), 0.90, 1.08)
		crusher_model.rotation.x = 0.14 * t
		# Pawing stomp + rearing windup
		if _hip_l and _hip_r:
			_hip_l.rotation.x = sin(t * 18.0) * 0.38
			_hip_r.rotation.x = -0.22
		if _torso_pivot:
			_torso_pivot.rotation.x = 0.20 * t
		if _arm_l_pivot and _arm_r_pivot:
			_arm_l_pivot.rotation.x = 0.65 * t
			_arm_r_pivot.rotation.x = 0.65 * t
		charge_telegraph.visible = int(_charge_windup * 18.0) % 2 == 0 or _charge_windup > 0.25
		if _charge_windup <= 0.0:
			charge_telegraph.visible = false
			_reset_scale()
			_charge_time = 1.05
			crusher_model.rotation.x = -0.22
		return true

	if _charge_time > 0.0:
		_charge_time -= delta

		# Damage player if caught in the charge path
		if player_dist <= 1.65 and _attack_cooldown <= 0.0:
			_attack_cooldown = 0.85
			AudioManager.play_sfx("heavy_slam", -2.0, 0.07, 80)
			if _player_ref.has_method("take_hit"):
				_player_ref.take_hit(36.0)

		velocity = _charge_dir * 13.8
		move_and_slide()
		global_position.y = 0.0

		# Bull-rush pounding stride animation
		_wobble_t += delta * 18.0
		if _hip_l and _hip_r:
			_hip_l.rotation.x = sin(_wobble_t) * 0.85
			_hip_r.rotation.x = -sin(_wobble_t) * 0.85
		if _torso_pivot:
			_torso_pivot.rotation.x = -0.30
			_torso_pivot.rotation.z = sin(_wobble_t) * 0.09
		if _arm_l_pivot and _arm_r_pivot:
			_arm_l_pivot.rotation.x = -0.75
			_arm_r_pivot.rotation.x = -0.75
		crusher_model.position.y = absf(sin(_wobble_t)) * 0.12

		var hit_solid_obstacle := false
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i).get_collider()
			if col == null:
				continue
			if col.is_in_group("barricades") or col.is_in_group("turrets"):
				var cid := col.get_instance_id()
				if not (cid in _charge_hits):
					_charge_hits.append(cid)
					_apply_crusher_impact(col)
				if is_instance_valid(col) and not col.is_queued_for_deletion():
					var chp = col.get("hp")
					if chp != null and float(chp) > 0.0:
						hit_solid_obstacle = true
			elif col is StaticBody3D and not col.is_in_group("enemies"):
				hit_solid_obstacle = true

		# Also catch any nearby turrets/barricades clipped along the charge flank
		for def in get_tree().get_nodes_in_group("defenses"):
			if not is_instance_valid(def) or def.is_queued_for_deletion():
				continue
			if not (def.is_in_group("barricades") or def.is_in_group("turrets")):
				continue
			var id := def.get_instance_id()
			if id in _charge_hits:
				continue
			var d := Vector2(def.global_position.x - global_position.x, def.global_position.z - global_position.z).length()
			if d <= 1.85:
				_charge_hits.append(id)
				_apply_crusher_impact(def)

		if hit_solid_obstacle or _charge_time <= 0.0:
			_charge_time = 0.0
			_charge_recover = 0.65
			_charge_cooldown = 4.2
			crusher_model.rotation.x = 0.0
			crusher_model.position.y = 0.0
			if hit_solid_obstacle:
				AudioManager.play_sfx("heavy_slam", -1.5, 0.07, 80)
				var main := get_tree().current_scene
				if main and main.has_method("add_camera_shake"):
					main.add_camera_shake(0.28)
		return true

	return false


func _apply_crusher_impact(def: Node) -> void:
	if def.has_method("receive_crusher_charge"):
		def.receive_crusher_charge(220.0)
	elif def.has_method("receive_brute_smash"):
		def.receive_brute_smash(220.0)
	AudioManager.play_sfx("heavy_slam", -1.0, 0.07, 85)
	var main := get_tree().current_scene
	if main and main.has_method("add_camera_shake"):
		main.add_camera_shake(0.38)


# ==========================================================
# PLAGUE BEHEMOTH BOSS ABILITIES (SLAM + RUNNER SUMMON)
# ==========================================================
func _process_behemoth_abilities(delta: float, player_pos: Vector3, player_dist: float) -> bool:
	if _slam_windup > 0.0:
		_slam_windup -= delta
		velocity = Vector3.ZERO
		var progress := clampf((0.95 - _slam_windup) / 0.95, 0.0, 1.0)
		behemoth_model.position.y = sin(progress * PI) * 0.55
		if _arm_l_pivot and _arm_r_pivot:
			_arm_l_pivot.rotation.x = lerpf(_arm_l_pivot.rotation.x, 1.85, minf(1.0, delta * 9.0))
			_arm_r_pivot.rotation.x = lerpf(_arm_r_pivot.rotation.x, 1.85, minf(1.0, delta * 9.0))
		if _torso_pivot:
			_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, 0.28 * progress, minf(1.0, delta * 9.0))
		if _head_pivot:
			_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.42 * progress, minf(1.0, delta * 9.0))
		var pulse := 0.85 + 0.15 * sin(progress * 24.0)
		slam_telegraph.visible = true
		slam_telegraph.scale = Vector3(pulse, 1.0, pulse)
		if _slam_windup <= 0.0:
			behemoth_model.position.y = 0.0
			slam_telegraph.visible = false
			slam_telegraph.scale = Vector3.ONE
			_execute_behemoth_slam()
		return true

	if _summon_windup > 0.0:
		_summon_windup -= delta
		velocity = Vector3.ZERO
		var p := (0.55 - _summon_windup) / 0.55
		var s := 1.0 + 0.10 * sin(p * 11.0)
		behemoth_model.scale = Vector3(s, 0.95, s)
		if _arm_l_pivot and _arm_r_pivot:
			_arm_l_pivot.rotation.z = lerpf(0.0, -0.65, sin(p * PI))
			_arm_r_pivot.rotation.z = lerpf(0.0, 0.65, sin(p * PI))
		if _head_pivot:
			_head_pivot.rotation.x = 0.32 * sin(p * PI)
			_head_pivot.rotation.z = sin(p * 26.0) * 0.14
		if _summon_windup <= 0.0:
			_reset_scale()
			if _arm_l_pivot and _arm_r_pivot:
				_arm_l_pivot.rotation.z = 0.0
				_arm_r_pivot.rotation.z = 0.0
			_execute_behemoth_summon()
		return true

	# Trigger telegraphed toxic ground-slam when player or defenses are inside danger zone
	if _slam_cooldown <= 0.0:
		var near_def := _find_nearby_defense(BEHEMOTH_SLAM_RADIUS + 0.6, true)
		if player_dist <= BEHEMOTH_SLAM_RADIUS + 1.2 or near_def != null:
			_slam_windup = 0.95
			_slam_cooldown = 5.6
			slam_telegraph.visible = true
			AudioManager.play_sfx("crusher_roar", -2.0, 0.10)
			return true

	# Trigger periodic Runner summon
	if _summon_cooldown <= 0.0:
		_summon_cooldown = 8.5
		if get_tree().get_nodes_in_group("enemies").size() < 22:
			_summon_windup = 0.55
			AudioManager.play_sfx("zombie_groan", -1.5, 0.15)
			return true

	return false


func _execute_behemoth_slam() -> void:
	var center := Vector3(global_position.x, 0.25, global_position.z)
	_slam_impact_t = 0.34
	AudioManager.play_sfx("behemoth_slam", -1.0, 0.05)

	var main := get_tree().current_scene
	if main and main.has_method("add_camera_shake"):
		main.add_camera_shake(0.62)

	if is_instance_valid(_player_ref):
		var pd := Vector2(_player_ref.global_position.x - center.x, _player_ref.global_position.z - center.z).length()
		if pd <= BEHEMOTH_SLAM_RADIUS and _player_ref.has_method("take_hit"):
			var dmg := 38.0 * lerpf(1.0, 0.70, pd / BEHEMOTH_SLAM_RADIUS)
			_player_ref.take_hit(dmg)

	for def in get_tree().get_nodes_in_group("defenses"):
		if not is_instance_valid(def):
			continue
		var dd := Vector2(def.global_position.x - center.x, def.global_position.z - center.z).length()
		if dd <= BEHEMOTH_SLAM_RADIUS:
			if def.has_method("receive_brute_smash"):
				def.receive_brute_smash(115.0)
			elif def.has_method("take_defense_damage"):
				def.take_defense_damage(115.0, self)

	_spawn_toxic_vfx(center, BEHEMOTH_SLAM_RADIUS)


func _execute_behemoth_summon() -> void:
	var side := global_transform.basis.x
	side.y = 0.0
	if side.length_squared() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()

	for offset_sign: float in [-1.0, 1.0]:
		var spawn_pos: Vector3 = global_position + side * (offset_sign * 1.65) + Vector3(0.0, 0.0, 0.4)
		spawn_pos.x = clampf(spawn_pos.x, -16.0, 16.0)
		spawn_pos.z = clampf(spawn_pos.z, -16.0, 16.0)
		spawn_minion_requested.emit(Kind.RUNNER, spawn_pos)

	_spawn_toxic_vfx(global_position + Vector3(0.0, 0.8, 0.0), 2.1)


func _spawn_toxic_vfx(pos: Vector3, radius: float) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.48
	sm.height = 0.96
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.36, 0.96, 0.20, 0.80)
	sm.material = mat
	orb.mesh = sm
	root.add_child(orb)
	orb.global_position = pos
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(orb, "scale", Vector3(radius * 1.25, radius * 0.55, radius * 1.25), 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.30)
	tw.chain().tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free()
	)

	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.94
	burst.amount = 22
	burst.lifetime = 0.46
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 82.0
	burst.initial_velocity_min = 4.0
	burst.initial_velocity_max = 10.0
	burst.gravity = Vector3(0, -14.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.15, 0.15, 0.15)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(0.45, 0.98, 0.24)
	bm.material = bmat
	burst.mesh = bm
	root.add_child(burst)
	burst.global_position = pos
	burst.emitting = true
	root.get_tree().create_timer(0.6).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)


func _process_spitter(delta: float, player_pos: Vector3, player_dist: float) -> void:
	# Prioritize targeting player barricades (wood/metal) and turrets from range
	var def_target := _find_nearby_defense(60.0, true)
	var aim_pos := player_pos
	if def_target != null:
		aim_pos = def_target.global_position + Vector3(0.0, 0.35, 0.0)

	var to_aim := aim_pos - global_position
	to_aim.y = 0.0
	var aim_dist := to_aim.length()
	var dir_to_aim := to_aim.normalized() if to_aim.length_squared() > 0.01 else Vector3.FORWARD

	var to_player := player_pos - global_position
	to_player.y = 0.0
	var dir_to_player := to_player.normalized() if to_player.length_squared() > 0.01 else Vector3.FORWARD

	# Face target
	var target_yaw := atan2(-dir_to_aim.x, -dir_to_aim.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 8.0))

	if _spit_windup > 0.0:
		_spit_windup -= delta
		var p := clampf((0.32 - _spit_windup) / 0.32, 0.0, 1.0)
		spitter_model.scale = Vector3(1.0 + 0.10 * p, 1.0 - 0.08 * p, 1.0 + 0.10 * p)
		if _torso_pivot:
			_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, 0.30 * p, minf(1.0, delta * 18.0))
		if _head_pivot:
			_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.36 * p, minf(1.0, delta * 18.0))
		if _jaw_pivot:
			_jaw_pivot.rotation.x = lerpf(_jaw_pivot.rotation.x, -0.58 * p, minf(1.0, delta * 20.0))
		velocity = Vector3.ZERO
		if _spit_windup <= 0.0:
			_reset_scale()
			_spit_recoil_t = 0.26
			_launch_acid_spit(_spit_target_pos)
		return

	if _spit_recoil_t > 0.0:
		var rp := _spit_recoil_t / 0.26
		if _torso_pivot:
			_torso_pivot.rotation.x = -0.38 * rp
		if _head_pivot:
			_head_pivot.rotation.x = -0.45 * rp
		if _jaw_pivot:
			_jaw_pivot.rotation.x = -0.25 * rp
		velocity = Vector3.ZERO
		return

	if aim_dist <= 12.2 and _spit_cooldown <= 0.0:
		_spit_target_pos = aim_pos
		_spit_windup = 0.32
		_spit_cooldown = 2.55 * _aggro_scale
		velocity = Vector3.ZERO
		return

	var move_dir := Vector3.ZERO
	if player_dist < 3.8:
		move_dir = _steer_around_cover(-dir_to_player)
	elif aim_dist > (5.0 if is_hunting else 10.5):
		move_dir = _steer_around_cover(dir_to_aim)
	elif aim_dist < 4.5:
		move_dir = _steer_around_cover(-dir_to_aim)

	_update_stuck_state(delta, move_dir.length_squared() > 0.02)
	velocity = move_dir * move_speed * minf(_slow_factor, _shock_slow_factor)
	move_and_slide()
	global_position.y = 0.0

	if _jaw_pivot:
		_jaw_pivot.rotation.x = lerpf(_jaw_pivot.rotation.x, 0.0, minf(1.0, delta * 14.0))
	_animate_locomotion(delta, move_dir.length_squared() > 0.02)


func _launch_acid_spit(target_pos: Vector3) -> void:
	var proj := ACID_SCENE.instantiate()
	var root := get_tree().current_scene
	if root:
		root.add_child(proj)
		var origin := global_position + Vector3(0.0, 1.35, 0.0)
		proj.setup(origin, target_pos, attack_damage, _player_ref)
		AudioManager.play_sfx("acid_spit", -6.0, 0.10, 90)


# Local steering can press into a corner forever. When an enemy that wants to move makes no
# progress, commit to one side for a while; each repeat flips the side and lasts longer.
func _update_stuck_state(delta: float, wants_to_move: bool) -> void:
	_detour_t = maxf(0.0, _detour_t - delta)
	_update_wedge_state(delta, wants_to_move)
	if not wants_to_move:
		_stuck_check_t = 0.0
		_stuck_check_pos = global_position
		return
	_stuck_check_t += delta
	if _stuck_check_t < STUCK_CHECK_INTERVAL:
		return
	var travelled := global_position.distance_to(_stuck_check_pos)
	_stuck_check_t = 0.0
	_stuck_check_pos = global_position
	if travelled < STUCK_MIN_TRAVEL * minf(_slow_factor, _shock_slow_factor) and _is_touching_static_body():
		_detour_side = -_detour_side if _detour_count > 0 else (1.0 if randf() < 0.5 else -1.0)
		_detour_count = mini(_detour_count + 1, 4)
		_detour_t = 0.55 * float(_detour_count)
	elif _detour_t <= 0.0:
		_detour_count = maxi(0, _detour_count - 1)


## Last resort for wide bodies that jitter between props without getting anywhere:
## briefly ignore map cover and walk straight at the target.
func _update_wedge_state(delta: float, wants_to_move: bool) -> void:
	if _squeeze_t > 0.0:
		_squeeze_t -= delta
		if _squeeze_t <= 0.0:
			set_collision_mask_value(1, true)
		return
	_wedge_t += delta
	_wedge_touched = _wedge_touched or _is_touching_static_body()
	if wants_to_move and _wedge_t < WEDGE_CHECK_INTERVAL:
		return
	var travelled := global_position.distance_to(_wedge_pos)
	if wants_to_move and _wedge_touched and travelled < WEDGE_MIN_TRAVEL * minf(_slow_factor, _shock_slow_factor):
		_squeeze_t = 1.6
		_detour_t = 0.0
		set_collision_mask_value(1, false)
	_wedge_t = 0.0
	_wedge_pos = global_position
	_wedge_touched = false


func _is_touching_static_body() -> bool:
	for i in range(get_slide_collision_count()):
		if get_slide_collision(i).get_collider() is StaticBody3D:
			return true
	return false


func _steer_around_cover(desired: Vector3) -> Vector3:
	if _squeeze_t > 0.0:
		return desired
	if _detour_t > 0.0:
		return desired.rotated(Vector3.UP, _detour_side * deg_to_rad(100.0))
	var space := get_world_3d().direct_space_state
	if space == null:
		return desired
	var origin := global_position + Vector3(0, 0.6, 0)
	var ray_len := 2.0 if kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.CRUSHER, Kind.BEHEMOTH] else 1.35

	var q_fwd := PhysicsRayQueryParameters3D.create(origin, origin + desired * ray_len, 1)
	if space.intersect_ray(q_fwd).is_empty():
		return desired

	for angle_deg in [38.0, -38.0, 72.0, -72.0]:
		var candidate := desired.rotated(Vector3.UP, deg_to_rad(angle_deg))
		var q := PhysicsRayQueryParameters3D.create(origin, origin + candidate * ray_len, 1)
		if space.intersect_ray(q).is_empty():
			return candidate
	return desired


func _find_closest_in_group(group_name: String, max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d2 := max_dist * max_dist
	for node in get_tree().get_nodes_in_group(group_name):
		var n3 := node as Node3D
		if n3 == null or not is_instance_valid(n3):
			continue
		var d2 := global_position.distance_squared_to(n3.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = n3
	return best


func _find_nearby_defense(max_dist: float, solid_only: bool) -> Node3D:
	var best: Node3D = null
	var best_d2 := max_dist * max_dist
	for def in get_tree().get_nodes_in_group("defenses"):
		if not is_instance_valid(def):
			continue
		if solid_only and not (def.is_in_group("barricades") or def.is_in_group("turrets")):
			continue
		var d2 := global_position.distance_squared_to(def.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = def
	return best


func _find_blocking_defense(player_pos: Vector3, max_dist: float) -> Node3D:
	var to_p := (player_pos - global_position)
	to_p.y = 0.0
	if to_p.length_squared() < 0.01:
		return null
	var dir := to_p.normalized()
	for node in get_tree().get_nodes_in_group("defenses"):
		var def := node as Node3D
		if def == null or not is_instance_valid(def):
			continue
		if not (def.is_in_group("barricades") or def.is_in_group("turrets")):
			continue
		var to_d: Vector3 = def.global_position - global_position
		to_d.y = 0.0
		var d: float = to_d.length()
		if d < max_dist and to_d.normalized().dot(dir) > 0.40:
			return def
	return null


func _find_blocking_barricade(player_pos: Vector3) -> Node3D:
	var to_p := (player_pos - global_position)
	to_p.y = 0.0
	if to_p.length_squared() < 0.01:
		return null
	var dir := to_p.normalized()
	for node in get_tree().get_nodes_in_group("barricades"):
		var bar := node as Node3D
		if bar == null or not is_instance_valid(bar):
			continue
		var to_b: Vector3 = bar.global_position - global_position
		to_b.y = 0.0
		var d: float = to_b.length()
		if d < 2.2 and to_b.normalized().dot(dir) > 0.45:
			return bar
	return null


func _execute_heavy_smash() -> void:
	_slam_impact_t = 0.28
	if kind == Kind.BEHEMOTH:
		AudioManager.play_sfx("behemoth_slam", -1.0, 0.05)
	elif kind == Kind.JUGGERNAUT:
		AudioManager.play_sfx("heavy_slam", -1.0, 0.06)
	else:
		AudioManager.play_sfx("brute_smash", -1.5, 0.06)
	var smash_dmg := 120.0 if kind == Kind.BEHEMOTH else (95.0 if kind == Kind.JUGGERNAUT else 75.0)
	if is_instance_valid(_smash_target) and _smash_target.has_method("receive_brute_smash"):
		_smash_target.receive_brute_smash(smash_dmg)
	_smash_target = null
	var main := get_tree().current_scene
	if main and main.has_method("add_camera_shake"):
		main.add_camera_shake(0.38)


func apply_electric_shock(duration: float, dps: float, slow_factor: float) -> void:
	if _dead:
		return
	_shock_timer = maxf(_shock_timer, duration)
	_shock_dps = maxf(_shock_dps, dps)
	if kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.CRUSHER, Kind.BEHEMOTH]:
		var heavy_slow := 0.42 if (kind == Kind.JUGGERNAUT or kind == Kind.BEHEMOTH) else 0.32
		_shock_slow_factor = minf(_shock_slow_factor, heavy_slow)
	else:
		_shock_slow_factor = minf(_shock_slow_factor, slow_factor)
	_shock_spark_cd = 0.0
	_shock_audio_cd = 0.22
	_hit_stagger_t = maxf(_hit_stagger_t, 0.14)
	RigHelper.set_meshes_overlay(_meshes, _shock_flash_mat)


func apply_wire_effect(slow_factor: float, dps: float, _delta: float) -> void:
	apply_electric_shock(3.0, dps, slow_factor)


func _spawn_electric_sparks(pos: Vector3, count: int) -> void:
	if not is_inside_tree():
		return
	var root := get_tree().current_scene
	if root:
		RigHelper.spawn_dust_burst(root, pos, Color(0.38, 0.94, 1.0), count, 4.8, 0.24, 0.075)


func _apply_knockback_motion(delta: float) -> void:
	if _knockback_vel.length_squared() < 0.01:
		_knockback_vel = Vector3.ZERO
		return
	move_and_collide(_knockback_vel * delta)
	global_position.y = 0.0
	_knockback_vel *= exp(-KNOCKBACK_DECAY * delta)


func apply_knockback(shot_dir: Vector3, strength: float) -> void:
	if _dead or strength <= 0.0:
		return
	var flat_dir := Vector3(shot_dir.x, 0.0, shot_dir.z)
	if flat_dir.length_squared() < 0.001:
		return
	flat_dir = flat_dir.normalized()
	var resist := 1.0
	match kind:
		Kind.BLOATER:
			resist = 0.65
		Kind.BRUTE, Kind.CRUSHER:
			resist = 0.35
		Kind.JUGGERNAUT, Kind.BEHEMOTH:
			resist = 0.18
	_knockback_vel = (_knockback_vel + flat_dir * (strength * resist * 5.2)).limit_length(6.5)


func take_hit(amount: float, shot_dir: Vector3, ap_ratio: float = 0.25, bypass_armor: bool = false, weapon: String = "") -> bool:
	if _dead:
		return false

	_last_weapon = weapon
	var blocked_by_armor := false
	var actual_dmg := amount
	var plated := _plate_hp > 0.0
	if bypass_armor:
		_damage_plate(amount, weapon)

	if kind == Kind.BRUTE:
		if plated and not bypass_armor and ap_ratio < 0.99 and _is_facing_shot(shot_dir, 0.30):
			blocked_by_armor = true
			actual_dmg = amount * clampf(ap_ratio, 0.22, 0.90)
		else:
			AudioManager.play_sfx("hit", -4.5, 0.10, 35, -0.10)
	elif kind == Kind.JUGGERNAUT:
		if plated and not bypass_armor and _is_facing_shot(shot_dir, 0.22):
			blocked_by_armor = true
			actual_dmg = amount * (0.22 if ap_ratio <= 0.30 else clampf(ap_ratio * 0.42, 0.22, 0.40))
		else:
			AudioManager.play_sfx("hit", -4.0, 0.10, 35, -0.12)
	elif kind == Kind.CRUSHER:
		if plated and not bypass_armor and _is_facing_shot(shot_dir, 0.20):
			blocked_by_armor = true
			actual_dmg = amount * (0.42 if ap_ratio <= 0.30 else clampf(ap_ratio * 0.58, 0.42, 0.68))
		else:
			if not bypass_armor and not _is_facing_shot(shot_dir, -0.35):
				actual_dmg = amount * 1.15
			AudioManager.play_sfx("hit", -4.0, 0.10, 35, -0.08)
	elif kind == Kind.BEHEMOTH:
		AudioManager.play_sfx("hit", -4.0, 0.10, 35, -0.16)
	else:
		AudioManager.play_sfx("hit", -5.0, 0.12, 30)

	hp -= actual_dmg
	_update_hp_bar()

	var flat_dir := Vector3(shot_dir.x, 0.0, shot_dir.z)
	if flat_dir.length_squared() > 0.001:
		_hit_dir = flat_dir.normalized()
		_hit_tilt_local = (global_transform.basis.inverse() * flat_dir.normalized())
	else:
		_hit_tilt_local = Vector3.BACK
	_hit_force = clampf(actual_dmg / 70.0, 0.2, 1.6)
	if blocked_by_armor:
		AudioManager.play_sfx("armor_block", -3.0, 0.08, 50)
		_damage_plate(amount, weapon)
	_apply_flinch(weapon)
	_hit_stagger_t = 0.16
	_hit_flash_t = 0.085
	RigHelper.set_meshes_overlay(_meshes, _armor_flash_mat if blocked_by_armor else _flash_mat)

	if _charge_windup <= 0.0 and _slam_impact_t <= 0.0:
		_active_model().scale = Vector3(1.08, 0.91, 1.08)

	if hp <= 0.0:
		_die()
	return blocked_by_armor


func _reset_scale() -> void:
	_active_model().scale = _base_model_scale()


func _update_hp_bar() -> void:
	if kind == Kind.BEHEMOTH:
		hp_bar_bg.visible = false
		return
	if hp >= max_hp:
		hp_bar_bg.visible = false
		return
	hp_bar_bg.visible = true
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	hp_bar_fill.scale.x = maxf(0.01, ratio)
	hp_bar_fill.position.x = -(1.0 - ratio) * 0.52


func _is_facing_shot(shot_dir: Vector3, min_dot: float) -> bool:
	var forward := -global_transform.basis.z
	return Vector2(forward.x, forward.z).normalized().dot(Vector2(-shot_dir.x, -shot_dir.z).normalized()) > min_dot


## Pistol crits: shots through the middle of the body, or into the back of an armored enemy.
func is_weak_point_hit(hit_pos: Vector3, shot_dir: Vector3) -> bool:
	if _dead:
		return false
	if _plate_hp > 0.0:
		return not _is_facing_shot(shot_dir, -0.35)
	var offset := global_position - hit_pos
	return absf(offset.x * shot_dir.z - offset.z * shot_dir.x) < WEAK_POINT_HALF_WIDTH


func apply_suppression() -> void:
	if _dead:
		return
	var is_heavy_kind := kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.CRUSHER, Kind.BEHEMOTH]
	_slow_factor = minf(_slow_factor, 0.90 if is_heavy_kind else 0.78)
	_slow_timer = maxf(_slow_timer, 0.6)


func _apply_flinch(weapon: String) -> void:
	var strength := float(WEAPON_FLINCH.get(weapon, 0.0))
	_stagger_scale = 0.6 + strength
	if strength <= 0.0 or _flinch_cooldown > 0.0:
		return
	if kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.CRUSHER, Kind.BEHEMOTH]:
		strength *= 0.4
	_flinch_t = 0.05 + 0.17 * strength
	_flinch_cooldown = _flinch_t + 0.30


func _damage_plate(amount: float, weapon: String) -> void:
	if _plate_hp <= 0.0:
		return
	# Defenses wear plates down slowly so breaking them stays the player's job.
	_plate_hp -= amount * float(PLATE_DAMAGE_MULT.get(weapon, 1.0 if weapon != "" else 0.5))
	if _plate_hp <= 0.0:
		_break_plate()


func _break_plate() -> void:
	_plate_hp = 0.0
	AudioManager.play_sfx("armor_break", -1.0, 0.05)
	var root := get_tree().current_scene
	if root == null:
		return
	PulpNoirTheme.spawn_comic_popup(global_position + Vector3(0.0, 2.2, 0.0), "CRACK!", Color(1.0, 0.96, 0.72), 1.2)
	RigHelper.spawn_dust_burst(root, global_position + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.94, 0.62), 16, 6.5, 0.40, 0.10)
	if _last_weapon != "":
		CombatFeel.hit_stop(0.04)
	for mesh_name in PLATE_MESHES[kind]:
		var plate := _active_model().find_child(mesh_name, true, false) as MeshInstance3D
		if plate == null:
			continue
		_meshes.erase(plate)
		plate.material_overlay = null
		plate.reparent(root, true)
		plate.add_to_group("death_fx")
		var side := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		var landing := plate.global_position - _hit_dir * randf_range(0.6, 1.4) + side
		landing.y = 0.08
		var tw := plate.create_tween()
		tw.set_parallel(true)
		tw.tween_property(plate, "global_position", landing, 0.32).set_ease(Tween.EASE_IN)
		tw.tween_property(plate, "rotation", plate.rotation + side * 3.0, 0.32)
		tw.chain().tween_interval(0.8)
		tw.chain().tween_property(plate, "scale", plate.scale * 0.02, 0.25)
		tw.chain().tween_callback(plate.queue_free)


func _die() -> void:
	if _dead:
		return
	_dead = true
	if _last_weapon != "" and kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.CRUSHER, Kind.BEHEMOTH]:
		CombatFeel.hit_stop(0.07 if kind == Kind.BEHEMOTH else 0.055)
	charge_telegraph.visible = false
	slam_telegraph.visible = false
	hp_bar_bg.visible = false
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	if is_instance_valid(body_collider):
		body_collider.set_deferred("disabled", true)

	if kind == Kind.BLOATER:
		_detonate_bloater()
	elif kind == Kind.BEHEMOTH:
		_spawn_toxic_vfx(global_position + Vector3(0.0, 0.8, 0.0), 3.4)
		AudioManager.play_sfx("explosion", -1.5, 0.08)

	_spawn_death_collapse()

	var drop := 6
	var pts := 100
	match kind:
		Kind.RUNNER:
			drop = 8
			pts = 130
		Kind.SPITTER:
			drop = 12
			pts = 180
		Kind.BLOATER:
			drop = 17
			pts = 240
		Kind.BRUTE:
			drop = 26
			pts = 360
		Kind.JUGGERNAUT:
			drop = 36
			pts = 520
		Kind.CRUSHER:
			drop = 32
			pts = 480
		Kind.BEHEMOTH:
			drop = 85
			pts = 1500

	var heavy := kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.CRUSHER, Kind.BEHEMOTH]
	died_enemy.emit(global_position, drop, pts, heavy, int(kind))
	queue_free()


func _spawn_death_collapse() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var m := _active_model()
	if not is_instance_valid(m):
		return

	RigHelper.set_meshes_overlay(_meshes, null)

	if kind == Kind.BLOATER:
		# Bloater bursts outward cleanly
		m.reparent(root, true)
		m.add_to_group("death_fx")
		var btw := root.create_tween()
		btw.set_parallel(true)
		btw.tween_property(m, "scale", Vector3(1.55, 1.35, 1.55), 0.09)
		btw.chain().tween_property(m, "scale", Vector3(0.02, 0.02, 0.02), 0.08)
		btw.chain().tween_callback(func():
			if is_instance_valid(m):
				m.queue_free()
		)
		return

	# Detach visual model onto scene root so enemies_container child count drops immediately for wave logic
	m.reparent(root, true)
	m.add_to_group("death_fx")

	var splat_color := Color(0.36, 0.92, 0.20) if (kind == Kind.SPITTER or kind == Kind.BEHEMOTH) else Color(0.58, 0.14, 0.12)
	var splat_count := 14 if kind == Kind.BEHEMOTH else (10 if kind in [Kind.BRUTE, Kind.JUGGERNAUT, Kind.CRUSHER] else 7)
	RigHelper.spawn_dust_burst(root, global_position + Vector3(0, 0.65, 0), splat_color, splat_count, 4.4, 0.36, 0.11)

	# Splay limbs slightly during fall
	if _arm_l_pivot and _arm_r_pivot:
		var arm_tw := root.create_tween()
		arm_tw.set_parallel(true)
		arm_tw.tween_property(_arm_l_pivot, "rotation", Vector3(-0.7, 0.0, -0.55), 0.22)
		arm_tw.tween_property(_arm_r_pivot, "rotation", Vector3(-0.5, 0.0, 0.55), 0.22)

	var fall_dur := 0.36 if kind == Kind.BEHEMOTH else 0.24
	var hold_dur := 0.45 if kind == Kind.BEHEMOTH else 0.20
	var sink_dur := 0.24
	var target_y := 0.26 if kind == Kind.BEHEMOTH else 0.16

	# Fall away from the shot, and slide further the harder the last hit was.
	var fall_axis := Vector3.UP.cross(_hit_dir).normalized()
	var start_basis := m.global_basis
	var slide := _hit_dir * _hit_force * GameState.combat_intensity
	var target_pos := Vector3(m.global_position.x + slide.x, target_y, m.global_position.z + slide.z)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(angle: float):
		if is_instance_valid(m):
			m.global_basis = Basis(fall_axis, angle) * start_basis
	, 0.0, 1.46, fall_dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "global_position", target_pos, fall_dur).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(m, "scale", Vector3(1.12, 0.84, 1.12), 0.07)
	tw.chain().tween_property(m, "scale", Vector3.ONE, 0.09)
	tw.chain().tween_interval(hold_dur)
	tw.chain().set_parallel(true)
	tw.tween_property(m, "position:y", -0.45, sink_dur)
	tw.tween_property(m, "scale", Vector3(0.75, 0.15, 0.75), sink_dur)
	tw.chain().tween_callback(func():
		if is_instance_valid(m):
			m.queue_free()
	)


func _detonate_bloater() -> void:
	var center := Vector3(global_position.x, 0.3, global_position.z)
	var radius := 3.6

	if is_instance_valid(_player_ref):
		var pd := Vector2(_player_ref.global_position.x - center.x, _player_ref.global_position.z - center.z).length()
		if pd <= radius and _player_ref.has_method("take_hit"):
			_player_ref.take_hit(attack_damage * lerpf(1.0, 0.55, pd / radius))

	for def in get_tree().get_nodes_in_group("defenses"):
		if not is_instance_valid(def):
			continue
		var dd := Vector2(def.global_position.x - center.x, def.global_position.z - center.z).length()
		if dd <= radius:
			if def.has_method("take_defense_damage"):
				def.take_defense_damage(72.0, self)
			elif def.has_method("receive_brute_smash"):
				def.receive_brute_smash(45.0)

	# Chain-damage nearby infected!
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy) or enemy == self:
			continue
		var ed := Vector2(enemy.global_position.x - center.x, enemy.global_position.z - center.z).length()
		if ed <= 3.9 and enemy.has_method("take_hit"):
			var dir: Vector3 = enemy.global_position - center
			dir.y = 0.0
			enemy.take_hit(92.0 * lerpf(1.0, 0.6, ed / 3.9), dir.normalized() if dir.length_squared() > 0.01 else Vector3.FORWARD, 0.85, true)

	_spawn_bloater_vfx(center, radius)
	AudioManager.play_sfx("explosion", -2.5, 0.12, 80)
	var main := get_tree().current_scene
	if main and main.has_method("add_camera_shake"):
		main.add_camera_shake(0.42)


func _spawn_bloater_vfx(pos: Vector3, radius: float) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.84
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.55, 0.12, 0.85)
	sm.material = mat
	orb.mesh = sm
	root.add_child(orb)
	orb.global_position = pos
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(orb, "scale", Vector3.ONE * (radius * 1.15), 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free()
	)

	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = 18
	burst.lifetime = 0.38
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 80.0
	burst.initial_velocity_min = 3.5
	burst.initial_velocity_max = 9.0
	burst.gravity = Vector3(0, -14.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.13, 0.13, 0.13)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(0.95, 0.48, 0.12)
	bm.material = bmat
	burst.mesh = bm
	root.add_child(burst)
	burst.global_position = pos
	burst.emitting = true
	root.get_tree().create_timer(0.50).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)
