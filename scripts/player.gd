extends CharacterBody3D

signal fired_shot(shake_strength: float)
signal player_damaged(shake_strength: float)
signal died

@export var base_speed: float = 5.4
@export var sprint_speed: float = 8.8
@export var roll_speed: float = 17.5
@export var roll_duration: float = 0.24
@export var base_roll_cooldown: float = 2.8
@export var base_fire_interval: float = 0.145
@export var base_grenade_cooldown: float = 0.90
@export var base_reload_duration: float = 1.35

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const ROCKET_SCENE := preload("res://scenes/rocket_projectile.tscn")
const GRENADE_SCENE := preload("res://scenes/frag_grenade.tscn")
const MALE_MODEL_SCENE := preload("res://assets/models/survivor.glb")
const FEMALE_MODEL_SCENE := preload("res://assets/models/survivor_female.glb")

const SWORD_SLASH_RADIUS := 3.60
const SWORD_HEAVY_RADIUS := 3.85
const SWORD_CONE_MIN_DOT := 0.50 # cos(60 deg) -> strictly frontal ~120 deg max arc
const SWORD_COMBO_RESET_TIME := 1.15
const JUMP_VELOCITY := 8.8
const JUMP_GRAVITY := 25.0
const JUMP_COOLDOWN := 0.85

@onready var model_root: Node3D = $ModelRoot
@onready var muzzle_marker: Marker3D = $ModelRoot/MuzzleMarker
@onready var muzzle_light: OmniLight3D = $ModelRoot/MuzzleLight
@onready var roll_particles: CPUParticles3D = $RollParticles
@onready var hurt_flash_timer: Timer = $HurtFlashTimer

var survivor_mesh: Node3D = null
var _current_character_id: String = ""
var _current_skin_id: String = ""

var aim_world_pos: Vector3 = Vector3(0, 0, -4)
var is_rolling: bool = false
var is_jumping: bool = false
var is_sprinting: bool = false
var roll_timer: float = 0.0
var roll_cooldown_left: float = 0.0
var _jump_y: float = 0.0
var _jump_vel_y: float = 0.0
var _jump_cooldown_left: float = 0.0
var _takeoff_stretch: float = 0.0
var invuln_timer: float = 0.0
var fire_cooldown: float = 0.0
var _roll_dir: Vector3 = Vector3.FORWARD
var _muzzle_flash_timer: float = 0.0
var _walk_bob_time: float = 0.0
var _idle_time: float = 0.0
var _dead: bool = false
var _reload_timer: float = 0.0
var _empty_toast_cooldown: float = 0.0
var _dry_fire_cooldown: float = 0.0
var _roll_grace_timer: float = 0.0
var _swap_hint_cooldown: float = 0.0

# Procedural animation rig pivots & state
var _hip_l: Node3D
var _hip_r: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _arm_l_pivot: Node3D
var _arm_r_pivot: Node3D
var _weapon_pivot: Node3D
var _muzzle_flash_fx: Node3D
var _meshes: Array[MeshInstance3D] = []
var _skel_rig: Dictionary = {}
var _flash_mat: StandardMaterial3D

var _torso_base_pos: Vector3 = Vector3(0.0, 0.78, 0.0)
var _arm_l_base_pos: Vector3 = Vector3(-0.24, 0.42, -0.04)
var _arm_r_base_pos: Vector3 = Vector3(0.24, 0.44, 0.0)
var _weapon_base_pos: Vector3 = Vector3(0.08, 0.38, -0.24)

var _recoil_kick: float = 0.0
var _throw_anim_t: float = 0.0
var _swap_anim_t: float = 0.0
var _land_squash: float = 0.0
var _hurt_stagger_t: float = 0.0
var _dropped_mag_this_reload: bool = false
var _locked_mag_this_reload: bool = false
var _racked_bolt_this_reload: bool = false
var _shell_mat: StandardMaterial3D
var _shell_mesh: BoxMesh
var _mag_mesh: BoxMesh
var _mag_mat: StandardMaterial3D
var _weapon_muzzle_point: Marker3D
var _active_reload_duration: float = 1.35
var _weapon_flash_scale: float = 1.0

# Back-carried sword & automatic hack-and-slash horde escape state
var _back_sword_rig: Dictionary = {}
var _active_sword_rig: Dictionary = {}
var _sword_slash_timer: float = 0.0
var _sword_slash_duration: float = 0.20
var _sword_cooldown: float = 0.0
var _sword_combo_step: int = 0
var _sword_current_step: int = 0
var _sword_combo_reset_timer: float = 0.0
var _sword_escape_boost_timer: float = 0.0
var _sword_start_yaw: float = 0.0
var _sword_end_yaw: float = 0.0
var _facing_yaw: float = 0.0
var _sprint_dust_timer: float = 0.0
var _active_loco_state: String = "idle"

# Faint reddish tactical laser sight along gun firing direction
var _aim_laser_root: Node3D = null
var _aim_laser_beam: MeshInstance3D = null
var _aim_laser_dot: MeshInstance3D = null


func _ready() -> void:
	muzzle_light.visible = false
	hurt_flash_timer.timeout.connect(_on_hurt_flash_end)
	survivor_mesh = $ModelRoot/SurvivorMesh
	_init_projectile_fx_resources()
	_init_aim_laser()
	GameState.character_appearance_changed.connect(_on_character_appearance_changed)
	GameState.weapon_changed.connect(_on_weapon_changed)
	GameState.armor_changed.connect(_on_armor_changed)
	apply_appearance(GameState.selected_character_id, GameState.selected_skin_id)


func _init_projectile_fx_resources() -> void:
	_flash_mat = RigHelper.create_flash_material(Color(1.0, 0.35, 0.25, 0.62))

	_shell_mat = StandardMaterial3D.new()
	_shell_mat.albedo_color = Color(0.92, 0.74, 0.28)
	_shell_mat.metallic = 0.8
	_shell_mat.roughness = 0.25
	_shell_mesh = BoxMesh.new()
	_shell_mesh.size = Vector3(0.035, 0.035, 0.09)
	_shell_mesh.material = _shell_mat

	_mag_mat = StandardMaterial3D.new()
	_mag_mat.albedo_color = Color(0.18, 0.19, 0.20)
	_mag_mat.metallic = 0.6
	_mag_mat.roughness = 0.5
	_mag_mesh = BoxMesh.new()
	_mag_mesh.size = Vector3(0.06, 0.16, 0.08)
	_mag_mesh.material = _mag_mat


func _on_character_appearance_changed(character_id: String, skin_id: String) -> void:
	apply_appearance(character_id, skin_id)


func _on_weapon_changed(_weapon_id: String, _level: int) -> void:
	_rebuild_weapon_visual()


func _on_armor_changed(_armor_id: String, _level: int) -> void:
	_rebuild_armor_visual()


func apply_appearance(character_id: String, skin_id: String) -> void:
	var target_char := character_id if GameState.CHARACTER_CATALOG.has(character_id) else "male"
	var target_skin := skin_id if GameState.SKIN_CATALOG.has(skin_id) else "urban_scavenger"

	if target_char != _current_character_id:
		var use_existing := (_current_character_id == "" and target_char == "male" and is_instance_valid(survivor_mesh))
		if not use_existing:
			if is_instance_valid(survivor_mesh):
				model_root.remove_child(survivor_mesh)
				survivor_mesh.queue_free()
				survivor_mesh = null
			var packed := FEMALE_MODEL_SCENE if target_char == "female" else MALE_MODEL_SCENE
			var inst := packed.instantiate() as Node3D
			inst.name = "SurvivorMesh"
			inst.position = Vector3.ZERO
			inst.scale = Vector3(1.38, 1.38, 1.38)
			model_root.add_child(inst)
			model_root.move_child(inst, 0)
			survivor_mesh = inst
		_current_character_id = target_char
		_setup_procedural_rig()
		_reset_rig_poses()
		_current_skin_id = ""

	if target_skin != _current_skin_id:
		_apply_skin(target_skin)
		_current_skin_id = target_skin


