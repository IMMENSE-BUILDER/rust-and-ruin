extends Node3D

signal hovered_item_changed(item_id: String)
signal selected_item_changed(item_id: String)
signal shop_opened
signal shop_closed
signal item_action_feedback(msg: String, ok: bool)
signal soldier_spoke(tag: String, line: String, accent: Color, emotion: String, duration: float)

const SHOP_COLLISION_MASK := 1 << 5 # Layer 6

const SHOP_SOLDIER_SCRIPT := preload("res://scripts/shop_soldier_3d.gd")
const TURRET_BASE_SCENE := preload("res://assets/models/turret_base.glb")
const SENTRY_HEAD_SCENE := preload("res://assets/models/turret_head.glb")
const GATLING_HEAD_SCENE := preload("res://assets/models/turret_gatling_head.glb")
const ROCKET_HEAD_SCENE := preload("res://assets/models/turret_rocket_head.glb")
const LASER_HEAD_SCENE := preload("res://assets/models/turret_laser_head.glb")
const WIRE_SCENE := preload("res://assets/models/wire_trap.glb")
const MINE_SCENE := preload("res://assets/models/landmine.glb")
const WOOD_BARRICADE_SCENE := preload("res://assets/models/barricade_wood.glb")
const METAL_BARRICADE_SCENE := preload("res://assets/models/barricade_metal.glb")
const GRENADE_SCENE := preload("res://assets/models/frag_grenade.glb")
const SCRAP_CRATE_SCENE := preload("res://assets/models/scrap_crate.glb")

const TEX_RUSTED_METAL := preload("res://assets/textures/rusted_metal.png")
const TEX_CONCRETE := preload("res://assets/textures/concrete_sidewalk.png")
const TEX_CONCRETE_NORMAL := preload("res://assets/textures/concrete_sidewalk_normal.png")
const TEX_CONCRETE_ROUGH := preload("res://assets/textures/concrete_sidewalk_roughness.png")

const DECK_Y := 0.26

const ITEM_LAYOUT := {
	# Back arc — Weapons, Wearables & Frag Grenade (displayed on rear armory counter & racks)
	"pistol": {"pos": Vector3(-4.00, DECK_Y, -1.35), "h": 0.96, "item_y": 1.44, "scale": 1.65, "back": true},
	"smg": {"pos": Vector3(-3.09, DECK_Y, -1.94), "h": 0.96, "item_y": 1.44, "scale": 1.58, "back": true},
	"shotgun": {"pos": Vector3(-2.09, DECK_Y, -2.38), "h": 0.96, "item_y": 1.44, "scale": 1.40, "back": true},
	"ar": {"pos": Vector3(-1.07, DECK_Y, -2.67), "h": 0.96, "item_y": 1.44, "scale": 1.44, "back": true},
	"lmg": {"pos": Vector3(-0.00, DECK_Y, -2.77), "h": 0.96, "item_y": 1.44, "scale": 1.30, "back": true},
	"launcher": {"pos": Vector3(1.08, DECK_Y, -2.66), "h": 0.96, "item_y": 1.44, "scale": 1.34, "back": true},
	"tactical_jacket": {"pos": Vector3(2.11, DECK_Y, -2.36), "h": 0.96, "item_y": 1.08, "scale": 1.08, "back": true},
	"heavy_armor": {"pos": Vector3(3.10, DECK_Y, -1.90), "h": 0.96, "item_y": 1.08, "scale": 1.04, "back": true},
	"grenade": {"pos": Vector3(4.00, DECK_Y, -1.32), "h": 0.96, "item_y": 1.42, "scale": 2.25, "back": true},
	# Front arc — Turrets, Traps & Barricades (displayed on front reinforced equipment pallets)
	"sentry": {"pos": Vector3(-3.90, DECK_Y, 0.78), "h": 0.46, "item_y": 0.56, "scale": 0.65, "back": false},
	"gatling": {"pos": Vector3(-2.86, DECK_Y, 1.50), "h": 0.46, "item_y": 0.56, "scale": 0.63, "back": false},
	"rocket": {"pos": Vector3(-1.74, DECK_Y, 2.02), "h": 0.46, "item_y": 0.56, "scale": 0.62, "back": false},
	"laser": {"pos": Vector3(-0.60, DECK_Y, 2.36), "h": 0.46, "item_y": 0.56, "scale": 0.63, "back": false},
	"wire": {"pos": Vector3(0.60, DECK_Y, 2.36), "h": 0.46, "item_y": 0.60, "scale": 0.54, "back": false},
	"mine": {"pos": Vector3(1.74, DECK_Y, 2.02), "h": 0.46, "item_y": 0.66, "scale": 1.02, "back": false},
	"wood_barricade": {"pos": Vector3(2.86, DECK_Y, 1.50), "h": 0.46, "item_y": 0.60, "scale": 0.44, "back": false},
	"metal_barricade": {"pos": Vector3(3.90, DECK_Y, 0.78), "h": 0.46, "item_y": 0.60, "scale": 0.42, "back": false},
}

var is_open: bool = false
var is_animating: bool = false

var _hovered_id: String = ""
var _selected_id: String = ""
var _time: float = 0.0

# Root visual assemblies
var _dais_root: Node3D
var _booth_root: Node3D
var _ring_outer: MeshInstance3D
var _ring_mid: MeshInstance3D
var _ring_inner: MeshInstance3D
var _magic_particles: CPUParticles3D
var _inspect_label_3d: Label3D
var _soldier: Node3D

# Per-item pedestal data: item_id -> Dictionary
var _pedestals: Dictionary = {}

var _open_tween: Tween = null


func _ready() -> void:
	visible = false
	_build_shop_geometry()
	GameState.shop_item_updated.connect(_on_shop_item_updated)
	GameState.stats_changed.connect(_refresh_all_pedestal_visual_states)


