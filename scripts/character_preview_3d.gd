extends Node3D

const MALE_MODEL_SCENE := preload("res://assets/models/survivor.glb")
const FEMALE_MODEL_SCENE := preload("res://assets/models/survivor_female.glb")

var _turntable: Node3D
var _model_holder: Node3D
var _survivor_mesh: Node3D
var _key_light: DirectionalLight3D
var _rim_light: OmniLight3D
var _pedestal_ring: MeshInstance3D
var _pedestal_ring_mat: StandardMaterial3D
var _camera: Camera3D

var _hip_l: Node3D
var _hip_r: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _arm_l_pivot: Node3D
var _arm_r_pivot: Node3D
var _weapon_pivot: Node3D
var _meshes: Array[MeshInstance3D] = []
var _skel_rig: Dictionary = {}

var _torso_base_pos := Vector3(0.0, 0.78, 0.0)
var _current_character_id := ""
var _current_skin_id := ""
var _idle_time := 0.0
var _auto_rotate := true
var _yaw := 0.28


func _ready() -> void:
	_build_stage()
	apply_appearance(GameState.selected_character_id, GameState.selected_skin_id)


func _build_stage() -> void:
	# Environment (gl_compatibility safe: BG_COLOR + AMBIENT_SOURCE_COLOR + AgX)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.075, 0.095)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70, 0.74, 0.80)
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# Key directional light
	_key_light = DirectionalLight3D.new()
	_key_light.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
	_key_light.light_color = Color(1.0, 0.94, 0.86)
	_key_light.light_energy = 1.05
	_key_light.shadow_enabled = true
	add_child(_key_light)

	# Fill light (soft cool bounce from front-left)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.4, 2.0, 2.2)
	fill.light_color = Color(0.62, 0.76, 0.92)
	fill.light_energy = 0.55
	fill.omni_range = 7.5
	add_child(fill)

	# Rim light (tinted by selected skin accent)
	_rim_light = OmniLight3D.new()
	_rim_light.position = Vector3(1.9, 2.4, -2.0)
	_rim_light.light_color = Color(0.95, 0.62, 0.24)
	_rim_light.light_energy = 1.1
	_rim_light.omni_range = 7.5
	add_child(_rim_light)

	# Camera framing full survivor head-to-boots cleanly centered in the open right showcase
	_camera = Camera3D.new()
	_camera.fov = 34.0
	_camera.position = Vector3(-0.18, 1.48, 5.55)
	add_child(_camera)
	_camera.look_at(Vector3(-0.18, 0.82, 0.0), Vector3.UP)

	# Gritty industrial steel floor plate
	var floor_mesh := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 4.2
	fm.bottom_radius = 4.2
	fm.height = 0.08
	fm.radial_segments = 24
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.09, 0.10, 0.12)
	fmat.metallic = 0.35
	fmat.roughness = 0.78
	fm.material = fmat
	floor_mesh.mesh = fm
	floor_mesh.position = Vector3(0.0, -0.14, 0.0)
	add_child(floor_mesh)

	# Turntable pedestal
	_turntable = Node3D.new()
	add_child(_turntable)

	var base_plate := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.92
	pm.bottom_radius = 1.04
	pm.height = 0.12
	pm.radial_segments = 8
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.15, 0.16, 0.18)
	pmat.metallic = 0.6
	pmat.roughness = 0.52
	pm.material = pmat
	base_plate.mesh = pm
	base_plate.position = Vector3(0.0, -0.06, 0.0)
	_turntable.add_child(base_plate)

	_pedestal_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.88
	rm.outer_radius = 0.96
	rm.rings = 24
	rm.ring_segments = 10
	_pedestal_ring_mat = StandardMaterial3D.new()
	_pedestal_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pedestal_ring_mat.albedo_color = Color(0.95, 0.62, 0.24, 0.9)
	rm.material = _pedestal_ring_mat
	_pedestal_ring.mesh = rm
	_pedestal_ring.position = Vector3(0.0, 0.005, 0.0)
	_turntable.add_child(_pedestal_ring)

	_model_holder = Node3D.new()
	_turntable.add_child(_model_holder)
	_turntable.rotation.y = _yaw


func rotate_by(delta_rad: float) -> void:
	_yaw += delta_rad
	if is_instance_valid(_turntable):
		_turntable.rotation.y = _yaw


func set_auto_rotate(enabled: bool) -> void:
	_auto_rotate = enabled