func _setup_procedural_rig() -> void:
	if not is_instance_valid(survivor_mesh):
		return
	var is_female := (_current_character_id == "female")
	var target_h := 1.74 if is_female else 1.76
	_skel_rig = RigHelper.setup_skeletal_mesh(survivor_mesh, target_h, is_female)
	if bool(_skel_rig.get("is_skeletal", false)):
		RigHelper.play_skeletal_anim(_skel_rig, "idle", 0.0, 1.0)
	var xf := RigHelper.snapshot_transforms(survivor_mesh)
	var hip_x := 0.125 if is_female else 0.15
	_hip_l = RigHelper.create_pivot(survivor_mesh, survivor_mesh, "HipL", Vector3(-hip_x, 0.76, 0.0), ["LegL", "BootL", "KneePadL"], xf)
	_hip_r = RigHelper.create_pivot(survivor_mesh, survivor_mesh, "HipR", Vector3(hip_x, 0.76, 0.0), ["LegR", "BootR", "KneePadR"], xf)

	_torso_pivot = RigHelper.create_pivot(
		survivor_mesh,
		survivor_mesh,
		"TorsoPivot",
		Vector3(0.0, 0.78, 0.0),
		["Torso", "JacketHem", "Belt", "Scarf", "PouchL", "PouchR", "Backpack", "Bedroll", "Canister", "Radio", "Antenna"],
		xf
	)
	_torso_base_pos = _torso_pivot.position
	var torso_xf := _torso_pivot.transform
	_head_pivot = RigHelper.create_pivot(
		survivor_mesh,
		_torso_pivot,
		"HeadPivot",
		Vector3(0.0, 1.36, 0.0),
		["Head", "Helmet", "BeanieCuff", "Hair", "Ponytail", "Goggles"],
		xf,
		torso_xf
	)
	var arm_l_world := Vector3(-0.20, 1.19, -0.02) if is_female else Vector3(-0.24, 1.20, -0.04)
	var arm_r_world := Vector3(0.20, 1.21, -0.01) if is_female else Vector3(0.24, 1.22, 0.0)
	_arm_l_pivot = RigHelper.create_pivot(
		survivor_mesh,
		_torso_pivot,
		"ArmLPivot",
		arm_l_world,
		["ArmL"],
		xf,
		torso_xf
	)
	_arm_l_base_pos = _arm_l_pivot.position
	_arm_r_pivot = RigHelper.create_pivot(
		survivor_mesh,
		_torso_pivot,
		"ArmRPivot",
		arm_r_world,
		["ArmR"],
		xf,
		torso_xf
	)
	_arm_r_base_pos = _arm_r_pivot.position
	_weapon_pivot = RigHelper.create_pivot(
		survivor_mesh,
		_torso_pivot,
		"WeaponPivot",
		Vector3(0.08, 1.16, -0.24),
		["RifleReceiver", "RifleBarrel", "RifleSight"],
		xf,
		torso_xf
	)
	for old_name in ["RifleReceiver", "RifleBarrel", "RifleSight"]:
		var old_part := _weapon_pivot.find_child(old_name, true, false) as Node3D
		if old_part:
			old_part.visible = false
	_weapon_base_pos = _weapon_pivot.position

	_weapon_muzzle_point = Marker3D.new()
	_weapon_muzzle_point.name = "WeaponMuzzlePoint"
	_weapon_muzzle_point.position = Vector3(0.0, 0.024, -0.78)
	_weapon_pivot.add_child(_weapon_muzzle_point)

	_muzzle_flash_fx = RigHelper.spawn_muzzle_flash_node(_weapon_pivot, Vector3(0.0, 0.024, -0.78), 0.95)
	_rebuild_weapon_visual()
	_rebuild_armor_visual()
	_rebuild_back_sword_visual()


func _rebuild_back_sword_visual() -> void:
	if not is_instance_valid(_torso_pivot):
		return
	var sk := GameState.get_selected_skin_info(_current_skin_id)
	var accent_col: Color = sk.get("ui_accent", Color(1.0, 0.62, 0.18))
	_back_sword_rig = SwordVFX.build_back_sword(_torso_pivot, accent_col)
	_active_sword_rig = SwordVFX.build_active_slash_sword(model_root, accent_col)
	_set_sword_drawn(_sword_slash_timer > 0.0)
	if is_instance_valid(survivor_mesh):
		_meshes = RigHelper.collect_meshes(survivor_mesh)


func _rebuild_armor_visual() -> void:
	if not is_instance_valid(_torso_pivot):
		return
	var aid := GameState.equipped_armor_id
	var lv := GameState.get_armor_level(aid) if aid != "" else 1
	ArmorVisuals.build_armor(_torso_pivot, aid, lv, false)
	if is_instance_valid(survivor_mesh):
		_meshes = RigHelper.collect_meshes(survivor_mesh)


func _rebuild_weapon_visual() -> void:
	if not is_instance_valid(_weapon_pivot):
		return
	var sk := GameState.get_selected_skin_info(_current_skin_id)
	var gun_col: Color = sk.get("gun", Color(0.12, 0.13, 0.14))
	var sight_col: Color = sk.get("sight", Color(0.95, 0.55, 0.15))
	var wid := GameState.equipped_weapon_id
	var lv := GameState.get_weapon_level(wid)
	var info := WeaponVisuals.build_weapon(_weapon_pivot, wid, lv, gun_col, sight_col)
	if not info.is_empty():
		var m_pos: Vector3 = info.get("muzzle_local", Vector3(0.0, 0.024, -0.78))
		if is_instance_valid(_weapon_muzzle_point):
			_weapon_muzzle_point.position = m_pos
		if is_instance_valid(_muzzle_flash_fx):
			_muzzle_flash_fx.position = m_pos
		if _mag_mesh and info.has("mag_size_vec"):
			_mag_mesh.size = info["mag_size_vec"]
		if _mag_mat and info.has("mag_color"):
			_mag_mat.albedo_color = info["mag_color"]
	match wid:
		"pistol":
			_weapon_base_pos = Vector3(0.08, 0.40, -0.22)
		"lmg":
			_weapon_base_pos = Vector3(0.10, 0.34, -0.22)
		"launcher":
			_weapon_base_pos = Vector3(0.09, 0.36, -0.22)
		_:
			_weapon_base_pos = Vector3(0.08, 0.38, -0.24)
	_weapon_pivot.position = _weapon_base_pos
	if is_instance_valid(survivor_mesh):
		_meshes = RigHelper.collect_meshes(survivor_mesh)
	var st := GameState.get_weapon_stats(wid, lv)
	_weapon_flash_scale = float(st.get("flash_scale", 1.0))


