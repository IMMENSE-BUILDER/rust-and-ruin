extends Node3D

signal soldier_clicked

const SOLDIER_MODEL_SCENE := preload("res://assets/models/survivor.glb")

const LINE_POOLS := {
	"wave_clear": [
		{
			"tag": "HOLD CLEARED",
			"text": "Outstanding hold, survivor! Grab more firepower now — wipe out the next wave and take back this block!",
			"voice": "res://assets/audio/voices/vance_wave_1.ogg",
			"emotion": "proud",
		},
		{
			"tag": "SECTOR REPORT",
			"text": "You broke their rush cold! Re-arm fast, push harder, and clear every infected off these streets!",
			"voice": "res://assets/audio/voices/vance_wave_2.ogg",
			"emotion": "hyped",
		},
		{
			"tag": "COMBAT BRIEF",
			"text": "That perimeter held because of you! Upgrade your kit now — hundreds more rotters are massing outside!",
			"voice": "res://assets/audio/voices/vance_wave_3.ogg",
			"emotion": "urgent",
		},
		{
			"tag": "VETERAN PRAISE",
			"text": "That's how a veteran fights! Load up on steel and thunder — leave zero infected standing next round!",
			"voice": "res://assets/audio/voices/vance_wave_4.ogg",
			"emotion": "proud",
		},
	],
	"weapon_buy": [
		{
			"tag": "NEW FIREPOWER",
			"text": "Now THAT is serious military iron! Put those rounds center-mass and shred the horde!",
			"voice": "res://assets/audio/voices/vance_wbuy_1.ogg",
			"emotion": "hyped",
		},
		{
			"tag": "WEAPONS HOT",
			"text": "Locked, loaded, and lethal! Take that piece out there and paint the pavement!",
			"voice": "res://assets/audio/voices/vance_wbuy_2.ogg",
			"emotion": "hyped",
		},
		{
			"tag": "CALIBER UP",
			"text": "Heavy caliber approved! Tear straight through those armored Brutes and reclaim this street!",
			"voice": "res://assets/audio/voices/vance_wbuy_3.ogg",
			"emotion": "proud",
		},
	],
	"weapon_upgrade": [
		{
			"tag": "WEAPON TUNED",
			"text": "Tuned for maximum lethality! Send those freaks back into the dirt twice as fast!",
			"voice": "res://assets/audio/voices/vance_wupg_1.ogg",
			"emotion": "hyped",
		},
		{
			"tag": "BALLISTICS UP",
			"text": "Tighter grouping, heavier punch! Get back out there and free this sector!",
			"voice": "res://assets/audio/voices/vance_wupg_2.ogg",
			"emotion": "proud",
		},
		{
			"tag": "ARMOR PIERCER",
			"text": "More stopping power locked in! Punch through heavy shields and keep the intersection clear!",
			"voice": "res://assets/audio/voices/vance_wupg_3.ogg",
			"emotion": "tactical",
		},
	],
	"armor_gear": [
		{
			"tag": "ARMOR SECURED",
			"text": "Strapped up and plated tight! Shrug off their claws and keep hammering the line!",
			"voice": "res://assets/audio/voices/vance_armor_1.ogg",
			"emotion": "proud",
		},
		{
			"tag": "IRON VANGUARD",
			"text": "Extra plating, extra grit! Stand your ground until this street is ours!",
			"voice": "res://assets/audio/voices/vance_armor_2.ogg",
			"emotion": "proud",
		},
	],
	"defense_gear": [
		{
			"tag": "FORTIFIED",
			"text": "Fortifications win wars! Lock down the lanes and turn that horde into scrap!",
			"voice": "res://assets/audio/voices/vance_def_1.ogg",
			"emotion": "tactical",
		},
		{
			"tag": "IRON DEFENSE",
			"text": "Now the perimeter's got teeth! Hold the choke points and annihilate every wave!",
			"voice": "res://assets/audio/voices/vance_def_2.ogg",
			"emotion": "hyped",
		},
	],
	"supply": [
		{
			"tag": "RESUPPLIED",
			"text": "Magazines topped off and steel patched up! Go out there and drop more zombies!",
			"voice": "res://assets/audio/voices/vance_supply_1.ogg",
			"emotion": "tactical",
		},
		{
			"tag": "LINE RESTORED",
			"text": "Perimeter patched and belt fed! Hit the next wave twice as hard, soldier!",
			"voice": "res://assets/audio/voices/vance_supply_2.ogg",
			"emotion": "proud",
		},
	],
	"equip": [
		{
			"tag": "LOADOUT SET",
			"text": "Good weapon choice for this fight! Keep your sights sharp and stack 'em high!",
			"voice": "res://assets/audio/voices/vance_equip_1.ogg",
			"emotion": "tactical",
		},
		{
			"tag": "LOCKED IN",
			"text": "Weapon chambered and ready! Tear through the infected and hold that intersection!",
			"voice": "res://assets/audio/voices/vance_equip_2.ogg",
			"emotion": "tactical",
		},
	],
	"countdown_10s": [
		{
			"tag": "10s WARNING",
			"text": "Ten seconds to wave drop! Lock in your loadout and get ready, soldier!",
			"voice": "res://assets/audio/voices/vance_count10_1.ogg",
			"emotion": "urgent",
		},
		{
			"tag": "WAVE INBOUND",
			"text": "Horde's closing fast — ten seconds left on the armory! Finish gearing up!",
			"voice": "res://assets/audio/voices/vance_count10_2.ogg",
			"emotion": "urgent",
		},
	],
	"countdown_5s": [
		{
			"tag": "FINAL COUNTDOWN",
			"text": "Five seconds! Weapons hot — get ready to hold the line!",
			"voice": "res://assets/audio/voices/vance_count5_1.ogg",
			"emotion": "intense",
		},
		{
			"tag": "BREACH IMMINENT",
			"text": "Five seconds till breach! Lock and load, they're right on top of us!",
			"voice": "res://assets/audio/voices/vance_count5_2.ogg",
			"emotion": "intense",
		},
	],
}