func _make_pbr_mat(color: Color, metallic: float, roughness: float, albedo_tex: Texture2D = null, uv_scale: Vector3 = Vector3.ONE, normal_tex: Texture2D = null, rough_tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if albedo_tex:
		m.albedo_texture = albedo_tex
		m.uv1_scale = uv_scale
	if normal_tex:
		m.normal_enabled = true
		m.normal_texture = normal_tex
		m.normal_scale = 0.7
	if rough_tex:
		m.roughness_texture = rough_tex
	return m


func _add_struct_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shad: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shad else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_struct_cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, segs: int = 12, rot_deg: Vector3 = Vector3.ZERO, cast_shad: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segs
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shad else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_shop_geometry() -> void:
	# Balanced tactical floodlight illumination (gl_compatibility safe, lights interior racks & front bay)
	var key_light := OmniLight3D.new()
	key_light.position = Vector3(0.0, 4.3, 2.4)
	key_light.light_color = Color(1.0, 0.94, 0.82)
	key_light.light_energy = 1.05
	key_light.omni_range = 14.5
	add_child(key_light)

	var left_flood := OmniLight3D.new()
	left_flood.position = Vector3(-2.7, DECK_Y + 3.05, -1.35)
	left_flood.light_color = Color(1.0, 0.93, 0.80)
	left_flood.light_energy = 1.05
	left_flood.omni_range = 7.8
	add_child(left_flood)

	var right_flood := OmniLight3D.new()
	right_flood.position = Vector3(2.7, DECK_Y + 3.05, -1.35)
	right_flood.light_color = Color(1.0, 0.93, 0.80)
	right_flood.light_energy = 1.05
	right_flood.omni_range = 7.8
	add_child(right_flood)

	# Shared gritty industrial PBR materials (tuned for gl_compatibility without black metallic crush)
	var deck_mat := _make_pbr_mat(Color(0.46, 0.48, 0.50), 0.12, 0.82, TEX_CONCRETE, Vector3(3.5, 2.5, 1.0), TEX_CONCRETE_NORMAL, TEX_CONCRETE_ROUGH)
	var armor_dark_mat := _make_pbr_mat(Color(0.42, 0.44, 0.43), 0.28, 0.62, TEX_RUSTED_METAL, Vector3(2.2, 1.4, 1.0))
	var steel_frame_mat := _make_pbr_mat(Color(0.36, 0.39, 0.42), 0.36, 0.52, TEX_RUSTED_METAL, Vector3(1.5, 2.5, 1.0))
	var olive_panel_mat := _make_pbr_mat(Color(0.46, 0.52, 0.40), 0.16, 0.72, TEX_RUSTED_METAL, Vector3(2.0, 1.5, 1.0))
	var canopy_mat := _make_pbr_mat(Color(0.38, 0.40, 0.37), 0.26, 0.65, TEX_RUSTED_METAL, Vector3(4.0, 2.2, 1.0))
	var counter_top_mat := _make_pbr_mat(Color(0.50, 0.52, 0.54), 0.32, 0.48, TEX_RUSTED_METAL, Vector3(3.0, 1.0, 1.0))
	var rack_back_mat := _make_pbr_mat(Color(0.28, 0.31, 0.34), 0.25, 0.62)
	var hazard_yellow_mat := _make_pbr_mat(Color(0.92, 0.68, 0.18), 0.15, 0.55)
	var hazard_black_mat := _make_pbr_mat(Color(0.14, 0.15, 0.17), 0.20, 0.65)
	var piston_chrome_mat := _make_pbr_mat(Color(0.72, 0.76, 0.79), 0.65, 0.30)

	var flood_lens_mat := StandardMaterial3D.new()
	flood_lens_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flood_lens_mat.albedo_color = Color(1.0, 0.95, 0.80)

	var amber_strip_mat := StandardMaterial3D.new()
	amber_strip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber_strip_mat.albedo_color = Color(0.96, 0.68, 0.22)

	var cyan_strip_mat := StandardMaterial3D.new()
	cyan_strip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cyan_strip_mat.albedo_color = Color(0.34, 0.88, 0.98)

	var screen_green_mat := StandardMaterial3D.new()
	screen_green_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_green_mat.albedo_color = Color(0.32, 0.92, 0.50)

	# 1. Raised Reinforced Hydraulic Platform (_dais_root)
	_dais_root = Node3D.new()
	_dais_root.name = "DaisRoot"
	add_child(_dais_root)

	# Main armored concrete & steel deck (10.4m wide x 7.1m deep, top at y = DECK_Y)
	_add_struct_box(_dais_root, Vector3(10.2, DECK_Y, 7.0), Vector3(0.0, DECK_Y * 0.5, -0.15), deck_mat)
	# Heavy beveled perimeter steel apron
	_add_struct_box(_dais_root, Vector3(10.56, 0.20, 0.26), Vector3(0.0, 0.10, 3.42), armor_dark_mat)
	_add_struct_box(_dais_root, Vector3(10.56, 0.20, 0.26), Vector3(0.0, 0.10, -3.72), armor_dark_mat)
	_add_struct_box(_dais_root, Vector3(0.26, 0.20, 7.20), Vector3(-5.18, 0.10, -0.15), armor_dark_mat)
	_add_struct_box(_dais_root, Vector3(0.26, 0.20, 7.20), Vector3(5.18, 0.10, -0.15), armor_dark_mat)

	# Yellow/black tactical hazard stripe segments along the front lip
	for hi in range(-7, 8):
		var hmat := hazard_yellow_mat if (absi(hi) % 2 == 0) else hazard_black_mat
		_add_struct_box(_dais_root, Vector3(0.62, 0.08, 0.08), Vector3(float(hi) * 0.64, 0.21, 3.53), hmat, Vector3.ZERO, false)

	# Front reinforced steel access ramp (+Z entrance)
	_add_struct_box(_dais_root, Vector3(3.10, 0.14, 1.05), Vector3(0.0, 0.09, 3.92), steel_frame_mat, Vector3(13.0, 0.0, 0.0))
	_add_struct_box(_dais_root, Vector3(0.14, 0.18, 1.05), Vector3(-1.58, 0.12, 3.92), hazard_yellow_mat, Vector3(13.0, 0.0, 0.0))
	_add_struct_box(_dais_root, Vector3(0.14, 0.18, 1.05), Vector3(1.58, 0.12, 3.92), hazard_yellow_mat, Vector3(13.0, 0.0, 0.0))

	# Corner hydraulic lift pistons anchored under the platform
	for cx in [-4.95, 4.95]:
		for cz in [-3.45, 3.15]:
			_add_struct_cyl(_dais_root, 0.22, 0.26, 0.34, Vector3(cx, 0.17, cz), steel_frame_mat, 8)
			_add_struct_cyl(_dais_root, 0.12, 0.12, 0.14, Vector3(cx, 0.36, cz), piston_chrome_mat, 8)

	# Subtle recessed floor guide strips around central supply terminal
	_ring_inner = MeshInstance3D.new()
	var ri_mesh := TorusMesh.new()
	ri_mesh.inner_radius = 0.88
	ri_mesh.outer_radius = 0.94
	ri_mesh.rings = 24
	ri_mesh.ring_segments = 6
	ri_mesh.material = cyan_strip_mat
	_ring_inner.mesh = ri_mesh
	_ring_inner.position = Vector3(0.0, DECK_Y + 0.015, 0.15)
	_ring_inner.scale = Vector3(1.0, 0.22, 1.0)
	_ring_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dais_root.add_child(_ring_inner)

	# Subtle rising warm dust/spark motes during deployment
	_magic_particles = CPUParticles3D.new()
	_magic_particles.amount = 22
	_magic_particles.lifetime = 1.6
	_magic_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_magic_particles.emission_box_extents = Vector3(4.5, 0.1, 2.8)
	_magic_particles.direction = Vector3.UP
	_magic_particles.spread = 14.0
	_magic_particles.gravity = Vector3(0.0, 0.12, 0.0)
	_magic_particles.initial_velocity_min = 0.25
	_magic_particles.initial_velocity_max = 0.65
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.045, 0.045, 0.045)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.98, 0.82, 0.45, 0.75)
	pmesh.material = pmat
	_magic_particles.mesh = pmesh
	_magic_particles.position = Vector3(0.0, DECK_Y + 0.15, -0.3)
	_magic_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_magic_particles.emitting = false
	_dais_root.add_child(_magic_particles)

	# 2. Physical Tactical Field Armory Booth Structure (_booth_root)
	_booth_root = Node3D.new()
	_booth_root.name = "ArmoryBoothRoot"
	add_child(_booth_root)

	# Rear armored wall (z = -3.48) with vertical H-beam ribs and olive armor plating
	_add_struct_box(_booth_root, Vector3(9.80, 3.38, 0.22), Vector3(0.0, DECK_Y + 1.69, -3.48), olive_panel_mat, Vector3.ZERO, false)
	# Upper dark steel armored header frieze on rear wall
	_add_struct_box(_booth_root, Vector3(9.92, 0.46, 0.30), Vector3(0.0, DECK_Y + 3.18, -3.44), steel_frame_mat, Vector3.ZERO, false)
	# Lower armored kickplate along rear wall
	_add_struct_box(_booth_root, Vector3(9.92, 0.42, 0.30), Vector3(0.0, DECK_Y + 0.21, -3.44), armor_dark_mat, Vector3.ZERO, false)
	# Vertical H-beam structural columns along rear wall
	for bx in [-4.85, -2.42, 0.0, 2.42, 4.85]:
		_add_struct_box(_booth_root, Vector3(0.24, 3.50, 0.36), Vector3(bx, DECK_Y + 1.75, -3.42), steel_frame_mat, Vector3.ZERO, false)
	# Horizontal tactical amber accent stripe across rear wall
	_add_struct_box(_booth_root, Vector3(9.60, 0.06, 0.04), Vector3(0.0, DECK_Y + 2.74, -3.35), amber_strip_mat, Vector3.ZERO, false)

	# Angled reinforced side wing walls (enclosing rear half of booth cleanly)
	for side_sign in [-1.0, 1.0]:
		var sx: float = side_sign * 4.88
		# Rear side armor wall panel
		_add_struct_box(_booth_root, Vector3(0.22, 3.40, 3.15), Vector3(sx, DECK_Y + 1.70, -1.88), olive_panel_mat, Vector3.ZERO, false)
		_add_struct_box(_booth_root, Vector3(0.30, 0.38, 3.22), Vector3(sx, DECK_Y + 0.19, -1.88), armor_dark_mat, Vector3.ZERO, false)
		# Mid side structural pillar
		_add_struct_box(_booth_root, Vector3(0.28, 3.60, 0.28), Vector3(sx, DECK_Y + 1.80, -0.32), steel_frame_mat, Vector3.ZERO, false)
		# Front gantry support pillar (keeps front open while supporting the overhead canopy)
		_add_struct_box(_booth_root, Vector3(0.24, 3.82, 0.24), Vector3(sx, DECK_Y + 1.91, 0.48), steel_frame_mat, Vector3.ZERO, false)
		# Diagonal side truss brace
		_add_struct_box(_booth_root, Vector3(0.14, 0.14, 1.15), Vector3(sx, DECK_Y + 3.45, 0.08), steel_frame_mat, Vector3(22.0, 0.0, 0.0), false)
		# Low side protective half-wall next to front displays
		_add_struct_box(_booth_root, Vector3(0.20, 0.62, 1.55), Vector3(sx, DECK_Y + 0.31, 0.42), armor_dark_mat, Vector3.ZERO, false)

	# Overhead Tactical Canopy Roof (sloped upward toward front; cast_shadow=false so interior stays brightly lit)
	_add_struct_box(_booth_root, Vector3(10.35, 0.16, 4.30), Vector3(0.0, DECK_Y + 3.74, -1.52), canopy_mat, Vector3(-7.0, 0.0, 0.0), false)
	# Corrugated roof ribs
	for rx in [-4.2, -2.8, -1.4, 0.0, 1.4, 2.8, 4.2]:
		_add_struct_box(_booth_root, Vector3(0.14, 0.12, 4.34), Vector3(rx, DECK_Y + 3.84, -1.52), steel_frame_mat, Vector3(-7.0, 0.0, 0.0), false)

	# Front Overhead Steel Cross-Truss Beam (z = 0.50, y = DECK_Y + 3.88 = 4.14)
	_add_struct_box(_booth_root, Vector3(10.20, 0.24, 0.26), Vector3(0.0, DECK_Y + 3.88, 0.50), steel_frame_mat, Vector3.ZERO, false)
	# Overhead Tactical Signboard mounted on front fascia
	_add_struct_box(_booth_root, Vector3(5.30, 0.56, 0.18), Vector3(0.0, DECK_Y + 3.92, 0.64), armor_dark_mat, Vector3.ZERO, false)
	_add_struct_box(_booth_root, Vector3(5.36, 0.05, 0.20), Vector3(0.0, DECK_Y + 4.20, 0.64), amber_strip_mat, Vector3.ZERO, false)
	_add_struct_box(_booth_root, Vector3(5.36, 0.05, 0.20), Vector3(0.0, DECK_Y + 3.64, 0.64), amber_strip_mat, Vector3.ZERO, false)
	# Hazard end-caps on signboard
	for ex in [-2.74, 2.74]:
		_add_struct_box(_booth_root, Vector3(0.16, 0.56, 0.20), Vector3(ex, DECK_Y + 3.92, 0.64), hazard_yellow_mat, Vector3.ZERO, false)

	var sign_label := Label3D.new()
	sign_label.name = "ArmorySignLabel"
	sign_label.text = "FIELD ARMORY  //  SECTOR SUPPLY"
	sign_label.position = Vector3(0.0, DECK_Y + 3.92, 0.75)
	sign_label.pixel_size = 0.0056
	sign_label.font_size = 42
	sign_label.outline_size = 8
	sign_label.outline_modulate = Color(0.03, 0.04, 0.04, 0.98)
	sign_label.modulate = Color(0.98, 0.80, 0.34)
	_booth_root.add_child(sign_label)

	# 3 Overhead Tactical Floodlight Rigs mounted under the front truss beam
	for fx in [-3.45, 0.0, 3.45]:
		var f_pos := Vector3(fx, DECK_Y + 3.68, 0.36)
		_add_struct_box(_booth_root, Vector3(0.56, 0.22, 0.26), f_pos, steel_frame_mat, Vector3(28.0, 0.0, 0.0), false)
		_add_struct_box(_booth_root, Vector3(0.46, 0.14, 0.04), f_pos + Vector3(0.0, -0.05, -0.12), flood_lens_mat, Vector3(28.0, 0.0, 0.0), false)

	# Continuous Rear Weapon & Gear Display Counter + Pegboard Racks behind back-arc items
	var back_ids := ["pistol", "smg", "shotgun", "ar", "lmg", "launcher", "tactical_jacket", "heavy_armor", "grenade"]
	for i in range(back_ids.size()):
		var b_pos: Vector3 = ITEM_LAYOUT[back_ids[i]]["pos"]
		var next_pos: Vector3 = ITEM_LAYOUT[back_ids[mini(i + 1, back_ids.size() - 1)]]["pos"]
		var prev_pos: Vector3 = ITEM_LAYOUT[back_ids[maxi(i - 1, 0)]]["pos"]
		var tangent := (next_pos - prev_pos)
		tangent.y = 0.0
		var yaw_deg := rad_to_deg(atan2(-tangent.z, tangent.x))
		# Counter cabinet body under each back display station
		_add_struct_box(_booth_root, Vector3(1.22, 0.86, 0.92), Vector3(b_pos.x, DECK_Y + 0.43, b_pos.z - 0.06), armor_dark_mat, Vector3(0.0, yaw_deg, 0.0), false)
		# Steel workbench counter top
		_add_struct_box(_booth_root, Vector3(1.28, 0.08, 1.02), Vector3(b_pos.x, DECK_Y + 0.90, b_pos.z - 0.04), counter_top_mat, Vector3(0.0, yaw_deg, 0.0), false)
		# Slotted weapon-rack backing frame directly behind each back item
		var back_dir := Vector3(sin(deg_to_rad(yaw_deg)), 0.0, -cos(deg_to_rad(yaw_deg))).normalized()
		var rack_center := Vector3(b_pos.x, DECK_Y + 1.62, b_pos.z) + back_dir * 0.46
		_add_struct_box(_booth_root, Vector3(1.06, 1.38, 0.08), rack_center, rack_back_mat, Vector3(0.0, yaw_deg, 0.0), false)
		_add_struct_box(_booth_root, Vector3(1.08, 0.05, 0.14), rack_center + Vector3(0.0, 0.68, 0.0), steel_frame_mat, Vector3(0.0, yaw_deg, 0.0), false)
		_add_struct_box(_booth_root, Vector3(0.92, 0.03, 0.04), rack_center + Vector3(0.0, 0.62, 0.06), amber_strip_mat, Vector3(0.0, yaw_deg, 0.0), false)

	# Continuous Low Front Equipment Display Bench/Curb connecting front-arc defense pallets
	var front_ids := ["sentry", "gatling", "rocket", "laser", "wire", "mine", "wood_barricade", "metal_barricade"]
	for i in range(front_ids.size() - 1):
		var a_pos: Vector3 = ITEM_LAYOUT[front_ids[i]]["pos"]
		var b_pos: Vector3 = ITEM_LAYOUT[front_ids[i + 1]]["pos"]
		var mid := (a_pos + b_pos) * 0.5
		var seg := b_pos - a_pos
		seg.y = 0.0
		var seg_len := seg.length()
		var seg_yaw := rad_to_deg(atan2(-seg.z, seg.x))
		_add_struct_box(_booth_root, Vector3(seg_len, 0.14, 0.48), Vector3(mid.x, DECK_Y + 0.07, mid.z), steel_frame_mat, Vector3(0.0, seg_yaw, 0.0), false)

	# Sgt. Vance's Armored Tactical Quartermaster Counter (positioned right in front of Vance)
	var vance_counter := Node3D.new()
	vance_counter.name = "VanceCounter"
	vance_counter.position = Vector3(-1.72, DECK_Y, -0.30)
	vance_counter.rotation_degrees = Vector3(0.0, 14.0, 0.0)
	_booth_root.add_child(vance_counter)
	# Counter base cabinet
	_add_struct_box(vance_counter, Vector3(1.48, 0.88, 0.56), Vector3(0.0, 0.44, 0.0), olive_panel_mat, Vector3.ZERO, false)
	# Front armor plate + stencil stripe
	_add_struct_box(vance_counter, Vector3(1.36, 0.68, 0.06), Vector3(0.0, 0.44, 0.29), armor_dark_mat, Vector3.ZERO, false)
	_add_struct_box(vance_counter, Vector3(1.28, 0.05, 0.04), Vector3(0.0, 0.74, 0.31), amber_strip_mat, Vector3.ZERO, false)
	# Heavy steel countertop
	_add_struct_box(vance_counter, Vector3(1.58, 0.08, 0.68), Vector3(0.0, 0.92, 0.0), counter_top_mat, Vector3.ZERO, false)
	# Rugged field comms laptop / terminal on Vance's counter
	_add_struct_box(vance_counter, Vector3(0.38, 0.04, 0.28), Vector3(-0.46, 0.98, 0.02), steel_frame_mat, Vector3(0.0, 18.0, 0.0), false)
	_add_struct_box(vance_counter, Vector3(0.36, 0.26, 0.03), Vector3(-0.50, 1.11, -0.10), steel_frame_mat, Vector3(-16.0, 18.0, 0.0), false)
	_add_struct_box(vance_counter, Vector3(0.30, 0.20, 0.02), Vector3(-0.495, 1.11, -0.085), screen_green_mat, Vector3(-16.0, 18.0, 0.0), false)
	# Green military ammo box on opposite end of counter
	_add_struct_box(vance_counter, Vector3(0.34, 0.20, 0.20), Vector3(0.48, 1.06, 0.02), olive_panel_mat, Vector3(0.0, -12.0, 0.0), false)
	_add_struct_box(vance_counter, Vector3(0.36, 0.04, 0.22), Vector3(0.48, 1.17, 0.02), steel_frame_mat, Vector3(0.0, -12.0, 0.0), false)

	# Low tactical supply crates on opposite flank (+X) keeping rear armor displays 100% unobstructed
	for c_cfg in [
		{"pos": Vector3(2.05, DECK_Y, -0.58), "rot": -18.0, "s": 0.74},
		{"pos": Vector3(2.58, DECK_Y, -0.32), "rot": 24.0, "s": 0.58},
	]:
		var crate := SCRAP_CRATE_SCENE.instantiate() as Node3D
		crate.position = c_cfg["pos"]
		crate.rotation_degrees = Vector3(0.0, float(c_cfg["rot"]), 0.0)
		crate.scale = Vector3.ONE * float(c_cfg["s"])
		_booth_root.add_child(crate)

	# Field Commander NPC (Sgt. Vance stationed behind the tactical quartermaster counter)
	_soldier = Node3D.new()
	_soldier.name = "ShopSoldier3D"
	_soldier.set_script(SHOP_SOLDIER_SCRIPT)
	_soldier.position = Vector3(-1.82, DECK_Y, -0.92)
	add_child(_soldier)

	# 16 Live 3D Item Display Pedestals (mounted on the armory counters & front equipment pallets)
	for item_id in GameState.SHOP_ITEMS_ORDER:
		_build_pedestal(item_id)

	# Floating 3D inspection tag above hovered/selected pedestal
	_inspect_label_3d = Label3D.new()
	_inspect_label_3d.name = "InspectLabel3D"
	_inspect_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_inspect_label_3d.no_depth_test = true
	_inspect_label_3d.render_priority = 12
	_inspect_label_3d.pixel_size = 0.0052
	_inspect_label_3d.font_size = 34
	_inspect_label_3d.outline_size = 9
	_inspect_label_3d.outline_modulate = Color(0.04, 0.05, 0.07, 0.96)
	_inspect_label_3d.modulate = Color(0.98, 0.94, 0.84)
	_inspect_label_3d.visible = false
	add_child(_inspect_label_3d)


