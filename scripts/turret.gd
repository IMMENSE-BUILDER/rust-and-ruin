extends StaticBody3D

enum TurretType {
	SENTRY,
	GATLING,
	ROCKET,
	LASER,
}

@export var turret_type: TurretType = TurretType.SENTRY

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const ROCKET_SCENE := preload("res://scenes/rocket_projectile.tscn")

@onready var base_model: Node3D = $BaseModel
@onready var head_pivot: Node3D = $HeadPivot
@onready var sentry_model: Node3D = $HeadPivot/HeadModel
@onready var gatling_model: Node3D = $HeadPivot/GatlingModel
@onready var rocket_model: Node3D = $HeadPivot/RocketModel
@onready var laser_model: Node3D = $HeadPivot/LaserModel
@onready var muzzle_marker: Marker3D = $HeadPivot/MuzzleMarker
@onready var muzzle_left: Marker3D = $HeadPivot/MuzzleLeft
@onready var muzzle_right: Marker3D = $HeadPivot/MuzzleRight
@onready var muzzle_light: OmniLight3D = $HeadPivot/MuzzleLight
@onready var hp_bar_bg: MeshInstance3D = $HealthBarBG
@onready var hp_bar_fill: MeshInstance3D = $HealthBarBG/HealthBarFill

var hp: float = 135.0
var max_hp: float = 135.0
var _fire_cd: float = 0.0
var _flash_t: float = 0.0
var _current_target: Node3D = null
var _gatling_side: bool = false

# Procedural animation state
var _scan_time: float = 0.0
var _recoil_t: float = 0.0
var _hit_shake_t: float = 0.0
var _gatling_spin_vel: float = 0.0
var _sentry_barrel_toggle: bool = false
var _place_anim_active: bool = false

var _sentry_barrel_l: Node3D
var _sentry_barrel_r: Node3D
var _gatling_gun_l: Node3D
var _gatling_gun_r: Node3D
var _gatling_spin_l: Node3D
var _gatling_spin_r: Node3D
var _rocket_pod_pivot: Node3D
var _laser_core: Node3D
var _flash_center: Node3D
var _flash_left: Node3D
var _flash_right: Node3D
var _flash_laser: Node3D


func _ready() -> void:
	_scan_time = randf() * TAU
	_rig_turret_parts()
	_apply_type_setup(true)
	muzzle_light.visible = false
	GameState.repair_all_defenses_requested.connect(repair_full)
	GameState.defense_stats_changed.connect(_refresh_stats)


