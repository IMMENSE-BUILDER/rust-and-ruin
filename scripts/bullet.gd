extends Node3D

const CRIT_MULT := 1.6

var velocity: Vector3 = Vector3.ZERO
var damage: float = 28.0
var ap_ratio: float = 0.25
var lifetime: float = 0.95
var from_turret: bool = false
var weapon: String = ""
var knockback: float = 0.0
var impact_color: Color = Color(0.85, 0.22, 0.16)
var impact_count: int = 5

var _age: float = 0.0
var _origin: Vector3 = Vector3.ZERO
var _spark_scene: PackedScene

@onready var tracer_mesh: MeshInstance3D = $TracerMesh

static var _tracer_mesh_cache: Dictionary = {}


static func _get_cached_tracer_mesh(col: Color, sz: Vector3) -> BoxMesh:
	var key := "%s_%s" % [col.to_html(false), str(sz)]
	if _tracer_mesh_cache.has(key):
		return _tracer_mesh_cache[key]
	var bm := BoxMesh.new()
	bm.size = sz
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	bm.material = mat
	_tracer_mesh_cache[key] = bm
	return bm


func setup(
	origin: Vector3,
	dir: Vector3,
	speed: float,
	dmg: float,
	turret_shot: bool = false,
	armor_pierce: float = 0.25,
	kb: float = 0.0,
	tracer_color: Color = Color(1.0, 0.54, 0.08, 1.0),
	tracer_size: Vector3 = Vector3(0.075, 0.075, 0.62),
	hit_color: Color = Color(1.0, 0.46, 0.08),
	hit_count: int = 5,
	max_life: float = 0.95
) -> void:
	global_position = origin
	_origin = origin
	var flat_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	velocity = flat_dir * speed
	damage = dmg
	from_turret = turret_shot
	ap_ratio = armor_pierce
	knockback = kb
	impact_color = hit_color
	impact_count = hit_count
	lifetime = max_life
	if is_instance_valid(tracer_mesh):
		tracer_mesh.mesh = _get_cached_tracer_mesh(tracer_color, tracer_size)
	look_at(origin + flat_dir, Vector3.UP)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return

	var prev_pos := global_position
	var next_pos := prev_pos + velocity * delta

	var space := get_world_3d().direct_space_state
	if space:
		var query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, 1 | 4)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit["position"]
			var hit_norm: Vector3 = hit["normal"]
			var collider: Object = hit["collider"]
			if collider and collider.has_method("take_hit"):
				var shot_dir := velocity.normalized()
				var crit: bool = weapon == "pistol" and collider.has_method("is_weak_point_hit") and collider.is_weak_point_hit(hit_pos, shot_dir)
				var dealt := damage * _range_multiplier(_origin.distance_to(hit_pos)) * (CRIT_MULT if crit else 1.0)
				var blocked: bool = collider.take_hit(dealt, shot_dir, ap_ratio, from_turret and ap_ratio >= 1.0, weapon)
				if weapon == "lmg" and collider.has_method("apply_suppression"):
					collider.apply_suppression()
				if crit:
					AudioManager.play_sfx("crit", -7.0, 0.05, 60)
					_spawn_spark(hit_pos, hit_norm, Color(1.0, 0.95, 0.55), 9, 1.7)
				if knockback > 0.0 and collider.has_method("apply_knockback"):
					collider.apply_knockback(shot_dir, knockback * (0.45 if blocked else 1.0))
				if blocked:
					_spawn_spark(hit_pos, hit_norm, Color(1.0, 0.82, 0.28), maxi(8, impact_count + 4), 1.45)
				else:
					_spawn_spark(hit_pos, hit_norm, impact_color, impact_count, 1.05 if knockback > 0.4 else 1.0)
			else:
				_spawn_spark(hit_pos, hit_norm, Color(0.85, 0.72, 0.45), 4, 1.0)
				AudioManager.play_sfx("cover_hit", -10.5, 0.14, 55)
			queue_free()
			return

	global_position = next_pos


func _range_multiplier(distance: float) -> float:
	match weapon:
		"smg":
			return remap(clampf(distance, 4.0, 11.0), 4.0, 11.0, 1.35, 0.80)
		"shotgun":
			return remap(clampf(distance, 4.5, 10.0), 4.5, 10.0, 1.0, 0.40)
	return 1.0


func _spawn_spark(pos: Vector3, normal: Vector3, color: Color, count: int, speed_mult: float = 1.0) -> void:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = count
	burst.lifetime = 0.24
	burst.direction = Vector3(normal.x, 0.45, normal.z).normalized()
	burst.spread = 52.0
	burst.initial_velocity_min = 3.2 * speed_mult
	burst.initial_velocity_max = 8.0 * speed_mult
	burst.gravity = Vector3(0.0, -14.0, 0.0)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.07, 0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	burst.mesh = mesh

	var parent_node := get_tree().current_scene
	if parent_node:
		parent_node.add_child(burst)
		burst.global_position = pos
		burst.emitting = true
		var timer := get_tree().create_timer(0.35)
		timer.timeout.connect(func():
			if is_instance_valid(burst):
				burst.queue_free()
		)
