extends Area3D

const MAX_SHOCKS := 3
const SHOCK_COOLDOWN_PER_ZOMBIE := 3.05

@onready var wire_model: Node3D = $WireModel
@onready var hp_bar_bg: MeshInstance3D = $HealthBarBG
@onready var hp_bar_fill: MeshInstance3D = $HealthBarBG/HealthBarFill

var hp: float = float(MAX_SHOCKS)
var max_hp: float = float(MAX_SHOCKS)
var shocks_used: int = 0

var _depleted: bool = false
var _wobble_t: float = 0.0
var _snag_intensity: float = 0.0
var _place_anim_active: bool = false
var _shocked_timers: Dictionary = {}
var _spark_timer: float = 0.15

var _arc_beams: Array[MeshInstance3D] = []
var _charge_bulbs: Array[MeshInstance3D] = []
var _bulb_on_mat: StandardMaterial3D
var _bulb_off_mat: StandardMaterial3D
var _arc_mat: StandardMaterial3D
var _spark_mesh: BoxMesh


func _ready() -> void:
	max_hp = float(MAX_SHOCKS)
	hp = max_hp
	shocks_used = 0
	hp_bar_bg.visible = false
	_setup_electric_visuals()
	GameState.repair_all_defenses_requested.connect(repair_full)


func _setup_electric_visuals() -> void:
	_bulb_on_mat = StandardMaterial3D.new()
	_bulb_on_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bulb_on_mat.albedo_color = Color(0.32, 0.94, 1.0)

	_bulb_off_mat = StandardMaterial3D.new()
	_bulb_off_mat.albedo_color = Color(0.16, 0.18, 0.22)
	_bulb_off_mat.roughness = 0.7

	_arc_mat = StandardMaterial3D.new()
	_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_mat.albedo_color = Color(0.45, 0.96, 1.0, 0.92)

	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.20, 0.24, 0.28)
	post_mat.metallic = 0.7
	post_mat.roughness = 0.4

	var coil_mat := StandardMaterial3D.new()
	coil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coil_mat.albedo_color = Color(0.18, 0.78, 0.96)

	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.045
	post_mesh.bottom_radius = 0.055
	post_mesh.height = 0.34
	post_mesh.material = post_mat

	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.075
	bulb_mesh.height = 0.15

	for x_off in [-0.72, 0.0, 0.72]:
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.position = Vector3(x_off, 0.20, 0.0)
		wire_model.add_child(post)

		var bulb := MeshInstance3D.new()
		bulb.mesh = bulb_mesh
		bulb.material_override = _bulb_on_mat
		bulb.position = Vector3(x_off, 0.40, 0.0)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wire_model.add_child(bulb)
		_charge_bulbs.append(bulb)

	# Glowing conductive rail & electric arc beams across the wire
	var rail := MeshInstance3D.new()
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(1.65, 0.035, 0.035)
	rail_mesh.material = coil_mat
	rail.mesh = rail_mesh
	rail.position = Vector3(0.0, 0.28, 0.0)
	rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wire_model.add_child(rail)

	for i in range(3):
		var arc := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.62, 0.03, 0.03)
		am.material = _arc_mat
		arc.mesh = am
		arc.position = Vector3(-0.52 + float(i) * 0.52, 0.32, 0.0)
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wire_model.add_child(arc)
		_arc_beams.append(arc)

	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.07, 0.07, 0.07)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.50, 0.96, 1.0)
	_spark_mesh.material = smat


func is_depleted() -> bool:
	return _depleted or shocks_used >= MAX_SHOCKS