func _rig_turret_parts() -> void:
	# Sentry barrels
	if is_instance_valid(sentry_model):
		_sentry_barrel_l = sentry_model.find_child("BarrelL", true, false) as Node3D
		_sentry_barrel_r = sentry_model.find_child("BarrelR", true, false) as Node3D
		_flash_center = RigHelper.spawn_muzzle_flash_node(sentry_model, Vector3(0.0, 0.12, -0.84), 0.90)

	# Gatling spinning barrel clusters & gun mounts
	if is_instance_valid(gatling_model):
		var xf := RigHelper.snapshot_transforms(gatling_model)
		var left_spin_names: Array[String] = []
		var right_spin_names: Array[String] = []
		var left_mount_names: Array[String] = []
		var right_mount_names: Array[String] = []
		for child in gatling_model.get_children():
			if not (child is Node3D):
				continue
			var c3 := child as Node3D
			var cname := String(c3.name)
			if cname.begins_with("Barrel_") or cname.begins_with("Collar") or cname.begins_with("TipCollar"):
				if c3.position.x < 0.0:
					left_spin_names.append(cname)
				else:
					right_spin_names.append(cname)
			elif cname.begins_with("Mount") or cname == "FeedL" or cname == "FeedR":
				if c3.position.x < 0.0:
					left_mount_names.append(cname)
				else:
					right_mount_names.append(cname)

		_gatling_gun_l = RigHelper.create_pivot(gatling_model, gatling_model, "GunL", Vector3(-0.24, 0.13, -0.22), left_mount_names, xf)
		_gatling_gun_r = RigHelper.create_pivot(gatling_model, gatling_model, "GunR", Vector3(0.24, 0.13, -0.22), right_mount_names, xf)
		_gatling_spin_l = RigHelper.create_pivot(gatling_model, _gatling_gun_l, "BarrelSpinL", Vector3(-0.24, 0.13, -0.56), left_spin_names, xf, _gatling_gun_l.transform)
		_gatling_spin_r = RigHelper.create_pivot(gatling_model, _gatling_gun_r, "BarrelSpinR", Vector3(0.24, 0.13, -0.56), right_spin_names, xf, _gatling_gun_r.transform)
		_flash_left = RigHelper.spawn_muzzle_flash_node(_gatling_gun_l, Vector3(0.0, 0.0, -0.72), 0.78)
		_flash_right = RigHelper.spawn_muzzle_flash_node(_gatling_gun_r, Vector3(0.0, 0.0, -0.72), 0.78)

	# Heavy Rocket pod pivot
	if is_instance_valid(rocket_model):
		var rxf := RigHelper.snapshot_transforms(rocket_model)
		var pod_names: Array[String] = []
		for child in rocket_model.get_children():
			if not (child is Node3D):
				continue
			var cname := String(child.name)
			if cname.begins_with("Pod") or cname.begins_with("Tube") or cname.begins_with("Warhead") or cname == "HazardTrim":
				pod_names.append(cname)
		_rocket_pod_pivot = RigHelper.create_pivot(rocket_model, rocket_model, "PodPivot", Vector3(0.0, 0.25, 0.0), pod_names, rxf)

	# Laser turret energy core & emitter flash
	if is_instance_valid(laser_model):
		_laser_core = laser_model.find_child("EnergyCore", true, false) as Node3D
		_flash_laser = RigHelper.spawn_muzzle_flash_node(laser_model, Vector3(0.0, 0.12, -0.92), 0.85, Color(0.24, 0.95, 1.0, 0.92))