func _make_skin_mat(color: Color, metallic: float = 0.0, roughness: float = 0.82, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = emission_energy
	return mat


func _apply_skin(skin_id: String) -> void:
	if _meshes.is_empty():
		return
	var sk := GameState.get_selected_skin_info(skin_id)
	var m_vest := _make_skin_mat(sk.get("vest", Color(0.24, 0.28, 0.20)), 0.0, 0.82)
	var m_sleeves := _make_skin_mat(sk.get("sleeves", Color(0.21, 0.24, 0.19)), 0.0, 0.84)
	var m_pants := _make_skin_mat(sk.get("pants", Color(0.16, 0.17, 0.18)), 0.0, 0.88)
	var m_boots := _make_skin_mat(sk.get("boots", Color(0.11, 0.09, 0.08)), 0.0, 0.78)
	var m_pack := _make_skin_mat(sk.get("pack", Color(0.35, 0.29, 0.21)), 0.0, 0.85)
	var m_headgear := _make_skin_mat(sk.get("headgear", Color(0.20, 0.22, 0.20)), 0.12 if _current_character_id == "male" else 0.0, 0.72 if _current_character_id == "male" else 0.84)
	var m_accent := _make_skin_mat(sk.get("accent", Color(0.42, 0.29, 0.19)), 0.0, 0.84)
	var m_visor := _make_skin_mat(
		sk.get("visor", Color(0.38, 0.28, 0.16)),
		0.38,
		0.22,
		sk.get("visor_emission", Color.BLACK),
		float(sk.get("visor_emission_energy", 0.0))
	)
	var m_skin := _make_skin_mat(sk.get("skin", Color(0.58, 0.45, 0.37)), 0.0, 0.72)
	var m_hair := _make_skin_mat(sk.get("hair", Color(0.18, 0.12, 0.09)), 0.0, 0.68)
	var m_gun := _make_skin_mat(sk.get("gun", Color(0.12, 0.13, 0.14)), 0.82, 0.42)

	for mesh_node in _meshes:
		if not is_instance_valid(mesh_node):
			continue
		match mesh_node.name:
			"Torso", "JacketHem":
				mesh_node.material_override = m_vest
			"ArmL", "ArmR":
				mesh_node.material_override = m_sleeves
			"LegL", "LegR":
				mesh_node.material_override = m_pants
			"BootL", "BootR":
				mesh_node.material_override = m_boots
			"PouchL", "PouchR", "Backpack", "Belt", "KneePadL", "KneePadR":
				mesh_node.material_override = m_pack
			"Helmet", "BeanieCuff":
				mesh_node.material_override = m_headgear
			"Scarf", "Bedroll", "Canister":
				mesh_node.material_override = m_accent
			"Goggles":
				mesh_node.material_override = m_visor
			"Head":
				mesh_node.material_override = m_skin
			"Hair", "Ponytail":
				mesh_node.material_override = m_hair
			"Radio", "Antenna":
				mesh_node.material_override = m_gun
	_current_skin_id = skin_id
	_rebuild_weapon_visual()
	_rebuild_back_sword_visual()


func reset_player(spawn_pos: Vector3) -> void:
	apply_appearance(GameState.selected_character_id, GameState.selected_skin_id)
	global_position = spawn_pos
	velocity = Vector3.ZERO
	is_rolling = false
	is_jumping = false
	is_sprinting = false
	roll_timer = 0.0
	_jump_y = 0.0
	_jump_vel_y = 0.0
	_jump_cooldown_left = 0.0
	_takeoff_stretch = 0.0
	_facing_yaw = rotation.y
	_sprint_dust_timer = 0.0
	_active_loco_state = "idle"
	roll_cooldown_left = 0.0
	invuln_timer = 0.0
	fire_cooldown = 0.0
	_reload_timer = 0.0
	_empty_toast_cooldown = 0.0
	_dry_fire_cooldown = 0.0
	_roll_grace_timer = 0.18
	_recoil_kick = 0.0
	_throw_anim_t = 0.0
	_land_squash = 0.0
	_hurt_stagger_t = 0.0
	_dropped_mag_this_reload = false
	_locked_mag_this_reload = false
	_racked_bolt_this_reload = false
	_sword_slash_timer = 0.0
	_sword_cooldown = 0.0
	_sword_combo_step = 0
	_sword_current_step = 0
	_sword_combo_reset_timer = 0.0
	_sword_escape_boost_timer = 0.0
	_set_sword_drawn(false)
	GameState.grenade_cooldown = 0.0
	GameState.player_reloading = false
	GameState.player_reload_progress = 0.0
	GameState.player_reload_time_left = 0.0
	_dead = false
	model_root.rotation = Vector3.ZERO
	model_root.position = Vector3.ZERO
	model_root.scale = Vector3.ONE
	RigHelper.set_meshes_overlay(_meshes, null)
	PulpNoirTheme.restore_outlines(_meshes)
	_reset_rig_poses()
	visible = true


func _reset_rig_poses() -> void:
	if _hip_l:
		_hip_l.rotation = Vector3.ZERO
	if _hip_r:
		_hip_r.rotation = Vector3.ZERO
	if _torso_pivot:
		_torso_pivot.rotation = Vector3.ZERO
		_torso_pivot.position = _torso_base_pos
	if _head_pivot:
		_head_pivot.rotation = Vector3.ZERO
	if _arm_l_pivot:
		_arm_l_pivot.rotation = Vector3.ZERO
		_arm_l_pivot.position = _arm_l_base_pos
	if _arm_r_pivot:
		_arm_r_pivot.rotation = Vector3.ZERO
		_arm_r_pivot.position = _arm_r_base_pos
	if _weapon_pivot:
		_weapon_pivot.rotation = Vector3.ZERO
		_weapon_pivot.position = _weapon_base_pos
	if _muzzle_flash_fx:
		_muzzle_flash_fx.visible = false


func get_roll_ready_ratio() -> float:
	var max_cd := maxf(0.25, JUMP_COOLDOWN * GameState.roll_cooldown_mult)
	if _jump_cooldown_left <= 0.0:
		return 1.0
	return clampf(1.0 - (_jump_cooldown_left / max_cd), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if _dead:
		if is_instance_valid(_aim_laser_root):
			_aim_laser_root.visible = false
		return
	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		velocity = Vector3.ZERO
		if is_instance_valid(_aim_laser_root):
			_aim_laser_root.visible = false
		_update_idle_menu_pose(delta)
		return

	_idle_time += delta
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	if roll_cooldown_left > 0.0:
		roll_cooldown_left = maxf(0.0, roll_cooldown_left - delta)
	if _jump_cooldown_left > 0.0:
		_jump_cooldown_left = maxf(0.0, _jump_cooldown_left - delta)
	if _takeoff_stretch > 0.0:
		_takeoff_stretch = move_toward(_takeoff_stretch, 0.0, delta * 7.5)
	if _roll_grace_timer > 0.0:
		_roll_grace_timer = maxf(0.0, _roll_grace_timer - delta)
	if fire_cooldown > 0.0:
		fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if _empty_toast_cooldown > 0.0:
		_empty_toast_cooldown = maxf(0.0, _empty_toast_cooldown - delta)
	if _dry_fire_cooldown > 0.0:
		_dry_fire_cooldown = maxf(0.0, _dry_fire_cooldown - delta)
	if _swap_hint_cooldown > 0.0:
		_swap_hint_cooldown = maxf(0.0, _swap_hint_cooldown - delta)
	if _swap_anim_t > 0.0:
		_swap_anim_t = maxf(0.0, _swap_anim_t - delta)
	if GameState.grenade_cooldown > 0.0:
		GameState.grenade_cooldown = maxf(0.0, GameState.grenade_cooldown - delta)
	if _recoil_kick > 0.0:
		_recoil_kick = move_toward(_recoil_kick, 0.0, delta * 13.0)
	if _throw_anim_t > 0.0:
		_throw_anim_t = maxf(0.0, _throw_anim_t - delta)
	if _land_squash > 0.0:
		_land_squash = move_toward(_land_squash, 0.0, delta * 7.5)
	if _hurt_stagger_t > 0.0:
		_hurt_stagger_t = maxf(0.0, _hurt_stagger_t - delta)
	if _sword_cooldown > 0.0:
		_sword_cooldown = maxf(0.0, _sword_cooldown - delta)
	if _sword_combo_reset_timer > 0.0:
		_sword_combo_reset_timer = maxf(0.0, _sword_combo_reset_timer - delta)
		if _sword_combo_reset_timer <= 0.0:
			_sword_combo_step = 0
	if _sword_escape_boost_timer > 0.0:
		_sword_escape_boost_timer = maxf(0.0, _sword_escape_boost_timer - delta)
	if _sword_slash_timer > 0.0:
		_update_sword_slash_visual(delta)
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer -= delta
		if _muzzle_flash_timer <= 0.0:
			muzzle_light.visible = false
			if _muzzle_flash_fx:
				_muzzle_flash_fx.visible = false

	if GameState.player_reloading:
		_reload_timer -= delta
		GameState.player_reload_time_left = maxf(0.0, _reload_timer)
		GameState.player_reload_progress = clampf(1.0 - (_reload_timer / maxf(0.1, _active_reload_duration)), 0.0, 1.0)
		var wid_rld := GameState.equipped_weapon_id
		var rld_pitch := 0.14 if wid_rld == "pistol" else (-0.16 if (wid_rld == "lmg" or wid_rld == "launcher") else 0.0)
		if not _dropped_mag_this_reload and GameState.player_reload_progress >= 0.22:
			_dropped_mag_this_reload = true
			_spawn_dropped_mag()
		if not _locked_mag_this_reload and GameState.player_reload_progress >= 0.58:
			_locked_mag_this_reload = true
			AudioManager.play_sfx("reload_mag_in", -2.0, 0.04, 0, rld_pitch)
		if not _racked_bolt_this_reload and GameState.player_reload_progress >= 0.80:
			_racked_bolt_this_reload = true
			AudioManager.play_sfx("reload_bolt_rack", -2.0, 0.04, 0, rld_pitch)
		if _reload_timer <= 0.0:
			_finish_reload()
	else:
		_reload_timer = 0.0

	_update_aim()

	if Input.is_action_just_pressed("swap_weapon") and not is_rolling and GameState.build_mode == GameState.BuildMode.NONE:
		try_swap_weapon()

	if Input.is_action_just_pressed("reload") and not GameState.player_reloading:
		if GameState.player_mag_ammo < GameState.player_mag_size and GameState.player_reserve_ammo > 0:
			_start_reload()

	var w_stats := GameState.get_weapon_stats(GameState.equipped_weapon_id)
	var move_input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_dir := Vector3(move_input.x, 0.0, move_input.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	# Spacebar Jump trigger (with small ground VFX and smooth airborne arc)
	if Input.is_action_just_pressed("roll") and _roll_grace_timer <= 0.0 and not is_jumping and not is_rolling and _jump_cooldown_left <= 0.0:
		_start_jump()

	if is_jumping:
		_jump_vel_y -= JUMP_GRAVITY * delta
		_jump_y += _jump_vel_y * delta
		if _jump_y <= 0.0:
			_jump_y = 0.0
			_jump_vel_y = 0.0
			is_jumping = false
			_land_squash = 1.0
			var root_scene := get_tree().current_scene
			if root_scene:
				SwordVFX.spawn_jump_ground_vfx(root_scene, global_position, true)
			AudioManager.play_sfx("wood_hit", -9.0, 0.10, 0, -0.35)
			var micro := _skel_rig.get("micro_anim", null) as BodyMicroAnim
			if is_instance_valid(micro):
				micro.add_impulse(0.95, 0.0, 0.22)

	if is_rolling:
		roll_timer -= delta
		velocity = _roll_dir * roll_speed
		var progress := 1.0 - clampf(roll_timer / roll_duration, 0.0, 1.0)
		var angle := progress * TAU
		model_root.rotation.x = -angle
		model_root.position.y = 0.92 * (1.0 - cos(angle)) + sin(progress * PI) * 0.24
		var stretch := sin(progress * PI) * 0.09
		model_root.scale = Vector3(1.0 - stretch * 0.7, 1.0 + stretch, 1.0 - stretch * 0.7)
		if _hip_l and _hip_r:
			_hip_l.rotation.x = 1.08
			_hip_r.rotation.x = 1.08
		if _torso_pivot:
			_torso_pivot.rotation.x = -0.36
			_torso_pivot.rotation.y = 0.0
			_torso_pivot.rotation.z = 0.0
		if _weapon_pivot:
			_weapon_pivot.position = Vector3(0.08, 0.30, -0.14)
			_weapon_pivot.rotation = Vector3(-0.45, 0.0, 0.0)
		if roll_timer <= 0.0:
			is_rolling = false
			model_root.rotation.x = 0.0
			model_root.rotation.z = 0.0
			model_root.position.y = 0.0
			_land_squash = 1.0
			RigHelper.spawn_dust_burst(get_tree().current_scene, global_position + Vector3(0, 0.12, 0), Color(0.55, 0.52, 0.46), 8, 2.8, 0.26, 0.10)
	else:
		var move_len := move_dir.length()
		var wants_sprint := Input.is_action_pressed("sprint") and move_len > 0.12
		is_sprinting = wants_sprint
		var escape_mult := 1.32 if _sword_escape_boost_timer > 0.0 else 1.0
		var move_mult := GameState.player_speed_mult * GameState.get_armor_speed_mult() * float(w_stats.get("move_speed_mult", 1.0)) * escape_mult
		var walk_spd := base_speed * move_mult
		var run_spd := sprint_speed * move_mult
		var target_spd := run_spd if is_sprinting else walk_spd
		var target_vel := move_dir * target_spd
		var accel := 42.0 if move_len > 0.12 else 34.0
		velocity = velocity.move_toward(target_vel, accel * delta)

		# Smooth directional facing: face aim cursor during combat actions or idle; face movement direction while walking/sprinting freely
		var combat_aiming := Input.is_action_pressed("shoot") or _recoil_kick > 0.08 or _sword_slash_timer > 0.0 or _throw_anim_t > 0.0
		var desired_dir := Vector3.ZERO
		if combat_aiming or move_len <= 0.12:
			desired_dir = Vector3(aim_world_pos.x - global_position.x, 0.0, aim_world_pos.z - global_position.z)
		else:
			desired_dir = move_dir
		var yaw_delta := 0.0
		if desired_dir.length_squared() > 0.04:
			var target_yaw := atan2(-desired_dir.x, -desired_dir.z)
			var turn_rate := 22.0 if combat_aiming else (16.0 if is_sprinting else 12.5)
			var prev_yaw := _facing_yaw
			_facing_yaw = lerp_angle(_facing_yaw, target_yaw, minf(1.0, delta * turn_rate))
			yaw_delta = wrapf(_facing_yaw - prev_yaw, -PI, PI)
			rotation.y = _facing_yaw

		_update_procedural_locomotion_and_actions(delta, move_dir, walk_spd, run_spd, yaw_delta)

	move_and_slide()
	global_position.y = 0.0
	global_position.x = clampf(global_position.x, -16.8, 16.8)
	global_position.z = clampf(global_position.z, -16.8, 16.8)

	# Manual frontal back-sword hack-and-slash on [F]
	if Input.is_action_just_pressed("sword_slash") and not is_rolling and _sword_slash_timer <= 0.0 and _sword_cooldown <= 0.0:
		try_sword_slash()

	_update_aim_laser()

	# Shooting (only when not in defense build mode, not reloading, and not mid-sword-slash)
	if not is_rolling and _sword_slash_timer <= 0.0 and GameState.build_mode == GameState.BuildMode.NONE:
		if GameState.player_reloading:
			if Input.is_action_just_pressed("shoot") and GameState.player_mag_ammo <= 0 and _dry_fire_cooldown <= 0.0:
				_dry_fire_cooldown = 0.14
				AudioManager.play_sfx("dry_fire", -4.5, 0.04)
		elif (Input.is_action_pressed("shoot") and fire_cooldown <= 0.0) or (Input.is_action_just_pressed("shoot") and GameState.player_mag_ammo <= 0 and GameState.player_reserve_ammo <= 0 and _dry_fire_cooldown <= 0.0):
			if GameState.player_mag_ammo > 0:
				_fire_weapon(w_stats)
			elif GameState.player_reserve_ammo > 0:
				_start_reload()
			else:
				fire_cooldown = 0.30
				_dry_fire_cooldown = 0.12
				AudioManager.play_sfx("dry_fire", -2.0, 0.04)
				if _empty_toast_cooldown <= 0.0:
					_empty_toast_cooldown = 2.6
					GameState.emit_toast("OUT OF AMMO! Scavenge Specials or Swap Weapon [Q]!", Color(0.96, 0.32, 0.24))


func try_swap_weapon() -> bool:
	if _dead or is_rolling:
		return false
	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		return false
	if GameState.swap_active_weapon():
		_swap_anim_t = 0.22
		fire_cooldown = maxf(fire_cooldown, 0.15)
		AudioManager.play_sfx("weapon_swap", -2.5, 0.05)
		return true
	if _swap_hint_cooldown <= 0.0:
		_swap_hint_cooldown = 2.2
		AudioManager.play_sfx("empty", -5.0, 0.04)
		GameState.emit_toast("No Primary equipped yet — buy SMG, AR, LMG, or Launcher in Shop!", Color(0.95, 0.68, 0.28))
	return false


func play_swap_anim() -> void:
	_swap_anim_t = 0.22
	fire_cooldown = maxf(fire_cooldown, 0.14)
	AudioManager.play_sfx("weapon_swap", -2.5, 0.05)


func _update_idle_menu_pose(delta: float) -> void:
	_idle_time += delta
	if bool(_skel_rig.get("is_skeletal", false)):
		RigHelper.play_skeletal_anim(_skel_rig, "idle", 0.16, 1.0)
	if _torso_pivot:
		_torso_pivot.position.y = 0.78 + sin(_idle_time * 2.2) * 0.015
		_torso_pivot.rotation = Vector3.ZERO
	if _head_pivot:
		_head_pivot.rotation.y = sin(_idle_time * 1.1) * 0.08


func _update_procedural_locomotion_and_actions(delta: float, move_dir: Vector3, walk_spd: float, run_spd: float, yaw_delta: float = 0.0) -> void:
	var blend := minf(1.0, delta * 14.0)
	var flat_vel := Vector3(velocity.x, 0.0, velocity.z)
	var actual_spd := flat_vel.length()
	var is_moving := actual_spd > 0.35 or move_dir.length() > 0.12
	var ref_spd := run_spd if is_sprinting else walk_spd

	# Transform actual velocity into player-local axes (forward is -Z, right is +X)
	var local_move := global_transform.basis.inverse() * flat_vel
	var fwd_ratio := clampf(-local_move.z / maxf(0.1, ref_spd), -1.0, 1.0)
	var right_ratio := clampf(local_move.x / maxf(0.1, ref_spd), -1.0, 1.0)
	var is_backpedaling := is_moving and fwd_ratio < -0.32
	var is_skeletal := bool(_skel_rig.get("is_skeletal", false))

	if is_skeletal:
		if is_jumping:
			_active_loco_state = "jump"
			# Calm airborne poise instead of frantic mid-air running
			RigHelper.play_skeletal_anim(_skel_rig, "walk", 0.14, 0.24)
		elif not is_moving:
			_active_loco_state = "idle"
			RigHelper.play_skeletal_anim(_skel_rig, "idle", 0.18, 1.0)
		elif is_sprinting and not is_backpedaling:
			_active_loco_state = "run"
			var spd_ratio := clampf(actual_spd / maxf(0.1, sprint_speed), 0.55, 1.35)
			RigHelper.play_skeletal_anim(_skel_rig, "run", 0.14, 1.02 * spd_ratio)
		else:
			_active_loco_state = "walk"
			var spd_ratio := clampf(actual_spd / maxf(0.1, base_speed), 0.45, 1.35)
			var walk_cadence := 0.76 * spd_ratio
			if is_backpedaling:
				walk_cadence = -0.72 * spd_ratio
			RigHelper.play_skeletal_anim(_skel_rig, "walk", 0.16, walk_cadence)

	# Sprint footstep dust puffs (only while grounded)
	if not is_jumping and is_moving and is_sprinting and not is_backpedaling:
		_sprint_dust_timer -= delta
		if _sprint_dust_timer <= 0.0:
			_sprint_dust_timer = 0.24
			var root_scene := get_tree().current_scene
			if root_scene:
				RigHelper.spawn_dust_burst(root_scene, global_position + Vector3(0.0, 0.08, 0.0), Color(0.62, 0.58, 0.52), 3, 1.8, 0.22, 0.06)
	else:
		_sprint_dust_timer = 0.05

	var leg_l_x := 0.0
	var leg_r_x := 0.0
	var target_bob_y := 0.0
	var torso_lean_x := 0.0
	var torso_lean_z := 0.0
	var torso_twist_y := 0.0
	var torso_bob_y := 0.78 + sin(_idle_time * 2.5) * 0.014

	if is_moving:
		var spd_mult := clampf(actual_spd / maxf(0.1, base_speed), 0.5, 1.65)
		var dir_sign := -1.0 if fwd_ratio < -0.25 else 1.0
		_walk_bob_time += delta * (12.6 if is_sprinting else 9.0) * spd_mult * dir_sign
		var swing := sin(_walk_bob_time)
		var stride_amp := (0.64 if is_sprinting else 0.40) * minf(1.15, spd_mult)
		leg_l_x = swing * stride_amp
		leg_r_x = -swing * stride_amp
		target_bob_y = 0.0 if is_skeletal else absf(swing) * (0.075 if is_sprinting else 0.038)
		torso_bob_y = 0.78 + absf(cos(_walk_bob_time)) * (0.025 if is_sprinting else 0.014)
		torso_lean_x = -fwd_ratio * (0.14 if is_sprinting else 0.06)
		torso_lean_z = -right_ratio * (0.10 if is_sprinting else 0.05)
		torso_twist_y = -swing * (0.065 if is_sprinting else 0.035)
	else:
		_walk_bob_time = lerpf(_walk_bob_time, roundf(_walk_bob_time / PI) * PI, minf(1.0, delta * 8.0))

	if _hip_l and _hip_r:
		_hip_l.rotation.x = lerpf(_hip_l.rotation.x, leg_l_x, blend)
		_hip_r.rotation.x = lerpf(_hip_r.rotation.x, leg_r_x, blend)

	if is_jumping:
		model_root.position.y = _jump_y
	else:
		model_root.position.y = lerpf(model_root.position.y, target_bob_y, blend)
	var target_pitch := (clampf(_jump_vel_y * 0.016, -0.10, 0.12) if is_jumping else (-0.09 if (is_sprinting and not is_backpedaling) else (-0.025 if (is_moving and not is_backpedaling) else (0.03 if is_backpedaling else 0.0))))
	var bank_scale := 1.45 if is_sprinting else 0.65
	var target_bank := clampf(-yaw_delta * bank_scale, -0.15, 0.15) if is_moving else 0.0
	model_root.rotation.x = lerpf(model_root.rotation.x, target_pitch, minf(1.0, delta * 12.0))
	model_root.rotation.z = lerpf(model_root.rotation.z, target_bank, minf(1.0, delta * 12.0))

	# Feed smooth spring-physics body micro-animations (breathing, turns, jump/land, female secondary physics)
	var micro := _skel_rig.get("micro_anim", null) as BodyMicroAnim
	if is_instance_valid(micro):
		var spd_norm := clampf(actual_spd / maxf(0.1, sprint_speed), 0.0, 1.2)
		var yaw_rate := yaw_delta / maxf(0.001, delta)
		micro.set_motion_state(local_move, spd_norm, is_sprinting, is_jumping, _jump_vel_y, yaw_rate, _walk_bob_time)

	# Takeoff stretch & landing squash recovery
	if hurt_flash_timer.is_stopped():
		var sq := _land_squash * 0.14 - _takeoff_stretch * 0.10
		var target_scale := Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
		model_root.scale = model_root.scale.lerp(target_scale, minf(1.0, delta * 18.0))

	# Recoil & hurt kick
	var recoil_pitch := _recoil_kick * 0.075
	var hurt_pitch := 0.0
	if _hurt_stagger_t > 0.0:
		hurt_pitch = sin((_hurt_stagger_t / 0.20) * PI) * 0.22

	# Base weapon and arm poses
	var weap_pos := _weapon_base_pos
	var weap_rot := Vector3(0.0, 0.0, 0.0)
	var arm_l_rot := Vector3(0.0, 0.0, 0.0)
	var arm_r_rot := Vector3(0.0, 0.0, 0.0)

	if is_moving:
		var walk_sway := cos(_walk_bob_time)
		weap_pos.x += walk_sway * 0.015
		weap_pos.y += absf(sin(_walk_bob_time)) * 0.016
		weap_rot.z += walk_sway * 0.025
		arm_l_rot.x += walk_sway * 0.08
		arm_r_rot.x -= walk_sway * 0.08
	else:
		weap_pos.y += sin(_idle_time * 2.5 - 0.3) * 0.010

	# Weapon swap micro-animation
	if _swap_anim_t > 0.0:
		var sp := sin((_swap_anim_t / 0.22) * PI)
		weap_pos.y -= sp * 0.11
		weap_pos.z += sp * 0.06
		weap_rot.x -= sp * 0.36
		weap_rot.z += sp * 0.32
		arm_r_rot.x -= sp * 0.24
		arm_l_rot.x -= sp * 0.14

	# Reload animation synced with GameState.player_reload_progress (0..1)
	if GameState.player_reloading:
		var p := GameState.player_reload_progress
		if p < 0.25:
			var t := p / 0.25
			weap_rot.z = lerpf(0.0, 0.56, t)
			weap_rot.x = lerpf(0.0, -0.32, t)
			weap_pos.y += lerpf(0.0, -0.09, t)
			arm_l_rot.x = lerpf(0.0, -0.62, t)
			arm_l_rot.z = lerpf(0.0, 0.30, t)
		elif p < 0.72:
			var t := (p - 0.25) / 0.47
			weap_rot.z = 0.56
			weap_rot.x = -0.32 + sin(t * PI) * 0.08
			weap_pos.y += -0.09 + (0.04 if t > 0.75 else 0.0)
			arm_l_rot.x = lerpf(-0.62, 0.08, t)
			arm_l_rot.z = lerpf(0.30, -0.06, t)
		else:
			var t := (p - 0.72) / 0.28
			var slap := sin(t * PI)
			weap_rot.z = lerpf(0.56, 0.0, t)
			weap_rot.x = lerpf(-0.32, 0.0, t) + slap * 0.08
			weap_pos.y += lerpf(-0.09, 0.0, t)
			weap_pos.z += slap * 0.05
			arm_l_rot.x = lerpf(0.08, 0.0, t) - slap * 0.22
			arm_l_rot.z = lerpf(-0.06, 0.0, t)
		torso_lean_x -= 0.08

	# Grenade throw arm wind-up & whip animation
	if _throw_anim_t > 0.0:
		var tp := 1.0 - (_throw_anim_t / 0.36)
		if tp < 0.34:
			var t := tp / 0.34
			arm_l_rot.x = lerpf(arm_l_rot.x, 1.35, t)
			arm_l_rot.z = lerpf(arm_l_rot.z, -0.35, t)
			torso_twist_y += lerpf(0.0, 0.28, t)
			weap_rot.y -= 0.16 * t
		elif tp < 0.76:
			var t := (tp - 0.34) / 0.42
			arm_l_rot.x = lerpf(1.35, -1.55, t)
			arm_l_rot.z = lerpf(-0.35, 0.18, t)
			torso_twist_y += lerpf(0.28, -0.22, t)
			torso_lean_x -= 0.16 * sin(t * PI)
			weap_rot.y -= lerpf(0.16, 0.0, t)
		else:
			var t := (tp - 0.76) / 0.24
			arm_l_rot.x = lerpf(-1.55, 0.0, t)
			arm_l_rot.z = lerpf(0.18, 0.0, t)
			torso_twist_y += lerpf(-0.22, 0.0, t)

	# Firing recoil kickback
	weap_pos.z += _recoil_kick * 0.13
	weap_rot.x += _recoil_kick * 0.14
	arm_r_rot.x += _recoil_kick * 0.16
	if not GameState.player_reloading and _throw_anim_t <= 0.0:
		arm_l_rot.x += _recoil_kick * 0.12

	# Sword hack-and-slash torso & arm follow-through (strictly frontal)
	if _sword_slash_timer > 0.0:
		var sp := 1.0 - clampf(_sword_slash_timer / maxf(0.05, _sword_slash_duration), 0.0, 1.0)
		var swing_curve := sin(sp * PI)
		if _sword_current_step == 0:
			torso_twist_y += lerpf(-0.48, 0.54, sp)
			arm_r_rot.x -= swing_curve * 0.95
			arm_r_rot.y += lerpf(-0.72, 0.78, sp)
		elif _sword_current_step == 1:
			torso_twist_y += lerpf(0.48, -0.54, sp)
			arm_r_rot.x -= swing_curve * 0.95
			arm_r_rot.y += lerpf(0.72, -0.78, sp)
		else:
			torso_twist_y += lerpf(-0.62, 0.68, sp)
			torso_lean_x -= 0.16 * swing_curve
			arm_r_rot.x -= swing_curve * 1.08
			arm_l_rot.x -= swing_curve * 0.45

	if _torso_pivot:
		_torso_pivot.position.y = lerpf(_torso_pivot.position.y, torso_bob_y, blend)
		_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, torso_lean_x + recoil_pitch + hurt_pitch, minf(1.0, delta * 18.0))
		_torso_pivot.rotation.y = lerpf(_torso_pivot.rotation.y, torso_twist_y, minf(1.0, delta * 16.0))
		_torso_pivot.rotation.z = lerpf(_torso_pivot.rotation.z, torso_lean_z, blend)

	if _head_pivot:
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, -torso_twist_y * 0.65, minf(1.0, delta * 16.0))
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, -torso_lean_x * 0.35 + hurt_pitch * 0.5, minf(1.0, delta * 16.0))

	if _arm_l_pivot:
		_arm_l_pivot.rotation = _arm_l_pivot.rotation.lerp(arm_l_rot, minf(1.0, delta * 22.0))
	if _arm_r_pivot:
		_arm_r_pivot.rotation = _arm_r_pivot.rotation.lerp(arm_r_rot, minf(1.0, delta * 24.0))
	if _weapon_pivot:
		_weapon_pivot.position = _weapon_pivot.position.lerp(weap_pos, minf(1.0, delta * 26.0))
		_weapon_pivot.rotation = _weapon_pivot.rotation.lerp(weap_rot, minf(1.0, delta * 26.0))