func _build_pedestal(item_id: String) -> void:
	var cfg: Dictionary = ITEM_LAYOUT[item_id]
	var pos: Vector3 = cfg["pos"]
	var h: float = float(cfg["h"])
	var item_y: float = float(cfg["item_y"])
	var item_scale: float = float(cfg["scale"])

	var root := Node3D.new()
	root.name = "Pedestal_" + item_id
	root.position = pos
	add_child(root)

	var body := Node3D.new()
	body.name = "RiseBody"
	root.add_child(body)

	var stand_mat := StandardMaterial3D.new()
	stand_mat.albedo_color = Color(0.13, 0.15, 0.18)
	stand_mat.metallic = 0.78
	stand_mat.roughness = 0.36

	var stand := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.36
	sm.bottom_radius = 0.44
	sm.height = h
	sm.radial_segments = 8
	sm.material = stand_mat
	stand.mesh = sm
	stand.position = Vector3(0.0, h * 0.5, 0.0)
	body.add_child(stand)

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.20, 0.23, 0.28)
	cap_mat.metallic = 0.85
	cap_mat.roughness = 0.28

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.40
	cm.bottom_radius = 0.38
	cm.height = 0.06
	cm.radial_segments = 8
	cm.material = cap_mat
	cap.mesh = cm
	cap.position = Vector3(0.0, h + 0.02, 0.0)
	body.add_child(cap)

	var status_ring_mat := StandardMaterial3D.new()
	status_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	status_ring_mat.albedo_color = Color(0.36, 0.86, 0.98)

	var status_ring := MeshInstance3D.new()
	var trm := TorusMesh.new()
	trm.inner_radius = 0.37
	trm.outer_radius = 0.43
	trm.rings = 20
	trm.ring_segments = 6
	trm.material = status_ring_mat
	status_ring.mesh = trm
	status_ring.position = Vector3(0.0, h + 0.055, 0.0)
	status_ring.scale = Vector3(1.0, 0.35, 1.0)
	status_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(status_ring)

	var hover_ring_mat := StandardMaterial3D.new()
	hover_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hover_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hover_ring_mat.albedo_color = Color(1.0, 0.88, 0.32, 0.92)

	var hover_ring := MeshInstance3D.new()
	var hrm := TorusMesh.new()
	hrm.inner_radius = 0.45
	hrm.outer_radius = 0.53
	hrm.rings = 24
	hrm.ring_segments = 6
	hrm.material = hover_ring_mat
	hover_ring.mesh = hrm
	hover_ring.position = Vector3(0.0, h + 0.06, 0.0)
	hover_ring.scale = Vector3(1.0, 0.30, 1.0)
	hover_ring.visible = false
	hover_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(hover_ring)

	var pip_meshes: Array[MeshInstance3D] = []

	# Rotating floating 3D asset showcase pivot
	var display_pivot := Node3D.new()
	display_pivot.name = "DisplayPivot"
	display_pivot.position = Vector3(0.0, item_y, 0.0)
	display_pivot.scale = Vector3.ONE * item_scale
	body.add_child(display_pivot)

	# Click/Hover Area3D
	var area := Area3D.new()
	area.collision_layer = SHOP_COLLISION_MASK
	area.collision_mask = 0
	area.input_ray_pickable = true
	area.set_meta("shop_item_id", item_id)
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = h + 1.15
	col.shape = cyl
	col.position = Vector3(0.0, (h + 1.15) * 0.5, 0.0)
	area.add_child(col)
	body.add_child(area)

	_pedestals[item_id] = {
		"root": root,
		"body": body,
		"display_pivot": display_pivot,
		"status_ring": status_ring,
		"status_ring_mat": status_ring_mat,
		"hover_ring": hover_ring,
		"hover_ring_mat": hover_ring_mat,
		"pip_meshes": pip_meshes,
		"base_y": item_y,
		"base_scale": item_scale,
		"phase": float(GameState.SHOP_ITEMS_ORDER.find(item_id)) * 0.55,
		"turret_head": null,
	}

	_rebuild_pedestal_model(item_id)