func play_place_anim() -> void:
	if not is_inside_tree():
		return
	_place_anim_active = true
	var root := get_tree().current_scene
	RigHelper.spawn_dust_burst(root, global_position + Vector3(0, 0.12, 0), Color(0.72, 0.66, 0.54), 12, 4.2, 0.34, 0.11)
	var accent_col := Color(0.24, 0.94, 1.0) if turret_type == TurretType.LASER else Color(1.0, 0.76, 0.28)
	RigHelper.spawn_dust_burst(root, global_position + Vector3(0, 0.22, 0), accent_col, 6, 4.8, 0.24, 0.07)

	base_model.position.y = 0.52
	head_pivot.position.y = 0.72 + 0.52
	base_model.scale = Vector3(0.70, 1.32, 0.70)
	head_pivot.scale = Vector3(0.70, 1.32, 0.70)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(base_model, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(head_pivot, "position:y", 0.72, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(base_model, "scale", Vector3(1.18, 0.82, 1.18), 0.16)
	tw.tween_property(head_pivot, "scale", Vector3(1.18, 0.82, 1.18), 0.16)
	tw.chain().set_parallel(true)
	tw.tween_property(base_model, "scale", Vector3(0.95, 1.06, 0.95), 0.09)
	tw.tween_property(head_pivot, "scale", Vector3(0.95, 1.06, 0.95), 0.09)
	tw.chain().set_parallel(true)
	tw.tween_property(base_model, "scale", Vector3.ONE, 0.08)
	tw.tween_property(head_pivot, "scale", Vector3.ONE, 0.08)
	tw.chain().tween_callback(func():
		_place_anim_active = false
	)


func setup(ttype: TurretType) -> void:
	turret_type = ttype
	if is_inside_tree():
		_apply_type_setup(true)


func get_turret_id() -> String:
	return _get_turret_id()


func _get_turret_id() -> String:
	match turret_type:
		TurretType.GATLING:
			return "gatling"
		TurretType.ROCKET:
			return "rocket"
		TurretType.LASER:
			return "laser"
		_:
			return "sentry"


func _apply_type_setup(reset_hp: bool) -> void:
	sentry_model.visible = (turret_type == TurretType.SENTRY)
	gatling_model.visible = (turret_type == TurretType.GATLING)
	rocket_model.visible = (turret_type == TurretType.ROCKET)
	if is_instance_valid(laser_model):
		laser_model.visible = (turret_type == TurretType.LASER)

	var stats := GameState.get_turret_stats(_get_turret_id())
	max_hp = float(stats["max_hp"])
	if reset_hp:
		hp = max_hp
	_update_hp_bar()


func _refresh_stats() -> void:
	var health_ratio := hp / max_hp
	_apply_type_setup(false)
	hp = max_hp * health_ratio
	_update_hp_bar()


func repair_full() -> void:
	_apply_type_setup(false)
	hp = max_hp
	_update_hp_bar()


func _destroy_turret() -> void:
	remove_from_group("turrets")
	remove_from_group("defenses")
	collision_layer = 0
	if has_node("CollisionShape3D"):
		$CollisionShape3D.set_deferred("disabled", true)
	GameState.stats_changed.emit()
	queue_free()


func take_defense_damage(dmg: float, _attacker: Node = null) -> void:
	hp -= dmg
	_hit_shake_t = 0.16
	_update_hp_bar()
	if hp <= 0.0:
		_spawn_debris(Color(0.85, 0.55, 0.20), 10)
		_destroy_turret()


func receive_brute_smash(dmg: float) -> void:
	hp -= dmg
	_hit_shake_t = 0.24
	_update_hp_bar()
	_spawn_debris(Color(0.85, 0.55, 0.20), 10)
	if hp <= 0.0:
		var tname := String(GameState.GEAR_CATALOG[_get_turret_id()]["name"])
		GameState.emit_toast("%s destroyed by Brute!" % tname, Color(0.95, 0.35, 0.25))
		_destroy_turret()


func receive_crusher_charge(dmg: float) -> void:
	hp -= dmg
	_hit_shake_t = 0.28
	_update_hp_bar()
	_spawn_debris(Color(0.95, 0.50, 0.18), 16)
	if hp <= 0.0:
		var tname := String(GameState.GEAR_CATALOG[_get_turret_id()]["name"])
		GameState.emit_toast("%s wrecked by Siege Crusher!" % tname, Color(0.98, 0.32, 0.18))
		_destroy_turret()


func _update_hp_bar() -> void:
	if hp >= max_hp:
		hp_bar_bg.visible = false
		return
	hp_bar_bg.visible = true
	var r := clampf(hp / max_hp, 0.0, 1.0)
	hp_bar_fill.scale.x = maxf(0.01, r)
	hp_bar_fill.position.x = -(1.0 - r) * 0.52


func _physics_process(delta: float) -> void:
	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		return

	_scan_time += delta
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			muzzle_light.visible = false
			if _flash_center:
				_flash_center.visible = false
			if _flash_left:
				_flash_left.visible = false
			if _flash_right:
				_flash_right.visible = false
			if _flash_laser:
				_flash_laser.visible = false

	if _fire_cd > 0.0:
		_fire_cd -= delta
	if _recoil_t > 0.0:
		_recoil_t = move_toward(_recoil_t, 0.0, delta * 9.5)
	if _hit_shake_t > 0.0:
		_hit_shake_t = maxf(0.0, _hit_shake_t - delta)

	_update_turret_micro_anims(delta)

	if GameState.phase != GameState.Phase.PLAYING:
		# Smooth idle scanning swivel during PREP
		var prep_scan := sin(_scan_time * 1.15) * 0.65
		head_pivot.rotation.y = lerp_angle(head_pivot.rotation.y, prep_scan, minf(1.0, delta * 3.5))
		return

	var stats := GameState.get_turret_stats(_get_turret_id())
	var eff_range := float(stats["range"])
	if not is_instance_valid(_current_target) or global_position.distance_to(_current_target.global_position) > eff_range:
		_current_target = _acquire_target(eff_range)

	if _current_target == null:
		# Smooth idle scanning swivel while waiting for infected
		var idle_scan := sin(_scan_time * 1.25) * 0.72
		head_pivot.rotation.y = lerp_angle(head_pivot.rotation.y, idle_scan, minf(1.0, delta * 3.2))
		return

	var to_enemy := _current_target.global_position - global_position
	to_enemy.y = 0.0
	if to_enemy.length_squared() > 0.01:
		var desired_yaw := atan2(-to_enemy.x, -to_enemy.z)
		head_pivot.rotation.y = lerp_angle(head_pivot.rotation.y, desired_yaw, minf(1.0, delta * 12.0))

		if _fire_cd <= 0.0 and absf(angle_difference(head_pivot.rotation.y, desired_yaw)) < 0.35:
			_fire_at(to_enemy.normalized(), stats)


func _update_turret_micro_anims(delta: float) -> void:
	var shake_z := 0.0
	var shake_x := 0.0
	if _hit_shake_t > 0.0:
		var mag := (_hit_shake_t / 0.24) * 0.08
		shake_z = sin(_scan_time * 55.0) * mag
		shake_x = cos(_scan_time * 48.0) * mag * 0.7
	if not _place_anim_active:
		base_model.rotation.z = shake_z * 0.5
		head_pivot.rotation.z = shake_z

	if turret_type == TurretType.SENTRY:
		sentry_model.position.z = lerpf(sentry_model.position.z, _recoil_t * 0.085, minf(1.0, delta * 24.0))
		sentry_model.rotation.x = lerpf(sentry_model.rotation.x, _recoil_t * 0.065 + shake_x, minf(1.0, delta * 24.0))
		if _sentry_barrel_l and _sentry_barrel_r:
			var kick_l := 0.08 * _recoil_t if _sentry_barrel_toggle else 0.02 * _recoil_t
			var kick_r := 0.08 * _recoil_t if not _sentry_barrel_toggle else 0.02 * _recoil_t
			_sentry_barrel_l.position.z = lerpf(_sentry_barrel_l.position.z, -0.48 + kick_l, minf(1.0, delta * 28.0))
			_sentry_barrel_r.position.z = lerpf(_sentry_barrel_r.position.z, -0.48 + kick_r, minf(1.0, delta * 28.0))
	elif turret_type == TurretType.GATLING:
		if _current_target != null and GameState.phase == GameState.Phase.PLAYING:
			_gatling_spin_vel = lerpf(_gatling_spin_vel, 30.0, minf(1.0, delta * 10.0))
		else:
			_gatling_spin_vel = move_toward(_gatling_spin_vel, 0.0, delta * 16.0)
		if _gatling_spin_l:
			_gatling_spin_l.rotation.z += _gatling_spin_vel * delta
		if _gatling_spin_r:
			_gatling_spin_r.rotation.z -= _gatling_spin_vel * delta
		gatling_model.position.z = lerpf(gatling_model.position.z, _recoil_t * 0.055, minf(1.0, delta * 24.0))
		gatling_model.rotation.x = lerpf(gatling_model.rotation.x, _recoil_t * 0.03 + shake_x, minf(1.0, delta * 24.0))
		if _gatling_gun_l and _gatling_gun_r:
			var l_kick := -0.22 + (0.075 * _recoil_t if _gatling_side else 0.0)
			var r_kick := -0.22 + (0.075 * _recoil_t if not _gatling_side else 0.0)
			_gatling_gun_l.position.z = lerpf(_gatling_gun_l.position.z, l_kick, minf(1.0, delta * 30.0))
			_gatling_gun_r.position.z = lerpf(_gatling_gun_r.position.z, r_kick, minf(1.0, delta * 30.0))
	elif turret_type == TurretType.ROCKET:
		if _rocket_pod_pivot:
			_rocket_pod_pivot.position.z = lerpf(_rocket_pod_pivot.position.z, _recoil_t * 0.16, minf(1.0, delta * 16.0))
			_rocket_pod_pivot.rotation.x = lerpf(_rocket_pod_pivot.rotation.x, _recoil_t * 0.18 + shake_x, minf(1.0, delta * 16.0))
		if not _place_anim_active:
			rocket_model.position.y = lerpf(rocket_model.position.y, -_recoil_t * 0.05, minf(1.0, delta * 18.0))
	elif turret_type == TurretType.LASER and is_instance_valid(laser_model):
		laser_model.position.z = lerpf(laser_model.position.z, _recoil_t * 0.06, minf(1.0, delta * 22.0))
		laser_model.rotation.x = lerpf(laser_model.rotation.x, _recoil_t * 0.04 + shake_x, minf(1.0, delta * 22.0))
		if is_instance_valid(_laser_core):
			var core_pulse := 1.0 + 0.12 * sin(_scan_time * 9.0) + _recoil_t * 0.18
			_laser_core.scale = Vector3(core_pulse, 1.0, core_pulse)


func _acquire_target(eff_range: float) -> Node3D:
	var best: Node3D = null
	var best_score := -INF
	var r2 := eff_range * eff_range
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		var d2 := global_position.distance_squared_to(enemy.global_position)
		if d2 <= r2:
			var sc := -d2
			if turret_type == TurretType.ROCKET or turret_type == TurretType.LASER:
				var ekind = enemy.get("kind")
				if ekind in [2, 5, 6, 7]:
					sc += 120.0 if turret_type == TurretType.LASER else 75.0
			if sc > best_score:
				best_score = sc
				best = enemy
	return best


func _fire_at(dir: Vector3, stats: Dictionary) -> void:
	_fire_cd = float(stats["fire_interval"])
	_recoil_t = 1.0
	var dmg := float(stats["damage"])
	var ap := float(stats["ap_ratio"])

	if turret_type == TurretType.LASER:
		var muzzle_pos := laser_model.to_global(Vector3(0.0, 0.12, -0.92)) if is_instance_valid(laser_model) else muzzle_marker.global_position
		var eff_range := float(stats["range"])
		var end_pos := muzzle_pos + dir * eff_range
		var hit_enemy: Node = null
		if is_instance_valid(_current_target):
			var target_center := _current_target.global_position + Vector3(0.0, 0.85, 0.0)
			var beam_vec := target_center - muzzle_pos
			var beam_dir := beam_vec.normalized() if beam_vec.length_squared() > 0.001 else dir
			end_pos = muzzle_pos + beam_dir * minf(eff_range, beam_vec.length() + 0.4)
			var space := get_world_3d().direct_space_state
			if space:
				var q := PhysicsRayQueryParameters3D.create(muzzle_pos, muzzle_pos + beam_dir * eff_range, 1 | 4)
				q.collide_with_areas = false
				q.collide_with_bodies = true
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					end_pos = hit["position"]
					var col: Object = hit.get("collider")
					if col and col is Node and (col as Node).is_in_group("enemies"):
						hit_enemy = col as Node
				else:
					hit_enemy = _current_target
			else:
				hit_enemy = _current_target

		if is_instance_valid(hit_enemy) and hit_enemy.has_method("take_hit"):
			hit_enemy.take_hit(dmg, dir, 1.0, true)

		_spawn_laser_beam(muzzle_pos, end_pos)
		if _flash_laser:
			_flash_laser.visible = true
			_flash_laser.rotation.z = randf() * TAU
		muzzle_light.light_color = Color(0.22, 0.94, 1.0)
		muzzle_light.visible = true
		_flash_t = 0.08
		AudioManager.play_sfx("laser_zap", -6.5, 0.08, 45)
		return

	muzzle_light.light_color = Color(1.0, 0.75, 0.36)
	if turret_type == TurretType.ROCKET:
		var r := ROCKET_SCENE.instantiate()
		get_tree().current_scene.add_child(r)
		r.setup(muzzle_marker.global_position + Vector3(0, 0.16, 0), dir, 27.0, dmg, float(stats["splash_radius"]), ap)
		# Backblast smoke puff behind rocket pod
		var back_pos := global_position + Vector3(0, 0.95, 0) - dir * 0.65
		RigHelper.spawn_dust_burst(get_tree().current_scene, back_pos, Color(0.68, 0.64, 0.58), 7, 3.6, 0.30, 0.11)
		AudioManager.play_sfx("rocket_launch", -4.0, 0.06, 120)
	elif turret_type == TurretType.GATLING:
		_gatling_side = not _gatling_side
		_gatling_spin_vel = 32.0
		var spawn_m := muzzle_left if _gatling_side else muzzle_right
		var spread_dir := dir.rotated(Vector3.UP, randf_range(-0.045, 0.045))
		var b := BULLET_SCENE.instantiate()
		get_tree().current_scene.add_child(b)
		b.setup(spawn_m.global_position, spread_dir, 54.0, dmg, true, ap)
		var fx := _flash_left if _gatling_side else _flash_right
		if fx:
			fx.visible = true
			fx.rotation.z = randf() * TAU
		AudioManager.play_sfx("gatling_shot", -8.5, 0.10, 40)
	else:
		_sentry_barrel_toggle = not _sentry_barrel_toggle
		var b := BULLET_SCENE.instantiate()
		get_tree().current_scene.add_child(b)
		b.setup(muzzle_marker.global_position, dir, 50.0, dmg, true, ap)
		if _flash_center:
			_flash_center.visible = true
			_flash_center.rotation.z = randf() * TAU
		AudioManager.play_sfx("turret_shot", -7.5, 0.08, 45)

	muzzle_light.visible = true
	_flash_t = 0.04


func _spawn_laser_beam(start_pos: Vector3, end_pos: Vector3) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var diff := end_pos - start_pos
	var dist := diff.length()
	if dist < 0.08:
		return

	var beam_root := Node3D.new()
	root.add_child(beam_root)
	beam_root.global_position = (start_pos + end_pos) * 0.5
	beam_root.look_at(end_pos, Vector3.UP)

	var outer_mat := StandardMaterial3D.new()
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.albedo_color = Color(0.18, 0.92, 1.0, 0.72)

	var outer_mesh := MeshInstance3D.new()
	var om := CylinderMesh.new()
	om.top_radius = 0.065
	om.bottom_radius = 0.065
	om.height = dist
	om.radial_segments = 8
	om.material = outer_mat
	outer_mesh.mesh = om
	outer_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_root.add_child(outer_mesh)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.albedo_color = Color(0.88, 0.99, 1.0, 0.98)

	var core_mesh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.028
	cm.bottom_radius = 0.028
	cm.height = dist
	cm.radial_segments = 8
	cm.material = core_mat
	core_mesh.mesh = cm
	core_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam_root.add_child(core_mesh)

	RigHelper.spawn_dust_burst(root, end_pos, Color(0.28, 0.95, 1.0), 6, 4.4, 0.22, 0.07)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer_mesh, "scale", Vector3(0.25, 1.0, 0.25), 0.14)
	tw.tween_property(core_mesh, "scale", Vector3(0.15, 1.0, 0.15), 0.14)
	tw.tween_property(outer_mat, "albedo_color:a", 0.0, 0.14)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(func():
		if is_instance_valid(beam_root):
			beam_root.queue_free()
	)


func _spawn_debris(color: Color, count: int) -> void:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = count
	burst.lifetime = 0.35
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 65.0
	burst.initial_velocity_min = 3.0
	burst.initial_velocity_max = 7.0
	burst.gravity = Vector3(0, -14.0, 0)
	var m := BoxMesh.new()
	m.size = Vector3(0.10, 0.10, 0.10)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material = mat
	burst.mesh = m
	var root := get_tree().current_scene
	if root:
		root.add_child(burst)
		burst.global_position = global_position + Vector3(0, 0.6, 0)
		burst.emitting = true
		get_tree().create_timer(0.45).timeout.connect(func():
			if is_instance_valid(burst):
				burst.queue_free()
		)