func _start_reload() -> void:
	if GameState.player_reloading or GameState.player_reserve_ammo <= 0:
		return
	if GameState.player_mag_ammo >= GameState.player_mag_size:
		return
	var w_stats := GameState.get_weapon_stats(GameState.equipped_weapon_id)
	_active_reload_duration = float(w_stats.get("reload_time", base_reload_duration))
	GameState.player_reloading = true
	_reload_timer = _active_reload_duration
	_dropped_mag_this_reload = false
	_locked_mag_this_reload = false
	_racked_bolt_this_reload = false
	GameState.player_reload_time_left = _active_reload_duration
	GameState.player_reload_progress = 0.0
	var wid := GameState.equipped_weapon_id
	var rld_pitch := 0.14 if wid == "pistol" else (-0.16 if (wid == "lmg" or wid == "launcher") else 0.0)
	AudioManager.play_sfx("reload_mag_out", -2.5, 0.04, 0, rld_pitch)
	GameState.stats_changed.emit()


func _finish_reload() -> void:
	var needed := maxi(0, GameState.player_mag_size - GameState.player_mag_ammo)
	var take := mini(needed, GameState.player_reserve_ammo)
	GameState.player_mag_ammo += take
	GameState.player_reserve_ammo -= take
	GameState.save_active_weapon_ammo()
	GameState.player_reloading = false
	_reload_timer = 0.0
	GameState.player_reload_progress = 0.0
	GameState.player_reload_time_left = 0.0
	if not _racked_bolt_this_reload:
		var wid := GameState.equipped_weapon_id
		var rld_pitch := 0.14 if wid == "pistol" else (-0.16 if (wid == "lmg" or wid == "launcher") else 0.0)
		AudioManager.play_sfx("reload_bolt_rack", -2.0, 0.04, 0, rld_pitch)
	GameState.stats_changed.emit()


