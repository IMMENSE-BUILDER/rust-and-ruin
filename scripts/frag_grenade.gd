extends Node3D

var start_pos: Vector3 = Vector3.ZERO
var bounce_pos: Vector3 = Vector3.ZERO
var target_pos: Vector3 = Vector3.ZERO
var damage: float = 120.0
var blast_radius: float = 3.6

var _flight_dur: float = 0.42
var _bounce_dur: float = 0.20
var _fuse_after_land: float = 0.08
var _elapsed: float = 0.0
var _phase: int = 0 # 0=main arc, 1=bounce skip, 2=settled fuse
var _detonated: bool = false

@onready var model: Node3D = $GrenadeModel
@onready var flash_light: OmniLight3D = $FlashLight
@onready var warning_ring: MeshInstance3D = $WarningRing


func setup(origin: Vector3, dest: Vector3, dmg: float, radius: float) -> void:
	start_pos = origin
	target_pos = Vector3(clampf(dest.x, -16.0, 16.0), 0.14, clampf(dest.z, -16.0, 16.0))
	bounce_pos = start_pos.lerp(target_pos, 0.78)
	bounce_pos.y = 0.14
	damage = dmg
	blast_radius = radius
	global_position = origin


func _ready() -> void:
	flash_light.visible = false
	if is_instance_valid(warning_ring):
		warning_ring.scale = Vector3(blast_radius, 1.0, blast_radius)


func _physics_process(delta: float) -> void:
	if _detonated:
		return

	_elapsed += delta
	if _phase == 0:
		var t := clampf(_elapsed / _flight_dur, 0.0, 1.0)
		var next_xz := start_pos.lerp(bounce_pos, t)
		var arc_h := sin(t * PI) * 2.5
		var next_pos := Vector3(next_xz.x, lerpf(start_pos.y, bounce_pos.y, t) + arc_h, next_xz.z)

		# Check collision with world cover (layer 1) while flying low
		if t > 0.15 and next_pos.y < 2.2:
			var space := get_world_3d().direct_space_state
			if space:
				var q := PhysicsRayQueryParameters3D.create(global_position, next_pos, 1)
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					var hit_pt: Vector3 = hit["position"]
					var rebound_dir := (global_position - next_pos)
					rebound_dir.y = 0.0
					if rebound_dir.length_squared() < 0.001:
						rebound_dir = Vector3.BACK
					rebound_dir = rebound_dir.normalized()
					bounce_pos = Vector3(hit_pt.x, 0.14, hit_pt.z) + rebound_dir * 0.35
					target_pos = bounce_pos + rebound_dir * 0.65
					target_pos.x = clampf(target_pos.x, -16.0, 16.0)
					target_pos.z = clampf(target_pos.z, -16.0, 16.0)
					_phase = 1
					_elapsed = 0.0
					global_position = bounce_pos
					AudioManager.play_sfx("grenade_bounce", -6.0, 0.14)
					RigHelper.spawn_dust_burst(get_tree().current_scene, bounce_pos, Color(0.65, 0.60, 0.52), 5, 2.2, 0.20, 0.07)
					return

		global_position = next_pos
		model.rotation.x += delta * 14.0
		model.rotation.z += delta * 9.0
		model.rotation.y += delta * 6.0
		if is_instance_valid(warning_ring):
			warning_ring.global_position = Vector3(target_pos.x, 0.04, target_pos.z)
			var pulse := 0.92 + 0.08 * sin(_elapsed * 18.0)
			warning_ring.scale = Vector3(blast_radius * pulse, 1.0, blast_radius * pulse)

		if t >= 1.0:
			_phase = 1
			_elapsed = 0.0
			global_position = bounce_pos
			AudioManager.play_sfx("grenade_bounce", -7.0, 0.14)
			RigHelper.spawn_dust_burst(get_tree().current_scene, bounce_pos, Color(0.65, 0.60, 0.52), 5, 2.2, 0.20, 0.07)
	elif _phase == 1:
		var bt := clampf(_elapsed / _bounce_dur, 0.0, 1.0)
		var next_xz := bounce_pos.lerp(target_pos, bt)
		var hop := sin(bt * PI) * 0.58
		global_position = Vector3(next_xz.x, 0.14 + hop, next_xz.z)
		model.rotation.x += delta * 7.0
		model.rotation.z += delta * 5.0
		flash_light.visible = int(_elapsed * 22.0) % 2 == 0
		if is_instance_valid(warning_ring):
			warning_ring.global_position = Vector3(target_pos.x, 0.04, target_pos.z)
			var pulse := 0.90 + 0.12 * sin(_elapsed * 26.0)
			warning_ring.scale = Vector3(blast_radius * pulse, 1.0, blast_radius * pulse)
		if bt >= 1.0:
			_phase = 2
			_elapsed = 0.0
			global_position = target_pos
			AudioManager.play_sfx("grenade_bounce", -9.5, 0.14)
	else:
		# Final brief fuse blink before blast
		flash_light.visible = int(_elapsed * 28.0) % 2 == 0
		if _elapsed >= _fuse_after_land:
			_detonate()


func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	PulpNoirTheme.spawn_explosion_popup(global_position)

	var center := Vector3(global_position.x, 0.25, global_position.z)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var d := Vector2(enemy.global_position.x - center.x, enemy.global_position.z - center.z).length()
		if d <= blast_radius:
			var falloff := lerpf(1.0, 0.62, clampf(d / blast_radius, 0.0, 1.0))
			var dir: Vector3 = enemy.global_position - center
			dir.y = 0.0
			if dir.length_squared() < 0.01:
				dir = Vector3.FORWARD
			if enemy.has_method("take_hit"):
				enemy.take_hit(damage * falloff, dir.normalized(), 1.0, true, "grenade")

	_spawn_explosion_vfx(center, blast_radius)
	AudioManager.play_sfx("explosion", -1.5, 0.08)
	var main := get_tree().current_scene
	if main and main.has_method("add_camera_shake"):
		main.add_camera_shake(0.55)
	queue_free()


func _spawn_explosion_vfx(pos: Vector3, radius: float) -> void:
	var root := get_tree().current_scene
	if root == null:
		return

	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.56, 0.14, 0.88)
	sm.material = mat
	orb.mesh = sm
	root.add_child(orb)
	orb.global_position = pos
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(orb, "scale", Vector3.ONE * (radius * 1.35), 0.24).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.26)
	tw.chain().tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free()
	)

	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.96
	burst.amount = 24
	burst.lifetime = 0.45
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 82.0
	burst.initial_velocity_min = 4.5
	burst.initial_velocity_max = 11.5
	burst.gravity = Vector3(0, -16.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, 0.14)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.68, 0.22)
	bm.material = bmat
	burst.mesh = bm
	root.add_child(burst)
	burst.global_position = pos
	burst.emitting = true
	root.get_tree().create_timer(0.6).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)
