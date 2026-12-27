extends Node3D

var start_pos: Vector3 = Vector3.ZERO
var target_pos: Vector3 = Vector3.ZERO
var damage: float = 15.0
var puddle_dps: float = 8.5

var _flight_dur: float = 0.62
var _elapsed: float = 0.0
var _splashed: bool = false
var _puddle_life: float = 2.3
var _puddle_tick_timer: float = 0.45
var _direct_hit_defense_id: int = -1
var _player_ref: Node3D = null

@onready var glob_mesh: MeshInstance3D = $GlobMesh
@onready var puddle_mesh: MeshInstance3D = $PuddleMesh


func setup(origin: Vector3, dest: Vector3, dmg: float, player_node: Node3D) -> void:
	start_pos = origin
	target_pos = Vector3(dest.x, 0.14, dest.z)
	damage = dmg
	_player_ref = player_node
	global_position = origin


func _ready() -> void:
	puddle_mesh.visible = false


func _physics_process(delta: float) -> void:
	if GameState.phase != GameState.Phase.PLAYING:
		queue_free()
		return

	if not _splashed:
		_elapsed += delta
		var t := clampf(_elapsed / _flight_dur, 0.0, 1.0)
		var next_xz := start_pos.lerp(target_pos, t)
		var arc := sin(t * PI) * 2.1
		var next_pos := Vector3(next_xz.x, lerpf(start_pos.y, target_pos.y, t) + arc, next_xz.z)

		# Raycast against WorldCover (1) and Defenses (8) so Barricades/Turrets intercept Acid Spit
		var space := get_world_3d().direct_space_state
		if space and t > 0.10:
			var q := PhysicsRayQueryParameters3D.create(global_position, next_pos, 1 | 8)
			q.collide_with_areas = false
			q.collide_with_bodies = true
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var collider: Object = hit["collider"]
				var hit_pt: Vector3 = hit["position"]
				if collider and collider.has_method("take_defense_damage"):
					_direct_hit_defense_id = collider.get_instance_id()
					collider.take_defense_damage(damage * 1.45)
				_trigger_splash(Vector3(hit_pt.x, 0.04, hit_pt.z))
				return

		global_position = next_pos
		glob_mesh.rotation.y += delta * 9.0
		if t >= 1.0:
			_trigger_splash(Vector3(target_pos.x, 0.04, target_pos.z))
	else:
		_puddle_life -= delta
		_puddle_tick_timer -= delta
		if is_instance_valid(_player_ref):
			var d := Vector2(_player_ref.global_position.x - global_position.x, _player_ref.global_position.z - global_position.z).length()
			if d <= 1.25 and _player_ref.has_method("take_hit"):
				_player_ref.take_hit(puddle_dps * 0.45, false)

		if _puddle_tick_timer <= 0.0:
			_puddle_tick_timer = 0.45
			for def in get_tree().get_nodes_in_group("defenses"):
				if not is_instance_valid(def):
					continue
				if not (def.is_in_group("barricades") or def.is_in_group("turrets")):
					continue
				var dd := Vector2(def.global_position.x - global_position.x, def.global_position.z - global_position.z).length()
				if dd <= 1.45 and def.has_method("take_defense_damage"):
					def.take_defense_damage(puddle_dps * 0.55)

		if _puddle_life <= 0.45:
			puddle_mesh.scale = Vector3.ONE * maxf(0.05, _puddle_life / 0.45)
		if _puddle_life <= 0.0:
			queue_free()


func _trigger_splash(pos: Vector3) -> void:
	_splashed = true
	global_position = pos
	glob_mesh.visible = false
	puddle_mesh.visible = true
	puddle_mesh.scale = Vector3.ONE
	AudioManager.play_sfx("acid_spit", -7.0, 0.14, 120)

	if is_instance_valid(_player_ref):
		var d := Vector2(_player_ref.global_position.x - pos.x, _player_ref.global_position.z - pos.z).length()
		if d <= 1.35 and _player_ref.has_method("take_hit"):
			_player_ref.take_hit(damage)

	for def in get_tree().get_nodes_in_group("defenses"):
		if not is_instance_valid(def) or def.get_instance_id() == _direct_hit_defense_id:
			continue
		if not (def.is_in_group("barricades") or def.is_in_group("turrets")):
			continue
		var dd := Vector2(def.global_position.x - pos.x, def.global_position.z - pos.z).length()
		if dd <= 1.55 and def.has_method("take_defense_damage"):
			def.take_defense_damage(damage * 1.35)

	_spawn_acid_splat(pos)


func _spawn_acid_splat(pos: Vector3) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.amount = 10
	burst.lifetime = 0.28
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 70.0
	burst.initial_velocity_min = 2.0
	burst.initial_velocity_max = 5.0
	burst.gravity = Vector3(0, -12.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.09)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(0.38, 0.96, 0.22)
	bm.material = bmat
	burst.mesh = bm
	root.add_child(burst)
	burst.global_position = pos + Vector3(0, 0.2, 0)
	burst.emitting = true
	root.get_tree().create_timer(0.38).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)