func try_throw_grenade() -> bool:
	if _dead or is_rolling:
		return false
	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		return false
	if GameState.grenade_cooldown > 0.0:
		return false
	if GameState.grenade_ammo <= 0:
		AudioManager.play_sfx("empty", -3.0)
		GameState.emit_toast("Out of Frag Grenades! Restock in Armory or Crates.", Color(0.95, 0.35, 0.28))
		return false

	GameState.grenade_ammo -= 1
	GameState.grenade_cooldown = base_grenade_cooldown
	_throw_anim_t = 0.36
	GameState.stats_changed.emit()

	var stats := GameState.get_grenade_stats()
	var origin := global_position + Vector3(0, 1.5, 0)
	var dest := aim_world_pos
	dest.y = 0.0
	var offset := dest - global_position
	offset.y = 0.0
	if offset.length() > 11.5:
		dest = global_position + offset.normalized() * 11.5

	var g := GRENADE_SCENE.instantiate()
	get_tree().current_scene.add_child(g)
	g.setup(origin, dest, float(stats["damage"]), float(stats["blast_radius"]))
	AudioManager.play_sfx("grenade_throw", -2.5, 0.08)
	return true


var _mouse_screen_pos: Vector2 = Vector2(-1.0, -1.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_mouse_screen_pos = event.position


func _update_aim() -> void:
	var joy_aim := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if joy_aim.length() > 0.35:
		aim_world_pos = global_position + Vector3(joy_aim.x, 0.0, joy_aim.y).normalized() * 7.0
		return

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var mouse_pos := _mouse_screen_pos if _mouse_screen_pos.x >= 0.0 else get_viewport().get_mouse_position()
	var ray_origin := cam.project_ray_origin(mouse_pos)
	var ray_dir := cam.project_ray_normal(mouse_pos)
	var plane := Plane(Vector3.UP, 0.9)
	var hit: Variant = plane.intersects_ray(ray_origin, ray_dir)
	if hit is Vector3:
		aim_world_pos = hit


func _start_jump() -> void:
	is_jumping = true
	_jump_vel_y = JUMP_VELOCITY
	_jump_y = 0.02
	_takeoff_stretch = 1.0
	_jump_cooldown_left = maxf(0.25, JUMP_COOLDOWN * GameState.roll_cooldown_mult)
	invuln_timer = maxf(invuln_timer, 0.34)
	var root_scene := get_tree().current_scene
	if root_scene:
		SwordVFX.spawn_jump_ground_vfx(root_scene, global_position, false)
	var micro := _skel_rig.get("micro_anim", null) as BodyMicroAnim
	if is_instance_valid(micro):
		micro.add_impulse(-0.68, 0.0, 0.25)
	AudioManager.play_sfx("roll", -4.0, 0.08, 0, 0.35)


func _start_roll(move_dir: Vector3) -> void:
	is_rolling = true
	roll_timer = roll_duration
	invuln_timer = roll_duration + 0.10
	roll_cooldown_left = maxf(0.25, base_roll_cooldown * GameState.roll_cooldown_mult)

	if move_dir.length_squared() > 0.04:
		_roll_dir = move_dir.normalized()
	else:
		var fwd := -global_transform.basis.z
		_roll_dir = Vector3(fwd.x, 0.0, fwd.z).normalized()

	look_at(global_position + _roll_dir, Vector3.UP)
	_facing_yaw = rotation.y
	roll_particles.restart()
	roll_particles.emitting = true
	AudioManager.play_sfx("roll", -2.0, 0.08)


func _fire_weapon(w_stats: Dictionary) -> void:
	fire_cooldown = maxf(0.045, float(w_stats.get("fire_interval", base_fire_interval)))
	GameState.player_mag_ammo = maxi(0, GameState.player_mag_ammo - 1)
	GameState.save_active_weapon_ammo()

	var spawn_pos := _weapon_muzzle_point.global_position if is_instance_valid(_weapon_muzzle_point) else muzzle_marker.global_position
	muzzle_marker.global_position = spawn_pos
	muzzle_light.global_position = spawn_pos

	var target_flat := Vector3(aim_world_pos.x, spawn_pos.y, aim_world_pos.z)
	var dir := (target_flat - spawn_pos)
	if dir.length_squared() < 0.01:
		dir = -global_transform.basis.z
	dir.y = 0.0
	dir = dir.normalized()

	var spread_deg := float(w_stats.get("spread_deg", 1.5))
	if spread_deg > 0.01:
		var spread_rad := deg_to_rad(spread_deg)
		dir = dir.rotated(Vector3.UP, randf_range(-spread_rad, spread_rad)).normalized()

	var is_launcher := bool(w_stats.get("is_launcher", false))
	if is_launcher:
		var rocket := ROCKET_SCENE.instantiate()
		get_tree().current_scene.add_child(rocket)
		rocket.setup(
			spawn_pos,
			dir,
			float(w_stats.get("bullet_speed", 30.0)),
			float(w_stats.get("damage", GameState.player_damage)),
			float(w_stats.get("splash_radius", 3.1)),
			float(w_stats.get("ap_ratio", 1.0)),
			float(w_stats.get("max_range", 18.0)),
			float(w_stats.get("knockback", 2.8))
		)
		var back_pos := global_position + Vector3(0.0, 1.05, 0.0) - dir * 0.55
		RigHelper.spawn_dust_burst(get_tree().current_scene, back_pos, Color(0.68, 0.64, 0.58), 6, 3.2, 0.28, 0.10)
	else:
		var bullet := BULLET_SCENE.instantiate()
		get_tree().current_scene.add_child(bullet)
		bullet.setup(
			spawn_pos,
			dir,
			float(w_stats.get("bullet_speed", 48.0)),
			float(w_stats.get("damage", GameState.player_damage)),
			false,
			float(w_stats.get("ap_ratio", 0.25)),
			float(w_stats.get("knockback", 0.0)),
			w_stats.get("tracer_color", Color(1.0, 0.78, 0.34, 1.0)),
			w_stats.get("tracer_size", Vector3(0.07, 0.07, 0.55)),
			w_stats.get("impact_color", Color(0.85, 0.22, 0.16)),
			int(w_stats.get("impact_count", 5))
		)

	_recoil_kick = float(w_stats.get("recoil_kick", 1.0))
	var f_scale := float(w_stats.get("flash_scale", 1.0))
	var f_color: Color = w_stats.get("flash_color", Color(1.0, 0.72, 0.34))
	muzzle_light.light_color = f_color
	muzzle_light.light_energy = 1.25 * f_scale
	muzzle_light.visible = true
	if _muzzle_flash_fx:
		_muzzle_flash_fx.visible = true
		_muzzle_flash_fx.rotation.z = randf() * TAU
		var s := f_scale * randf_range(0.85, 1.22)
		_muzzle_flash_fx.scale = Vector3(s, s, s)
	_muzzle_flash_timer = 0.045
	if not is_launcher:
		_spawn_shell_casing()

	var sfx_name := String(w_stats.get("sfx", "gunshot"))
	var sfx_db := float(w_stats.get("sfx_db", -5.0))
	var pitch_off := 0.08 if (GameState.equipped_weapon_id == "pistol" and int(w_stats.get("level", 1)) >= 3) else 0.0
	if GameState.equipped_weapon_id == "pistol" and int(w_stats.get("level", 1)) >= 3:
		sfx_db -= 2.0
	AudioManager.play_sfx(sfx_name, sfx_db, 0.06, 0, pitch_off)

	var low_ammo_threshold := maxi(1, int(floor(float(GameState.player_mag_size) * 0.20)))
	if GameState.player_mag_ammo > 0 and GameState.player_mag_ammo <= low_ammo_threshold:
		var urgency := 1.0 - float(GameState.player_mag_ammo - 1) / float(maxi(1, low_ammo_threshold))
		AudioManager.play_sfx("low_ammo", -6.5 + urgency * 1.5, 0.02, 0, urgency * 0.18)

	fired_shot.emit(float(w_stats.get("shake", 0.10)))

	if GameState.player_mag_ammo <= 0 and GameState.player_reserve_ammo > 0:
		_start_reload()
	else:
		GameState.stats_changed.emit()


func _spawn_shell_casing() -> void:
	var root := get_tree().current_scene
	if root == null or _shell_mesh == null:
		return
	var shell := MeshInstance3D.new()
	shell.mesh = _shell_mesh
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shell)
	var origin := global_position + global_transform.basis * Vector3(0.19, 1.40, -0.42)
	shell.global_position = origin
	var right := global_transform.basis.x.normalized()
	var back := global_transform.basis.z.normalized()
	var land_pos := Vector3(origin.x, 0.04, origin.z) + right * randf_range(0.55, 0.95) + back * randf_range(0.05, 0.40)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(shell, "global_position:x", land_pos.x, 0.26)
	tw.tween_property(shell, "global_position:z", land_pos.z, 0.26)
	tw.tween_property(shell, "rotation", Vector3(randf_range(4.0, 9.0), randf_range(3.0, 7.0), randf_range(4.0, 9.0)), 0.26)
	tw.tween_method(func(t: float):
		if is_instance_valid(shell):
			shell.global_position.y = lerpf(origin.y, 0.04, t) + sin(t * PI) * 0.42
	, 0.0, 1.0, 0.26)
	tw.chain().tween_interval(0.18)
	tw.chain().tween_callback(func():
		if is_instance_valid(shell):
			shell.queue_free()
	)