func apply_appearance(character_id: String, skin_id: String) -> void:
	var target_char := character_id if GameState.CHARACTER_CATALOG.has(character_id) else "male"
	var target_skin := skin_id if GameState.SKIN_CATALOG.has(skin_id) else "urban_scavenger"

	if target_char != _current_character_id:
		if is_instance_valid(_survivor_mesh):
			_model_holder.remove_child(_survivor_mesh)
			_survivor_mesh.queue_free()
			_survivor_mesh = null
		var packed := FEMALE_MODEL_SCENE if target_char == "female" else MALE_MODEL_SCENE
		var inst := packed.instantiate() as Node3D
		inst.name = "PreviewSurvivorMesh"
		inst.position = Vector3.ZERO
		inst.scale = Vector3(1.25, 1.25, 1.25)
		# Face camera (+Z is toward camera; model faces -Z by default, so rotate PI)
		inst.rotation.y = PI
		_model_holder.add_child(inst)
		_survivor_mesh = inst
		_current_character_id = target_char
		_setup_rig()
		_current_skin_id = ""

	if target_skin != _current_skin_id:
		_apply_skin(target_skin)
		_current_skin_id = target_skin


func _setup_rig() -> void:
	if not is_instance_valid(_survivor_mesh):
		return
	var is_female := (_current_character_id == "female")
	var target_h := 1.74 if is_female else 1.76
	_skel_rig = RigHelper.setup_skeletal_mesh(_survivor_mesh, target_h, is_female)
	if bool(_skel_rig.get("is_skeletal", false)):
		RigHelper.play_skeletal_anim(_skel_rig, "idle", 0.0, 1.0)
	var xf := RigHelper.snapshot_transforms(_survivor_mesh)
	var hip_x := 0.125 if is_female else 0.15
	_hip_l = RigHelper.create_pivot(_survivor_mesh, _survivor_mesh, "HipL", Vector3(-hip_x, 0.76, 0.0), ["LegL", "BootL", "KneePadL"], xf)
	_hip_r = RigHelper.create_pivot(_survivor_mesh, _survivor_mesh, "HipR", Vector3(hip_x, 0.76, 0.0), ["LegR", "BootR", "KneePadR"], xf)
	_torso_pivot = RigHelper.create_pivot(
		_survivor_mesh,
		_survivor_mesh,
		"TorsoPivot",
		Vector3(0.0, 0.78, 0.0),
		["Torso", "JacketHem", "Belt", "Scarf", "PouchL", "PouchR", "Backpack", "Bedroll", "Canister", "Radio", "Antenna"],
		xf
	)
	_torso_base_pos = _torso_pivot.position
	var torso_xf := _torso_pivot.transform
	_head_pivot = RigHelper.create_pivot(
		_survivor_mesh,
		_torso_pivot,
		"HeadPivot",
		Vector3(0.0, 1.36, 0.0),
		["Head", "Helmet", "BeanieCuff", "Hair", "Ponytail", "Goggles"],
		xf,
		torso_xf
	)
	var arm_l_world := Vector3(-0.20, 1.19, -0.02) if is_female else Vector3(-0.24, 1.20, -0.04)
	var arm_r_world := Vector3(0.20, 1.21, -0.01) if is_female else Vector3(0.24, 1.22, 0.0)
	_arm_l_pivot = RigHelper.create_pivot(_survivor_mesh, _torso_pivot, "ArmLPivot", arm_l_world, ["ArmL"], xf, torso_xf)
	_arm_r_pivot = RigHelper.create_pivot(_survivor_mesh, _torso_pivot, "ArmRPivot", arm_r_world, ["ArmR"], xf, torso_xf)
	_weapon_pivot = RigHelper.create_pivot(
		_survivor_mesh,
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
	_weapon_pivot.visible = false
	_meshes = RigHelper.collect_meshes(_survivor_mesh)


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

	if is_instance_valid(_weapon_pivot):
		_weapon_pivot.visible = false

	var ui_accent: Color = sk.get("ui_accent", Color(0.95, 0.62, 0.24))
	if is_instance_valid(_rim_light):
		_rim_light.light_color = ui_accent.lerp(Color.WHITE, 0.25)
	if _pedestal_ring_mat:
		_pedestal_ring_mat.albedo_color = ui_accent


func _process(delta: float) -> void:
	_idle_time += delta
	if _auto_rotate and is_instance_valid(_turntable):
		_yaw += delta * 0.42
		_turntable.rotation.y = _yaw

	var breath := sin(_idle_time * 2.2)
	if is_instance_valid(_torso_pivot):
		_torso_pivot.position.y = _torso_base_pos.y + breath * 0.016
		_torso_pivot.rotation.x = 0.03 + breath * 0.02
	if is_instance_valid(_head_pivot):
		_head_pivot.rotation.y = sin(_idle_time * 0.9) * 0.16
		_head_pivot.rotation.x = -0.02 + cos(_idle_time * 1.4) * 0.03
	if is_instance_valid(_arm_l_pivot):
		_arm_l_pivot.rotation.x = 0.12 + breath * 0.04
	if is_instance_valid(_arm_r_pivot):
		_arm_r_pivot.rotation.x = 0.18 - breath * 0.03
	if is_instance_valid(_weapon_pivot):
		_weapon_pivot.rotation.x = 0.06 + breath * 0.02