func play_place_anim() -> void:
	if not is_inside_tree():
		return
	_place_anim_active = true
	RigHelper.spawn_dust_burst(get_tree().current_scene, global_position + Vector3(0, 0.14, 0), Color(0.38, 0.92, 1.0), 10, 3.8, 0.28, 0.08)
	wire_model.position.y = 0.36
	wire_model.scale = Vector3(0.70, 1.30, 0.70)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(wire_model, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(wire_model, "scale", Vector3(1.16, 0.80, 1.16), 0.14)
	tw.chain().tween_property(wire_model, "scale", Vector3(0.95, 1.06, 0.95), 0.08)
	tw.chain().tween_property(wire_model, "scale", Vector3.ONE, 0.08)
	tw.chain().tween_callback(func():
		_place_anim_active = false
	)


func repair_full() -> void:
	if _depleted:
		return
	shocks_used = 0
	max_hp = float(MAX_SHOCKS)
	hp = max_hp
	_update_charge_visuals()


func _destroy_wire() -> void:
	_depleted = true
	hp = 0.0
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	remove_from_group("wire_traps")
	remove_from_group("defenses")
	GameState.stats_changed.emit()
	queue_free()


func receive_brute_smash(_dmg: float) -> void:
	if _depleted:
		return
	_spawn_electric_burnout()
	GameState.emit_toast("Brute smashed through electric wire!", Color(0.95, 0.48, 0.22))
	_destroy_wire()


func _physics_process(delta: float) -> void:
	if _depleted:
		return
	_wobble_t += delta

	# Animate crackling electric arcs while wire still has charge
	for i in range(_arc_beams.size()):
		var arc := _arc_beams[i]
		if is_instance_valid(arc):
			arc.visible = (int((_wobble_t * 28.0) + float(i) * 3.0) % 3) != 0
			arc.rotation.z = sin(_wobble_t * 34.0 + float(i) * 2.1) * 0.35
			arc.rotation.y = cos(_wobble_t * 26.0 + float(i) * 1.7) * 0.22
			arc.position.y = 0.30 + sin(_wobble_t * 40.0 + float(i)) * 0.05

	_spark_timer -= delta
	if _spark_timer <= 0.0:
		_spark_timer = randf_range(0.28, 0.55)
		_spawn_ambient_spark()

	if GameState.phase != GameState.Phase.PLAYING:
		return

	# Tick per-zombie shock cooldowns so a single zombie doesn't drain multiple charges instantaneously
	var expired: Array[int] = []
	for key in _shocked_timers.keys():
		var rem := float(_shocked_timers[key]) - delta
		if rem <= 0.0:
			expired.append(int(key))
		else:
			_shocked_timers[key] = rem
	for key in expired:
		_shocked_timers.erase(key)

	var stats := GameState.get_wire_stats()
	var shock_duration := float(stats["shock_duration"])
	var shock_dps := float(stats["dps"])
	var slow_factor := float(stats["slow_factor"])

	for body in get_overlapping_bodies():
		if not is_instance_valid(body) or not body.is_in_group("enemies"):
			continue
		if bool(body.get("_dead")):
			continue
		var bid := body.get_instance_id()
		if _shocked_timers.has(bid):
			continue
		if body.has_method("apply_electric_shock"):
			shocks_used += 1
			hp = maxf(0.0, float(MAX_SHOCKS - shocks_used))
			_shocked_timers[bid] = SHOCK_COOLDOWN_PER_ZOMBIE
			_snag_intensity = 1.0
			body.apply_electric_shock(shock_duration, shock_dps, slow_factor)
			_spawn_shock_burst(body.global_position)
			AudioManager.play_sfx("electric_shock", -2.5, 0.10, 55)
			_update_charge_visuals()
			if shocks_used >= MAX_SHOCKS:
				_spawn_electric_burnout()
				AudioManager.play_sfx("electric_break", -2.0, 0.08, 60)
				_destroy_wire()
				return

	_snag_intensity = move_toward(_snag_intensity, 0.0, delta * 3.5)

	if not _place_anim_active and is_instance_valid(wire_model):
		if _snag_intensity > 0.01:
			wire_model.rotation.z = sin(_wobble_t * 48.0) * 0.08 * _snag_intensity
			wire_model.rotation.x = cos(_wobble_t * 40.0) * 0.06 * _snag_intensity
			var s := 1.0 + sin(_wobble_t * 52.0) * 0.06 * _snag_intensity
			wire_model.scale = Vector3(s, 1.0 / s, s)
		else:
			wire_model.rotation = wire_model.rotation.lerp(Vector3.ZERO, minf(1.0, delta * 12.0))
			wire_model.scale = wire_model.scale.lerp(Vector3.ONE, minf(1.0, delta * 12.0))


func _update_charge_visuals() -> void:
	var remaining := maxi(0, MAX_SHOCKS - shocks_used)
	for i in range(_charge_bulbs.size()):
		var bulb := _charge_bulbs[i]
		if is_instance_valid(bulb):
			bulb.material_override = _bulb_on_mat if i < remaining else _bulb_off_mat

	if remaining >= MAX_SHOCKS:
		hp_bar_bg.visible = false
		return
	hp_bar_bg.visible = remaining > 0
	var r := clampf(float(remaining) / float(MAX_SHOCKS), 0.0, 1.0)
	hp_bar_fill.scale.x = maxf(0.01, r)
	hp_bar_fill.position.x = -(1.0 - r) * 0.52


func _spawn_ambient_spark() -> void:
	if _spark_mesh == null or not is_inside_tree():
		return
	var root := get_tree().current_scene
	if root == null:
		return
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.90
	burst.amount = 3
	burst.lifetime = 0.22
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 80.0
	burst.initial_velocity_min = 1.4
	burst.initial_velocity_max = 3.2
	burst.gravity = Vector3(0, -6.0, 0)
	burst.mesh = _spark_mesh
	root.add_child(burst)
	burst.global_position = global_position + Vector3(randf_range(-0.65, 0.65), 0.34, randf_range(-0.2, 0.2))
	burst.emitting = true
	root.get_tree().create_timer(0.30).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)


func _spawn_shock_burst(target_pos: Vector3) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	RigHelper.spawn_dust_burst(root, global_position + Vector3(0, 0.36, 0), Color(0.42, 0.96, 1.0), 12, 5.2, 0.30, 0.08)
	RigHelper.spawn_dust_burst(root, target_pos + Vector3(0, 0.85, 0), Color(0.75, 0.98, 1.0), 10, 4.6, 0.28, 0.08)


func _spawn_electric_burnout() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	RigHelper.spawn_dust_burst(root, global_position + Vector3(0, 0.35, 0), Color(0.40, 0.95, 1.0), 16, 6.2, 0.42, 0.10)
	RigHelper.spawn_dust_burst(root, global_position + Vector3(0, 0.25, 0), Color(0.32, 0.34, 0.38), 10, 4.0, 0.38, 0.10)