func _spawn_dropped_mag() -> void:
	var root := get_tree().current_scene
	if root == null or _mag_mesh == null:
		return
	var mag := MeshInstance3D.new()
	mag.mesh = _mag_mesh
	mag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mag)
	var origin := global_position + global_transform.basis * Vector3(0.10, 1.22, -0.40)
	mag.global_position = origin
	var land_pos := Vector3(origin.x, 0.05, origin.z) + global_transform.basis.x * randf_range(-0.25, 0.15)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mag, "global_position", land_pos, 0.25).set_ease(Tween.EASE_IN)
	tw.tween_property(mag, "rotation", Vector3(1.5, randf_range(-1.0, 1.0), 0.4), 0.25)
	tw.chain().tween_interval(0.55)
	tw.chain().tween_property(mag, "scale", Vector3.ZERO, 0.16)
	tw.chain().tween_callback(func():
		if is_instance_valid(mag):
			mag.queue_free()
	)


func take_hit(amount: float) -> void:
	if _dead or invuln_timer > 0.0:
		return
	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		return

	var dr := GameState.get_armor_damage_reduction()
	var final_dmg := maxf(1.0, amount * (1.0 - dr))
	GameState.player_hp = maxf(0.0, GameState.player_hp - final_dmg)
	GameState.stats_changed.emit()
	invuln_timer = 0.42
	_hurt_stagger_t = 0.20
	if dr >= 0.25:
		AudioManager.play_sfx("armor_clang", -5.5, 0.08)
	AudioManager.play_sfx("player_hurt", -2.0, 0.06)
	player_damaged.emit(0.32)

	model_root.scale = Vector3(1.12, 0.90, 1.12)
	RigHelper.set_meshes_overlay(_meshes, _flash_mat)
	hurt_flash_timer.start(0.12)

	if GameState.player_hp <= 0.0:
		_dead = true
		died.emit()


