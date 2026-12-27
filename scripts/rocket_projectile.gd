extends Node3D

var velocity: Vector3 = Vector3.ZERO
var damage: float = 82.0
var splash_radius: float = 3.0
var ap_ratio: float = 0.85
var weapon: String = ""
var lifetime: float = 1.2
var knockback_strength: float = 0.0

var _age: float = 0.0
var _exploded: bool = false
var _trail_timer: float = 0.0

@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var flame_mesh: MeshInstance3D = $FlameMesh


func setup(origin: Vector3, dir: Vector3, speed: float, dmg: float, radius: float, armor_pierce: float = 0.85, max_range: float = 0.0, knockback: float = 0.0) -> void:
	global_position = origin
	var flat_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	velocity = flat_dir * speed
	damage = dmg
	splash_radius = radius
	ap_ratio = armor_pierce
	knockback_strength = knockback
	if max_range > 0.0 and speed > 0.0:
		lifetime = clampf(max_range / speed, 0.15, 3.0)
	look_at(origin + flat_dir, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_age += delta
	if _age >= lifetime:
		_explode(global_position)
		return

	if is_instance_valid(body_mesh):
		body_mesh.rotation.z += delta * 14.0
	if is_instance_valid(flame_mesh):
		var flicker := 0.85 + 0.45 * absf(sin(_age * 55.0))
		flame_mesh.scale = Vector3(flicker, flicker, flicker * 1.25)

	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = 0.045
		RigHelper.spawn_dust_burst(get_tree().current_scene, global_position, Color(0.68, 0.66, 0.62), 2, 1.4, 0.22, 0.09)

	var prev_pos := global_position
	var next_pos := prev_pos + velocity * delta

	var space := get_world_3d().direct_space_state
	if space:
		var query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, 1 | 4)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			_explode(hit["position"])
			return

	global_position = next_pos


func _explode(pos: Vector3) -> void:
	if _exploded:
		return
	_exploded = true
	var center := Vector3(pos.x, 0.3, pos.z)

	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var d := Vector2(enemy.global_position.x - center.x, enemy.global_position.z - center.z).length()
		if d <= splash_radius:
			var falloff := lerpf(1.0, 0.55, clampf(d / splash_radius, 0.0, 1.0))
			var dir: Vector3 = enemy.global_position - center
			dir.y = 0.0
			if dir.length_squared() < 0.01:
				dir = velocity.normalized()
			var push_dir := dir.normalized()
			if enemy.has_method("take_hit"):
				enemy.take_hit(damage * falloff, push_dir, ap_ratio, true, weapon)
			if knockback_strength > 0.0 and enemy.has_method("apply_knockback"):
				enemy.apply_knockback(push_dir, knockback_strength * falloff)

	_spawn_vfx(center)
	AudioManager.play_sfx("explosion", -4.5, 0.12, 60)
	var main := get_tree().current_scene
	if main and main.has_method("add_camera_shake"):
		main.add_camera_shake(0.26 if knockback_strength > 0.0 else 0.24)
	queue_free()


func _spawn_vfx(pos: Vector3) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.52, 0.15, 0.85)
	sm.material = mat
	orb.mesh = sm
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(orb)
	orb.global_position = pos
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(orb, "scale", Vector3.ONE * (splash_radius * 1.15), 0.20).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free()
	)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.56
	tm.rings = 24
	tm.ring_segments = 6
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(1.0, 0.76, 0.30, 0.88)
	tm.material = rmat
	ring.mesh = tm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	ring.global_position = Vector3(pos.x, 0.12, pos.z)
	ring.scale = Vector3(0.4, 0.22, 0.4)
	var rtw := root.create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring, "scale", Vector3(splash_radius * 1.85, 0.22, splash_radius * 1.85), 0.24).set_ease(Tween.EASE_OUT)
	rtw.tween_property(rmat, "albedo_color:a", 0.0, 0.26)
	rtw.chain().tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
	)

	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = 16
	burst.lifetime = 0.34
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 75.0
	burst.initial_velocity_min = 3.5
	burst.initial_velocity_max = 8.5
	burst.gravity = Vector3(0, -14.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.11, 0.11, 0.11)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.68, 0.22)
	bm.material = bmat
	burst.mesh = bm
	root.add_child(burst)
	burst.global_position = pos
	burst.emitting = true
	root.get_tree().create_timer(0.45).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)