func _rebuild_pedestal_model(item_id: String) -> void:
	if not _pedestals.has(item_id):
		return
	var p: Dictionary = _pedestals[item_id]
	var pivot: Node3D = p["display_pivot"]
	for child in pivot.get_children():
		pivot.remove_child(child)
		child.queue_free()
	p["turret_head"] = null

	if GameState.WEAPON_CATALOG.has(item_id):
		var lv := GameState.get_weapon_level(item_id)
		var sk := GameState.get_selected_skin_info()
		var gun_col: Color = sk.get("gun", Color(0.16, 0.18, 0.20))
		var sight_col: Color = sk.get("sight", Color(0.96, 0.62, 0.18))
		var holder := Node3D.new()
		# Center weapon horizontally around origin
		var z_off := 0.26 if item_id == "lmg" else (0.22 if item_id == "launcher" else (0.20 if (item_id == "ar" or item_id == "shotgun") else 0.12))
		holder.position = Vector3(0.0, 0.02, z_off)
		holder.rotation_degrees = Vector3(12.0, -35.0, 0.0)
		pivot.add_child(holder)
		WeaponVisuals.build_weapon(holder, item_id, lv, gun_col.lightened(0.14), sight_col)

	elif GameState.ARMOR_CATALOG.has(item_id):
		var lv := GameState.get_armor_level(item_id)
		ArmorVisuals.build_armor(pivot, item_id, lv, true)

	elif item_id == "grenade":
		var g := GRENADE_SCENE.instantiate() as Node3D
		pivot.add_child(g)

	elif item_id == "sentry" or item_id == "gatling" or item_id == "rocket" or item_id == "laser":
		var tbase := TURRET_BASE_SCENE.instantiate() as Node3D
		pivot.add_child(tbase)
		var head_scene := SENTRY_HEAD_SCENE
		if item_id == "gatling":
			head_scene = GATLING_HEAD_SCENE
		elif item_id == "rocket":
			head_scene = ROCKET_HEAD_SCENE
		elif item_id == "laser":
			head_scene = LASER_HEAD_SCENE
		var thead := head_scene.instantiate() as Node3D
		thead.position = Vector3(0.0, 0.72, 0.0)
		pivot.add_child(thead)
		p["turret_head"] = thead

	elif item_id == "wire":
		var w := WIRE_SCENE.instantiate() as Node3D
		pivot.add_child(w)
		# Add glowing cyan coils so Electric Wire silhouette pops in shop
		var coil_mat := StandardMaterial3D.new()
		coil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		coil_mat.albedo_color = Color(0.32, 0.94, 1.0)
		var rail := MeshInstance3D.new()
		var rbm := BoxMesh.new()
		rbm.size = Vector3(1.65, 0.06, 0.06)
		rbm.material = coil_mat
		rail.mesh = rbm
		rail.position = Vector3(0.0, 0.30, 0.0)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(rail)

	elif item_id == "mine":
		var m := MINE_SCENE.instantiate() as Node3D
		pivot.add_child(m)
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.42
		rm.outer_radius = 0.48
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.albedo_color = Color(0.98, 0.26, 0.18)
		rm.material = rmat
		ring.mesh = rm
		ring.position = Vector3(0.0, 0.04, 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(ring)

	elif item_id == "wood_barricade":
		var wb := WOOD_BARRICADE_SCENE.instantiate() as Node3D
		pivot.add_child(wb)

	elif item_id == "metal_barricade":
		var mb := METAL_BARRICADE_SCENE.instantiate() as Node3D
		pivot.add_child(mb)

	_refresh_pedestal_visual_state(item_id)


func _on_shop_item_updated(item_id: String) -> void:
	if _pedestals.has(item_id):
		_rebuild_pedestal_model(item_id)


func _refresh_all_pedestal_visual_states() -> void:
	for item_id in _pedestals.keys():
		_refresh_pedestal_visual_state(String(item_id))


func _refresh_pedestal_visual_state(item_id: String) -> void:
	if not _pedestals.has(item_id):
		return
	var info := GameState.get_shop_item_info(item_id)
	if info.is_empty():
		return
	var p: Dictionary = _pedestals[item_id]
	var status_mat: StandardMaterial3D = p["status_ring_mat"]
	status_mat.albedo_color = info.get("accent_color", Color(0.36, 0.86, 0.98))


func hide_soldier_immediate() -> void:
	if is_instance_valid(_soldier):
		_soldier.visible = false
		if _soldier.has_method("set_badge_visible"):
			_soldier.set_badge_visible(false)


func open_shop() -> void:
	if _open_tween and _open_tween.is_valid():
		_open_tween.kill()
	is_open = true
	is_animating = true
	if _selected_id == "" or not _pedestals.has(_selected_id):
		_selected_id = GameState.equipped_weapon_id
	_hovered_id = ""
	visible = true

	_refresh_all_pedestal_visual_states()
	for item_id in GameState.SHOP_ITEMS_ORDER:
		_rebuild_pedestal_model(item_id)

	_dais_root.position.y = -0.38
	_dais_root.scale = Vector3(0.92, 0.25, 0.92)
	if is_instance_valid(_booth_root):
		_booth_root.position.y = -3.9
	_magic_particles.emitting = true

	for item_id in GameState.SHOP_ITEMS_ORDER:
		var p: Dictionary = _pedestals[item_id]
		var body: Node3D = p["body"]
		body.position.y = -1.85
		body.scale = Vector3(0.45, 0.45, 0.45)

	if is_instance_valid(_soldier):
		_soldier.visible = true
		if _soldier.has_method("set_badge_visible"):
			_soldier.set_badge_visible(false)
		var s_body: Node3D = _soldier.get_rise_body()
		if is_instance_valid(s_body):
			s_body.position.y = -2.2
			s_body.scale = Vector3(0.55, 0.55, 0.55)

	_spawn_burst_particles(Vector3(0.0, 0.35, 0.0), Color(0.98, 0.78, 0.36), 28, 6.2)
	AudioManager.play_sfx("crate_open", -2.5, 0.03)

	_open_tween = create_tween()
	_open_tween.set_parallel(true)
	_open_tween.tween_property(_dais_root, "position:y", 0.0, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_open_tween.tween_property(_dais_root, "scale", Vector3.ONE, 0.46).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if is_instance_valid(_booth_root):
		_open_tween.tween_property(_booth_root, "position:y", 0.0, 0.56).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(0.05)

	if is_instance_valid(_soldier):
		var s_body: Node3D = _soldier.get_rise_body()
		if is_instance_valid(s_body):
			_open_tween.tween_property(s_body, "position:y", 0.0, 0.52).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(0.12)
			_open_tween.tween_property(s_body, "scale", Vector3.ONE, 0.46).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(0.12)

	for idx in range(GameState.SHOP_ITEMS_ORDER.size()):
		var iid: String = GameState.SHOP_ITEMS_ORDER[idx]
		var body: Node3D = _pedestals[iid]["body"]
		var delay := 0.14 + float(idx) * 0.028
		_open_tween.tween_property(body, "position:y", 0.0, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(delay)
		_open_tween.tween_property(body, "scale", Vector3.ONE, 0.40).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(delay)

	_trigger_soldier_reaction("wave_clear", "salute")

	_open_tween.chain().tween_callback(func():
		is_animating = false
		if is_instance_valid(_soldier) and _soldier.has_method("set_badge_visible"):
			_soldier.set_badge_visible(true)
		selected_item_changed.emit(_selected_id)
		shop_opened.emit()
	)


func close_shop(on_finished: Callable = Callable()) -> void:
	if not is_open:
		hide_soldier_immediate()
		if on_finished.is_valid():
			on_finished.call()
		return
	if _open_tween and _open_tween.is_valid():
		_open_tween.kill()

	AudioManager.stop_voice(false)
	is_animating = true
	_magic_particles.emitting = false
	_hovered_id = ""
	if is_instance_valid(_soldier) and _soldier.has_method("set_badge_visible"):
		_soldier.set_badge_visible(false)
	_spawn_burst_particles(Vector3(0.0, 0.35, 0.0), Color(0.98, 0.72, 0.28), 20, 5.2)
	AudioManager.play_sfx("roll", -4.0, 0.05)

	_open_tween = create_tween()
	_open_tween.set_parallel(true)
	for idx in range(GameState.SHOP_ITEMS_ORDER.size()):
		var iid: String = GameState.SHOP_ITEMS_ORDER[idx]
		var body: Node3D = _pedestals[iid]["body"]
		var delay := float(GameState.SHOP_ITEMS_ORDER.size() - 1 - idx) * 0.015
		_open_tween.tween_property(body, "position:y", -1.85, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(delay)
		_open_tween.tween_property(body, "scale", Vector3(0.35, 0.35, 0.35), 0.26).set_delay(delay)

	if is_instance_valid(_soldier):
		var s_body: Node3D = _soldier.get_rise_body()
		if is_instance_valid(s_body):
			_open_tween.tween_property(s_body, "position:y", -2.2, 0.30).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(0.04)
			_open_tween.tween_property(s_body, "scale", Vector3(0.35, 0.35, 0.35), 0.28).set_delay(0.04)

	if is_instance_valid(_booth_root):
		_open_tween.tween_property(_booth_root, "position:y", -3.9, 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(0.08)
	_open_tween.tween_property(_dais_root, "position:y", -0.38, 0.34).set_ease(Tween.EASE_IN).set_delay(0.14)
	_open_tween.tween_property(_dais_root, "scale", Vector3(0.88, 0.20, 0.88), 0.34).set_ease(Tween.EASE_IN).set_delay(0.14)

	_open_tween.chain().tween_callback(func():
		is_open = false
		is_animating = false
		visible = false
		hide_soldier_immediate()
		shop_closed.emit()
		if on_finished.is_valid():
			on_finished.call()
	)


func get_active_inspect_id() -> String:
	if _hovered_id != "":
		return _hovered_id
	return _selected_id


func get_selected_id() -> String:
	return _selected_id


func select_item(item_id: String) -> void:
	if not _pedestals.has(item_id):
		return
	_selected_id = item_id
	AudioManager.play_sfx("ui_click", -5.0, 0.04)
	selected_item_changed.emit(_selected_id)


func select_adjacent_item(step: int) -> void:
	if not is_open or is_animating or _pedestals.is_empty():
		return
	var ids := _pedestals.keys()
	_hovered_id = ""
	select_item(String(ids[posmod(ids.find(_selected_id) + step, ids.size())]))


func _trigger_soldier_reaction(category: String, anim_kind: String = "pump") -> void:
	if not is_open or not is_instance_valid(_soldier):
		return
	if GameState.phase != GameState.Phase.UPGRADE:
		return
	if anim_kind == "salute":
		_soldier.play_salute()
	else:
		_soldier.play_fist_pump()
	var line_data: Dictionary = _soldier.pick_line(category)
	var tag := String(line_data.get("tag", "FIELD COMMAND"))
	var text := String(line_data.get("text", "Hold the line and push back the horde!"))
	var voice_path := String(line_data.get("voice", ""))
	var emotion := String(line_data.get("emotion", "tactical"))
	var accent := Color(0.45, 0.94, 0.56)
	match category:
		"weapon_buy", "weapon_upgrade":
			accent = Color(0.98, 0.74, 0.28)
		"armor_gear", "defense_gear":
			accent = Color(0.54, 0.94, 0.48)
		"wave_clear":
			accent = Color(0.96, 0.78, 0.32)
	var dur := AudioManager.play_voice_line(voice_path, {
		"mode": "commander",
		"emotion": emotion,
		"volume_db": 0.8,
		"ptt": true,
		"squelch": true,
	})
	soldier_spoke.emit(tag, text, accent, emotion, dur)


func notify_supply_purchase(_kind: String = "supply") -> void:
	_trigger_soldier_reaction("supply", "pump")


func trigger_primary_on_selected() -> void:
	if is_animating or _selected_id == "":
		return
	_selected_id = get_active_inspect_id()
	var res := GameState.execute_shop_primary(_selected_id)
	var ok := bool(res.get("ok", false))
	if ok:
		AudioManager.play_sfx(String(res.get("sfx", "weapon_upgrade")), -2.5, 0.03)
		_pulse_pedestal(_selected_id, Color(0.40, 0.96, 0.56))
		_trigger_soldier_reaction(String(res.get("action", "defense_gear")), "pump")
	else:
		AudioManager.play_sfx("empty", -3.5)
	item_action_feedback.emit(String(res.get("msg", "")), ok)


func trigger_secondary_on_selected() -> void:
	if is_animating or _selected_id == "":
		return
	_selected_id = get_active_inspect_id()
	var res := GameState.execute_shop_secondary(_selected_id)
	var ok := bool(res.get("ok", false))
	if ok:
		AudioManager.play_sfx(String(res.get("sfx", "weapon_upgrade")), -2.0, 0.03)
		_pulse_pedestal(_selected_id, Color(0.36, 0.90, 1.0))
		_trigger_soldier_reaction(String(res.get("action", "weapon_upgrade")), "pump")
	else:
		AudioManager.play_sfx("empty", -3.5)
	item_action_feedback.emit(String(res.get("msg", "")), ok)


func _pulse_pedestal(item_id: String, color: Color, particle_count: int = 14) -> void:
	if not _pedestals.has(item_id):
		return
	var p: Dictionary = _pedestals[item_id]
	var pos: Vector3 = (p["root"] as Node3D).position + Vector3(0.0, float(p["base_y"]), 0.0)
	_spawn_burst_particles(pos, color, particle_count, 4.4)
	var pivot: Node3D = p["display_pivot"]
	var base_s := float(p["base_scale"])
	var tw := create_tween()
	tw.tween_property(pivot, "scale", Vector3.ONE * (base_s * 1.32), 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(pivot, "scale", Vector3.ONE * base_s, 0.18).set_ease(Tween.EASE_IN_OUT)


func _spawn_burst_particles(pos: Vector3, color: Color, count: int, speed: float) -> void:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.94
	burst.amount = count
	burst.lifetime = 0.55
	burst.direction = Vector3(0.0, 1.0, 0.0)
	burst.spread = 82.0
	burst.initial_velocity_min = speed * 0.45
	burst.initial_velocity_max = speed
	burst.gravity = Vector3(0.0, -5.5, 0.0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.09)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = color
	bm.material = bmat
	burst.mesh = bm
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	burst.position = pos
	burst.emitting = true
	get_tree().create_timer(0.70).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)


func _raycast_shop_item(screen_pos: Vector2) -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return ""
	var space := get_world_3d().direct_space_state
	if space == null:
		return ""
	var origin := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * 60.0, SHOP_COLLISION_MASK)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return ""
	var collider: Object = hit.get("collider")
	if collider and collider.has_meta("shop_item_id"):
		return String(collider.get_meta("shop_item_id"))
	return ""


func handle_shop_input(event: InputEvent) -> bool:
	if not is_open or is_animating:
		return false

	if event is InputEventMouseMotion:
		var hit_id := _raycast_shop_item(event.position)
		if hit_id == "__soldier__":
			hit_id = ""
		if hit_id != _hovered_id:
			_hovered_id = hit_id
			hovered_item_changed.emit(_hovered_id)
		return false

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var hit_id := _raycast_shop_item(event.position)
		if hit_id == "":
			return false
		if hit_id == "__soldier__":
			_trigger_soldier_reaction("wave_clear", "pump")
			return true
		if _selected_id == hit_id:
			trigger_primary_on_selected()
		else:
			select_item(hit_id)
		return true

	return false


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta

	# Rotate armory floor rings
	if is_instance_valid(_ring_outer):
		_ring_outer.rotation.y += delta * 0.35
	if is_instance_valid(_ring_mid):
		_ring_mid.rotation.y -= delta * 0.52
	if is_instance_valid(_ring_inner):
		_ring_inner.rotation.y += delta * 0.85

	# Animate all 3D display items
	for item_id_raw in _pedestals.keys():
		var item_id := String(item_id_raw)
		var p: Dictionary = _pedestals[item_id]
		var pivot: Node3D = p["display_pivot"]
		var hover_ring: MeshInstance3D = p["hover_ring"]
		var hover_ring_mat: StandardMaterial3D = p["hover_ring_mat"]
		var base_y := float(p["base_y"])
		var base_s := float(p["base_scale"])
		var phase := float(p["phase"])

		var is_hov: bool = (_hovered_id == item_id)
		var is_sel: bool = (_selected_id == item_id)

		var rot_spd := 2.6 if is_hov else (1.35 if is_sel else 0.72)
		pivot.rotation.y += delta * rot_spd

		var lift := 0.14 if is_hov else (0.08 if is_sel else 0.0)
		var bob := sin(_time * 2.3 + phase) * 0.045
		pivot.position.y = lerpf(pivot.position.y, base_y + lift + bob, minf(1.0, delta * 14.0))

		var target_s := base_s * (1.13 if is_hov else (1.07 if is_sel else 1.0))
		pivot.scale = pivot.scale.lerp(Vector3.ONE * target_s, minf(1.0, delta * 14.0))

		var thead: Node3D = p.get("turret_head")
		if is_instance_valid(thead):
			thead.rotation.y = sin(_time * 1.4 + phase) * 0.55

		hover_ring.visible = is_hov or is_sel
		if hover_ring.visible:
			if is_hov:
				hover_ring_mat.albedo_color = Color(1.0, 0.88, 0.34, 0.95)
			else:
				hover_ring_mat.albedo_color = Color(0.45, 0.94, 0.56, 0.85)
			var pulse := 1.0 + sin(_time * 6.0) * 0.06
			hover_ring.scale = Vector3(pulse, 0.30, pulse)

	# Floating 3D tag above active hovered / selected pedestal
	if is_instance_valid(_inspect_label_3d):
		var active_id := get_active_inspect_id()
		if is_animating or active_id == "" or not _pedestals.has(active_id):
			_inspect_label_3d.visible = false
		else:
			var ap: Dictionary = _pedestals[active_id]
			var aroot: Node3D = ap["root"]
			var a_info := GameState.get_shop_item_info(active_id)
			var y_off := 0.96 if (GameState.ARMOR_CATALOG.has(active_id) or GameState.WEAPON_CATALOG.has(active_id) or active_id == "grenade" or active_id == "sentry" or active_id == "gatling" or active_id == "rocket" or active_id == "laser") else 0.72
			var target_lpos := aroot.position + Vector3(0.0, float(ap["base_y"]) + y_off, 0.0)
			if not _inspect_label_3d.visible:
				_inspect_label_3d.position = target_lpos
			else:
				_inspect_label_3d.position = _inspect_label_3d.position.lerp(target_lpos, minf(1.0, delta * 18.0))
			_inspect_label_3d.text = "%s\n%s" % [String(a_info.get("short", active_id)).to_upper(), String(a_info.get("status_tag", ""))]
			_inspect_label_3d.modulate = a_info.get("accent_color", Color(0.98, 0.94, 0.84))
			_inspect_label_3d.visible = true