func _on_hurt_flash_end() -> void:
	model_root.scale = Vector3.ONE
	RigHelper.set_meshes_overlay(_meshes, null)
	PulpNoirTheme.restore_outlines(_meshes)


func _set_sword_drawn(drawn: bool) -> void:
	var sheathed := _back_sword_rig.get("sheathed_sword", null) as Node3D
	if is_instance_valid(sheathed):
		sheathed.visible = not drawn
	var active_piv := _active_sword_rig.get("pivot", null) as Node3D
	if is_instance_valid(active_piv):
		active_piv.visible = drawn
	if is_instance_valid(_weapon_pivot):
		_weapon_pivot.visible = not drawn


func try_sword_slash() -> bool:
	if _dead or is_rolling or _sword_slash_timer > 0.0 or _sword_cooldown > 0.0:
		return false
	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		return false

	# Always slash strictly in front of the character (facing / aim direction)
	var slash_dir := Vector3(aim_world_pos.x - global_position.x, 0.0, aim_world_pos.z - global_position.z)
	if slash_dir.length_squared() < 0.01:
		slash_dir = -global_transform.basis.z
	slash_dir.y = 0.0
	if slash_dir.length_squared() > 0.001:
		slash_dir = slash_dir.normalized()
	else:
		slash_dir = Vector3.FORWARD

	_sword_current_step = _sword_combo_step
	_sword_combo_step = (_sword_combo_step + 1) % 3
	_sword_combo_reset_timer = SWORD_COMBO_RESET_TIME

	var is_heavy := (_sword_current_step >= 2)
	_sword_slash_duration = 0.24 if is_heavy else 0.19
	_sword_slash_timer = _sword_slash_duration
	_sword_cooldown = 0.45 if is_heavy else 0.12

	var world_yaw := atan2(-slash_dir.x, -slash_dir.z)
	var local_yaw := wrapf(world_yaw - global_rotation.y, -PI, PI)
	# Swing arc strictly within ~120 deg frontal cone (-60 deg to +60 deg)
	if _sword_current_step == 0:
		_sword_start_yaw = local_yaw - deg_to_rad(60.0)
		_sword_end_yaw = local_yaw + deg_to_rad(60.0)
	elif _sword_current_step == 1:
		_sword_start_yaw = local_yaw + deg_to_rad(60.0)
		_sword_end_yaw = local_yaw - deg_to_rad(60.0)
	else:
		_sword_start_yaw = local_yaw - deg_to_rad(62.0)
		_sword_end_yaw = local_yaw + deg_to_rad(62.0)

	_set_sword_drawn(true)
	var active_piv := _active_sword_rig.get("pivot", null) as Node3D
	if is_instance_valid(active_piv):
		active_piv.rotation = Vector3(
			deg_to_rad(-8.0 if _sword_current_step == 0 else (8.0 if _sword_current_step == 1 else -4.0)),
			_sword_start_yaw,
			deg_to_rad(18.0 if _sword_current_step == 0 else (-18.0 if _sword_current_step == 1 else 8.0))
		)

	var hit_radius := SWORD_HEAVY_RADIUS if is_heavy else SWORD_SLASH_RADIUS
	var slash_dmg := 80.0 if is_heavy else (58.0 if _sword_current_step == 1 else 52.0)
	var knock_str := 3.6 if is_heavy else (2.8 if _sword_current_step == 1 else 2.5)

	var scene_root := get_tree().current_scene
	if scene_root:
		SwordVFX.spawn_slash_arc(scene_root, global_position, world_yaw, _sword_current_step, hit_radius)

	var hits := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node3D):
			continue
		var en := e as Node3D
		if en.get("_dead") == true:
			continue
		var diff := en.global_position - global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist > hit_radius:
			continue
		var push_dir := diff.normalized() if dist > 0.001 else slash_dir
		# Strictly frontal ~120 deg cone (half-angle 60 deg -> cos(60 deg) = 0.50); never hits behind player
		if slash_dir.dot(push_dir) < SWORD_CONE_MIN_DOT:
			continue
		if en.has_method("take_hit"):
			en.take_hit(slash_dmg, push_dir, 0.72, is_heavy)
		if en.has_method("apply_knockback"):
			en.apply_knockback(push_dir, knock_str)
		if scene_root:
			SwordVFX.spawn_hit_slash_fx(scene_root, en.global_position, is_heavy)
		hits += 1

	if is_heavy:
		_sword_escape_boost_timer = 0.30
		if scene_root:
			RigHelper.spawn_dust_burst(scene_root, global_position + slash_dir * 0.8 + Vector3(0.0, 0.14, 0.0), Color(0.88, 0.76, 0.56), 7, 4.0, 0.24, 0.09)

	var micro := _skel_rig.get("micro_anim", null) as BodyMicroAnim
	if is_instance_valid(micro):
		var lat := 0.55 if _sword_current_step == 0 else (-0.55 if _sword_current_step == 1 else 0.75)
		micro.add_impulse(0.22, lat, 0.45 if is_heavy else 0.28)

	AudioManager.play_sfx("roll", -1.5, 0.08, 0, 0.26 if is_heavy else 0.46)
	if hits > 0:
		AudioManager.play_sfx("shield_clang", -5.5, 0.12, 40, 0.28 if not is_heavy else 0.14)
	fired_shot.emit(0.18 if is_heavy else 0.12)
	return true