enum AnimState {
	IDLE,
	SALUTE,
	FIST_PUMP,
}

var _rise_body: Node3D
var _soldier_root: Node3D
var _pad_ring_mat: StandardMaterial3D
var _comms_led_mat: StandardMaterial3D
var _name_label_3d: Label3D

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
var _time: float = 0.0
var _anim_state: AnimState = AnimState.IDLE
var _anim_timer: float = 0.0
var _anim_duration: float = 0.0
var _comms_pulse_timer: float = 0.0

var _line_bags: Dictionary = {}
var _last_lines: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	visible = false
	_build_soldier()


func _make_mat(color: Color, metallic: float = 0.0, roughness: float = 0.80, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 10
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _build_soldier() -> void:
	_rise_body = Node3D.new()
	_rise_body.name = "SoldierRiseBody"
	add_child(_rise_body)

	# Low tactical command pad at feet
	var pad_mat := _make_mat(Color(0.11, 0.13, 0.12), 0.72, 0.38)
	var pad := MeshInstance3D.new()
	var pcm := CylinderMesh.new()
	pcm.top_radius = 0.56
	pcm.bottom_radius = 0.64
	pcm.height = 0.12
	pcm.radial_segments = 8
	pcm.material = pad_mat
	pad.mesh = pcm
	pad.position = Vector3(0.0, 0.06, 0.0)
	_rise_body.add_child(pad)

	_pad_ring_mat = StandardMaterial3D.new()
	_pad_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pad_ring_mat.albedo_color = Color(0.42, 0.92, 0.48)

	var pad_ring := MeshInstance3D.new()
	var prm := TorusMesh.new()
	prm.inner_radius = 0.54
	prm.outer_radius = 0.61
	prm.rings = 24
	prm.ring_segments = 6
	prm.material = _pad_ring_mat
	pad_ring.mesh = prm
	pad_ring.position = Vector3(0.0, 0.125, 0.0)
	pad_ring.scale = Vector3(1.0, 0.32, 1.0)
	pad_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rise_body.add_child(pad_ring)

	# Subtle warm tactical key light on the soldier
	var soldier_light := OmniLight3D.new()
	soldier_light.position = Vector3(0.25, 2.35, 1.15)
	soldier_light.light_color = Color(0.98, 0.88, 0.68)
	soldier_light.light_energy = 0.65
	soldier_light.omni_range = 3.2
	_rise_body.add_child(soldier_light)

	# Instantiate soldier character mesh (faces -Z by default; rotate PI to face +Z toward camera/player)
	_soldier_root = SOLDIER_MODEL_SCENE.instantiate() as Node3D
	_soldier_root.name = "SoldierModel"
	_soldier_root.position = Vector3(0.0, 0.12, 0.0)
	_soldier_root.scale = Vector3(1.28, 1.28, 1.28)
	_soldier_root.rotation.y = PI + 0.24
	_rise_body.add_child(_soldier_root)

	_setup_rig()
	_apply_military_gear()

	# Floating officer callsign badge above helmet
	_name_label_3d = Label3D.new()
	_name_label_3d.name = "SoldierLabel3D"
	_name_label_3d.text = "SGT. VANCE"
	_name_label_3d.position = Vector3(0.0, 2.28, 0.0)
	_name_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label_3d.no_depth_test = true
	_name_label_3d.render_priority = 11
	_name_label_3d.pixel_size = 0.0044
	_name_label_3d.font_size = 28
	_name_label_3d.outline_size = 8
	_name_label_3d.outline_modulate = Color(0.04, 0.05, 0.04, 0.96)
	_name_label_3d.modulate = Color(0.62, 0.96, 0.56)
	_rise_body.add_child(_name_label_3d)

	# Clickable collider so player can also click Sgt. Vance for a motivational shout
	var area := Area3D.new()
	area.collision_layer = 1 << 5 # Layer 6 (matches Shop3D SHOP_COLLISION_MASK)
	area.collision_mask = 0
	area.input_ray_pickable = true
	area.set_meta("shop_item_id", "__soldier__")
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.52
	cyl.height = 2.15
	col.shape = cyl
	col.position = Vector3(0.0, 1.10, 0.0)
	area.add_child(col)
	_rise_body.add_child(area)


func _setup_rig() -> void:
	if not is_instance_valid(_soldier_root):
		return
	_skel_rig = RigHelper.setup_skeletal_mesh(_soldier_root, 1.76)
	if bool(_skel_rig.get("is_skeletal", false)):
		RigHelper.play_skeletal_anim(_skel_rig, "idle", 0.0, 1.0)
	var xf := RigHelper.snapshot_transforms(_soldier_root)
	_hip_l = RigHelper.create_pivot(_soldier_root, _soldier_root, "HipL", Vector3(-0.15, 0.76, 0.0), ["LegL", "BootL", "KneePadL"], xf)
	_hip_r = RigHelper.create_pivot(_soldier_root, _soldier_root, "HipR", Vector3(0.15, 0.76, 0.0), ["LegR", "BootR", "KneePadR"], xf)
	_torso_pivot = RigHelper.create_pivot(
		_soldier_root,
		_soldier_root,
		"TorsoPivot",
		Vector3(0.0, 0.78, 0.0),
		["Torso", "JacketHem", "Belt", "PouchL", "PouchR", "Backpack", "Bedroll", "Canister", "Radio", "Antenna"],
		xf
	)
	_torso_base_pos = _torso_pivot.position
	var torso_xf := _torso_pivot.transform
	_head_pivot = RigHelper.create_pivot(
		_soldier_root,
		_torso_pivot,
		"HeadPivot",
		Vector3(0.0, 1.36, 0.0),
		["Head", "Helmet", "Goggles", "Hair"],
		xf,
		torso_xf
	)
	_arm_l_pivot = RigHelper.create_pivot(
		_soldier_root,
		_torso_pivot,
		"ArmLPivot",
		Vector3(-0.24, 1.20, -0.04),
		["ArmL"],
		xf,
		torso_xf
	)
	_arm_r_pivot = RigHelper.create_pivot(
		_soldier_root,
		_torso_pivot,
		"ArmRPivot",
		Vector3(0.24, 1.22, 0.0),
		["ArmR"],
		xf,
		torso_xf
	)
	_weapon_pivot = RigHelper.create_pivot(
		_soldier_root,
		_torso_pivot,
		"WeaponPivot",
		Vector3(0.04, 1.12, -0.22),
		["RifleReceiver", "RifleBarrel", "RifleSight"],
		xf,
		torso_xf
	)
	for old_name in ["RifleReceiver", "RifleBarrel", "RifleSight"]:
		var old_part := _weapon_pivot.find_child(old_name, true, false) as Node3D
		if old_part:
			old_part.visible = false

	_meshes = RigHelper.collect_meshes(_soldier_root)


func _apply_military_gear() -> void:
	# Distinct woodland/olive military uniform + coyote ballistic carrier + gold officer insignia
	var m_bdu := _make_mat(Color(0.22, 0.28, 0.16), 0.0, 0.84)
	var m_pants := _make_mat(Color(0.18, 0.22, 0.14), 0.0, 0.86)
	var m_vest := _make_mat(Color(0.32, 0.28, 0.19), 0.08, 0.76)
	var m_plate := _make_mat(Color(0.16, 0.18, 0.15), 0.45, 0.52)
	var m_boots := _make_mat(Color(0.09, 0.08, 0.07), 0.05, 0.78)
	var m_helmet := _make_mat(Color(0.19, 0.23, 0.16), 0.22, 0.62)
	var m_visor := _make_mat(Color(0.92, 0.66, 0.20), 0.42, 0.20, Color(0.95, 0.66, 0.18), 0.45)
	var m_skin := _make_mat(Color(0.56, 0.43, 0.35), 0.0, 0.74)
	var m_hair := _make_mat(Color(0.14, 0.11, 0.09), 0.0, 0.70)
	var m_radio := _make_mat(Color(0.12, 0.13, 0.14), 0.75, 0.42)
	var m_gold := _make_mat(Color(0.94, 0.74, 0.24), 0.78, 0.30, Color(0.94, 0.72, 0.20), 0.25)

	for mesh_node in _meshes:
		if not is_instance_valid(mesh_node):
			continue
		match mesh_node.name:
			"Torso", "JacketHem":
				mesh_node.material_override = m_vest
			"ArmL", "ArmR":
				mesh_node.material_override = m_bdu
			"LegL", "LegR":
				mesh_node.material_override = m_pants
			"BootL", "BootR", "Belt", "KneePadL", "KneePadR":
				mesh_node.material_override = m_boots
			"PouchL", "PouchR", "Backpack", "Bedroll", "Canister":
				mesh_node.material_override = m_vest
			"Helmet":
				mesh_node.material_override = m_helmet
			"Goggles":
				mesh_node.material_override = m_visor
			"Head":
				mesh_node.material_override = m_skin
			"Hair":
				mesh_node.material_override = m_hair
			"Radio", "Antenna":
				mesh_node.material_override = m_radio

	# Add custom military plate carrier, mag pouches, shoulder rank chevrons & antenna comms beacon
	if is_instance_valid(_torso_pivot):
		# Front & back ballistic plates (torso center is ~y=0.25 above TorsoPivot)
		_add_box(_torso_pivot, Vector3(0.32, 0.28, 0.06), Vector3(0.0, 0.27, -0.155), m_plate)
		_add_box(_torso_pivot, Vector3(0.30, 0.26, 0.05), Vector3(0.0, 0.27, 0.155), m_plate)
		# Chest mag pouches
		for px in [-0.085, 0.0, 0.085]:
			_add_box(_torso_pivot, Vector3(0.065, 0.10, 0.045), Vector3(px, 0.16, -0.185), m_bdu)
		# Shoulder tactical pads + Sergeant gold chevrons
		for sx in [-0.23, 0.23]:
			var s_sign := -1.0 if sx < 0.0 else 1.0
			_add_box(_torso_pivot, Vector3(0.09, 0.13, 0.15), Vector3(sx, 0.39, 0.0), m_helmet, Vector3(0.0, 0.0, -s_sign * 10.0))
			for ci in range(3):
				_add_box(
					_torso_pivot,
					Vector3(0.018, 0.014, 0.075),
					Vector3(sx + s_sign * 0.048, 0.36 + float(ci) * 0.026, 0.0),
					m_gold
				)
		# Glowing comms beacon LED atop backpack radio antenna
		_comms_led_mat = _make_mat(Color(0.32, 0.96, 0.48), 0.0, 0.25, Color(0.32, 0.96, 0.48), 1.35)
		var led := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.036
		sm.height = 0.072
		sm.material = _comms_led_mat
		led.mesh = sm
		led.position = Vector3(-0.14, 0.84, 0.22)
		led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torso_pivot.add_child(led)

	# Tactical headset earcup + mic boom on HeadPivot
	if is_instance_valid(_head_pivot):
		_add_box(_head_pivot, Vector3(0.04, 0.08, 0.08), Vector3(-0.145, 0.06, 0.0), m_radio)
		_add_cyl(_head_pivot, 0.010, 0.14, Vector3(-0.12, 0.02, -0.07), m_radio, Vector3(82.0, 26.0, 0.0))

	# Slung MK-16 Carbine held comfortably across chest at low-ready (leaves right arm free to salute & pump)
	if is_instance_valid(_weapon_pivot):
		WeaponVisuals.build_weapon(_weapon_pivot, "ar", 2, Color(0.14, 0.16, 0.15), Color(0.38, 0.94, 0.54))
		_weapon_pivot.position = Vector3(-0.02, 0.24, -0.22)
		_weapon_pivot.rotation_degrees = Vector3(-16.0, 58.0, -14.0)


func get_rise_body() -> Node3D:
	return _rise_body


func pick_line(category: String) -> Dictionary:
	var pool: Array = LINE_POOLS.get(category, LINE_POOLS["wave_clear"])
	if pool.is_empty():
		return {"tag": "COMMS", "text": "Hold the line and push back the horde, soldier!"}

	var bag: Array = _line_bags.get(category, [])
	if bag.is_empty():
		for i in range(pool.size()):
			bag.append(i)
		# Fisher-Yates shuffle with RNG
		for i in range(bag.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var tmp = bag[i]
			bag[i] = bag[j]
			bag[j] = tmp
		# Prevent back-to-back repeat across reshuffle boundary
		var last_idx := int(_last_lines.get(category, -1))
		if bag.size() > 1 and int(bag[0]) == last_idx:
			var swap_idx := _rng.randi_range(1, bag.size() - 1)
			var tmp2 = bag[0]
			bag[0] = bag[swap_idx]
			bag[swap_idx] = tmp2

	var picked_idx := int(bag.pop_front())
	_line_bags[category] = bag
	_last_lines[category] = picked_idx
	return pool[picked_idx]


func play_salute() -> void:
	_anim_state = AnimState.SALUTE
	_anim_timer = 0.0
	_anim_duration = 1.35
	_comms_pulse_timer = 1.2


func play_fist_pump() -> void:
	_anim_state = AnimState.FIST_PUMP
	_anim_timer = 0.0
	_anim_duration = 1.05
	_comms_pulse_timer = 1.1


func set_badge_visible(show_badge: bool) -> void:
	if is_instance_valid(_name_label_3d):
		_name_label_3d.visible = show_badge


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta

	if _comms_pulse_timer > 0.0:
		_comms_pulse_timer = maxf(0.0, _comms_pulse_timer - delta)

	if _anim_state != AnimState.IDLE:
		_anim_timer += delta
		if _anim_timer >= _anim_duration:
			_anim_state = AnimState.IDLE
			_anim_timer = 0.0

	var voice_act := AudioManager.get_voice_activity() if AudioManager.is_voice_playing() else 0.0
	var speaking := voice_act > 0.04 or _comms_pulse_timer > 0.0

	var breath := sin(_time * 2.4)
	var torso_y := _torso_base_pos.y + breath * 0.015 + voice_act * 0.018
	var torso_rot := Vector3(-0.02 + breath * 0.015 + voice_act * 0.045, 0.0, 0.0)
	var head_nod := sin(_time * 14.0) * 0.085 * voice_act
	var head_yaw := sin(_time * 0.95) * (0.06 if speaking else 0.14)
	var head_rot := Vector3(0.04 + cos(_time * 1.5) * 0.03 + head_nod, head_yaw, sin(_time * 7.5) * 0.04 * voice_act)
	var arm_l_rot := Vector3(0.42 + breath * 0.03, 0.0, -0.16)
	var arm_r_rot := Vector3(0.24 - breath * 0.03 + voice_act * 0.18, 0.0, 0.08)
	var weap_pos := Vector3(-0.02, 0.24, -0.22)
	var weap_rot := Vector3(deg_to_rad(-16.0), deg_to_rad(58.0), deg_to_rad(-14.0))

	if _anim_state == AnimState.SALUTE:
		var p := clampf(_anim_timer / maxf(0.01, _anim_duration), 0.0, 1.0)
		var w := 0.0
		if p < 0.22:
			w = p / 0.22
		elif p < 0.78:
			w = 1.0
		else:
			w = 1.0 - (p - 0.78) / 0.22
		w = ease(w, -1.6)
		# Right arm snaps forward & up to helmet brow; left arm steadies slung rifle
		arm_r_rot = arm_r_rot.lerp(Vector3(2.05, 0.38, 0.36), w)
		arm_l_rot = arm_l_rot.lerp(Vector3(0.62, 0.0, -0.22), w)
		torso_rot = torso_rot.lerp(Vector3(0.04, 0.0, 0.0), w)
		head_rot = head_rot.lerp(Vector3(0.03 + head_nod * 0.5, -0.04, 0.0), w)
		weap_pos.y -= 0.04 * w

	elif _anim_state == AnimState.FIST_PUMP:
		var p := clampf(_anim_timer / maxf(0.01, _anim_duration), 0.0, 1.0)
		# Double energetic tactical fist pump high into the air + proud chest lift + head nod
		var pump := sin(p * PI * 2.0)
		var env := sin(p * PI)
		var raise := clampf(absf(pump) * 0.55 + env * 0.65, 0.0, 1.0)
		arm_r_rot = arm_r_rot.lerp(Vector3(2.68, 0.12, -0.18), raise)
		arm_l_rot = arm_l_rot.lerp(Vector3(0.68, 0.0, -0.20), env * 0.8)
		torso_y += absf(pump) * 0.032 * env
		torso_rot.x += 0.07 * env
		torso_rot.y += sin(p * PI * 2.0) * 0.09
		head_rot.x -= sin(p * PI * 2.0) * 0.10
		weap_pos.y += absf(pump) * 0.025

	var blend := minf(1.0, delta * 16.0)
	if is_instance_valid(_torso_pivot):
		_torso_pivot.position.y = lerpf(_torso_pivot.position.y, torso_y, blend)
		_torso_pivot.rotation = _torso_pivot.rotation.lerp(torso_rot, blend)
	if is_instance_valid(_head_pivot):
		_head_pivot.rotation = _head_pivot.rotation.lerp(head_rot, blend)
	if is_instance_valid(_arm_l_pivot):
		_arm_l_pivot.rotation = _arm_l_pivot.rotation.lerp(arm_l_rot, blend)
	if is_instance_valid(_arm_r_pivot):
		_arm_r_pivot.rotation = _arm_r_pivot.rotation.lerp(arm_r_rot, blend)
	if is_instance_valid(_weapon_pivot):
		_weapon_pivot.position = _weapon_pivot.position.lerp(weap_pos, blend)
		_weapon_pivot.rotation = _weapon_pivot.rotation.lerp(weap_rot, blend)

	if is_instance_valid(_pad_ring_mat):
		if speaking:
			var emo := AudioManager.get_voice_emotion()
			var hi_col := Color(1.0, 0.34, 0.24) if (emo == "urgent" or emo == "intense") else Color(1.0, 0.84, 0.28)
			var flash := clampf(voice_act * 1.15 + (0.25 if _comms_pulse_timer > 0.0 else 0.0), 0.0, 1.0)
			_pad_ring_mat.albedo_color = Color(0.45, 0.96, 0.52).lerp(hi_col, flash)
		else:
			var glow := 0.80 + 0.20 * sin(_time * 3.2)
			_pad_ring_mat.albedo_color = Color(0.38 * glow, 0.88 * glow, 0.46 * glow)

	if is_instance_valid(_comms_led_mat):
		if speaking:
			_comms_led_mat.emission_energy_multiplier = 1.0 + voice_act * 2.2
		else:
			_comms_led_mat.emission_energy_multiplier = 0.8 + 0.4 * sin(_time * 3.0)