func _update_sword_slash_visual(delta: float) -> void:
	_sword_slash_timer = maxf(0.0, _sword_slash_timer - delta)
	var active_piv := _active_sword_rig.get("pivot", null) as Node3D
	if is_instance_valid(active_piv):
		var t := 1.0 - clampf(_sword_slash_timer / maxf(0.05, _sword_slash_duration), 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - t, 3.0)
		active_piv.rotation.y = lerpf(_sword_start_yaw, _sword_end_yaw, eased)
	if _sword_slash_timer <= 0.0:
		_set_sword_drawn(false)


func _init_aim_laser() -> void:
	_aim_laser_root = Node3D.new()
	_aim_laser_root.name = "AimLaserSight"
	_aim_laser_root.top_level = true
	_aim_laser_root.visible = false
	add_child(_aim_laser_root)

	# Subtle reddish tactical laser (normal alpha mix — no harsh additive bloom)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	beam_mat.albedo_color = Color(0.92, 0.14, 0.12, 0.20)
	beam_mat.no_depth_test = false

	var bm := BoxMesh.new()
	bm.size = Vector3(0.014, 0.014, 1.0)
	bm.material = beam_mat

	_aim_laser_beam = MeshInstance3D.new()
	_aim_laser_beam.name = "AimLaserBeam"
	_aim_laser_beam.mesh = bm
	_aim_laser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim_laser_root.add_child(_aim_laser_beam)

	var dot_mat := StandardMaterial3D.new()
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	dot_mat.albedo_color = Color(1.0, 0.20, 0.16, 0.46)

	var sm := SphereMesh.new()
	sm.radius = 0.044
	sm.height = 0.088
	sm.radial_segments = 10
	sm.rings = 6
	sm.material = dot_mat

	_aim_laser_dot = MeshInstance3D.new()
	_aim_laser_dot.name = "AimLaserDot"
	_aim_laser_dot.mesh = sm
	_aim_laser_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim_laser_root.add_child(_aim_laser_dot)


func _update_aim_laser() -> void:
	if not is_instance_valid(_aim_laser_root):
		return
	var show_laser := (
		not _dead
		and not is_rolling
		and _sword_slash_timer <= 0.0
		and GameState.build_mode == GameState.BuildMode.NONE
		and (GameState.phase == GameState.Phase.PLAYING or GameState.phase == GameState.Phase.PREP)
	)
	_aim_laser_root.visible = show_laser
	if not show_laser:
		return

	var origin := _weapon_muzzle_point.global_position if is_instance_valid(_weapon_muzzle_point) else (global_position + Vector3(0.0, 1.38, 0.0))
	var target_flat := Vector3(aim_world_pos.x, origin.y, aim_world_pos.z)
	var dir := target_flat - origin
	if dir.length_squared() < 0.01:
		dir = -global_transform.basis.z
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = Vector3.FORWARD
	else:
		dir = dir.normalized()

	var max_len := 18.0
	var best_dist := max_len
	var hit_surface := false
	var space := get_world_3d().direct_space_state
	if space:
		# Dual-height raycast (muzzle height + zombie/cover chest height 0.90m) with hit_from_inside=true
		# so the laser always stops cleanly at the first zombie, car, barrier, defense, or wall.
		var ray_heights := [origin.y, 0.90]
		for ry in ray_heights:
			var r_from := Vector3(origin.x, float(ry), origin.z)
			var r_to := r_from + dir * best_dist
			var q := PhysicsRayQueryParameters3D.create(r_from, r_to, 1 | 4 | 8)
			q.collide_with_areas = false
			q.collide_with_bodies = true
			q.hit_from_inside = true
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var hp: Vector3 = hit["position"]
				var hd := Vector2(hp.x - origin.x, hp.z - origin.z).length()
				if hd < best_dist:
					best_dist = hd
					hit_surface = true

	var clamped_dist := maxf(0.02, best_dist)
	var end_pos := origin + dir * clamped_dist
	if is_instance_valid(_aim_laser_beam):
		_aim_laser_beam.global_transform = Transform3D(
			Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(1.0, 1.0, clamped_dist)),
			origin + dir * (clamped_dist * 0.5)
		)
	if is_instance_valid(_aim_laser_dot):
		_aim_laser_dot.global_position = end_pos
		_aim_laser_dot.visible = hit_surface or clamped_dist < max_len - 0.05
