extends Area3D

var damage: float = 135.0
var trigger_radius: float = 1.15
var blast_radius: float = 3.4

var _arm_timer: float = 0.35
var _triggered: bool = false
var _fuse_timer: float = 0.0
var _pulse_t: float = 0.0
var _was_armed: bool = false
var _place_anim_active: bool = false

@onready var trigger_shape: CollisionShape3D = $CollisionShape3D
@onready var mine_model: Node3D = $MineModel
@onready var pulse_ring: MeshInstance3D = $PulseRing
@onready var mine_light: OmniLight3D = $MineLight


func _ready() -> void:
	var stats := GameState.get_mine_stats()
	damage = float(stats["damage"])
	trigger_radius = float(stats["trigger_radius"])
	blast_radius = float(stats["blast_radius"])

	var sphere := SphereShape3D.new()
	sphere.radius = trigger_radius
	trigger_shape.shape = sphere
	mine_light.visible = false
	GameState.repair_all_defenses_requested.connect(_refresh_stats)
	GameState.defense_stats_changed.connect(_refresh_stats)


func play_place_anim() -> void:
	if not is_inside_tree():
		return
	_place_anim_active = true
	RigHelper.spawn_dust_burst(get_tree().current_scene, global_position + Vector3(0, 0.08, 0), Color(0.58, 0.54, 0.46), 8, 3.2, 0.28, 0.08)
	mine_model.position.y = 0.42
	mine_model.scale = Vector3(0.75, 1.30, 0.75)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mine_model, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mine_model, "scale", Vector3(1.22, 0.76, 1.22), 0.14)
	tw.chain().tween_property(mine_model, "scale", Vector3.ONE, 0.10)
	tw.chain().tween_callback(func():
		_place_anim_active = false
	)


func _refresh_stats() -> void:
	var stats := GameState.get_mine_stats()
	damage = float(stats["damage"])
	blast_radius = float(stats["blast_radius"])


func receive_brute_smash(_dmg: float) -> void:
	_detonate()


func _physics_process(delta: float) -> void:
	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		return

	_pulse_t += delta
	if _arm_timer > 0.0:
		_arm_timer -= delta
		return

	if not _was_armed:
		_was_armed = true
		if not _place_anim_active and is_instance_valid(mine_model):
			var atw := create_tween()
			atw.tween_property(mine_model, "scale", Vector3(1.16, 1.16, 1.16), 0.07)
			atw.tween_property(mine_model, "scale", Vector3.ONE, 0.09)

	if is_instance_valid(pulse_ring):
		var s := 0.86 + 0.18 * sin(_pulse_t * 5.2)
		pulse_ring.scale = Vector3(s, 1.0, s)

	# Subtle pulsing armed indicator light
	if not _triggered:
		var pulse_wave := 0.5 + 0.5 * sin(_pulse_t * 4.2)
		mine_light.visible = pulse_wave > 0.25
		mine_light.light_energy = 0.25 + pulse_wave * 0.75

	if GameState.phase != GameState.Phase.PLAYING:
		return

	if _triggered:
		_fuse_timer -= delta
		var p := clampf(1.0 - (_fuse_timer / 0.12), 0.0, 1.0)
		mine_light.visible = int(_fuse_timer * 34.0) % 2 == 0
		mine_light.light_energy = 2.0
		if is_instance_valid(mine_model):
			mine_model.position.y = sin(p * PI * 0.5) * 0.24
			var pop_s := 1.0 + p * 0.28
			mine_model.scale = Vector3(pop_s, pop_s, pop_s)
		if _fuse_timer <= 0.0:
			_detonate()
		return

	for body in get_overlapping_bodies():
		if body.is_in_group("enemies"):
			_triggered = true
			_fuse_timer = 0.12
			mine_light.visible = true
			AudioManager.play_sfx("crate_spin", -4.0, 0.05)
			break


func _detonate() -> void:
	var center := Vector3(global_position.x, 0.2, global_position.z)
	PulpNoirTheme.spawn_explosion_popup(center)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var d := Vector2(enemy.global_position.x - center.x, enemy.global_position.z - center.z).length()
		if d <= blast_radius:
			var falloff := lerpf(1.0, 0.58, clampf(d / blast_radius, 0.0, 1.0))
			var dir: Vector3 = enemy.global_position - center
			dir.y = 0.0
			if dir.length_squared() < 0.01:
				dir = Vector3.FORWARD
			if enemy.has_method("take_hit"):
				enemy.take_hit(damage * falloff, dir.normalized(), 0.90, true)

	_spawn_blast_vfx(center)
	AudioManager.play_sfx("explosion", -2.0, 0.10)
	var main := get_tree().current_scene
	if main and main.has_method("add_camera_shake"):
		main.add_camera_shake(0.45)
	remove_from_group("defenses")
	queue_free()


func _spawn_blast_vfx(pos: Vector3) -> void:
	var root := get_tree().current_scene
	if root == null:
		return

	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.45, 0.12, 0.85)
	sm.material = mat
	orb.mesh = sm
	root.add_child(orb)
	orb.global_position = pos
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(orb, "scale", Vector3.ONE * (blast_radius * 1.25), 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free()
	)

	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.96
	burst.amount = 20
	burst.lifetime = 0.40
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 80.0
	burst.initial_velocity_min = 4.0
	burst.initial_velocity_max = 10.5
	burst.gravity = Vector3(0, -15.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.13, 0.13, 0.13)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.62, 0.18)
	bm.material = bmat
	burst.mesh = bm
	root.add_child(burst)
	burst.global_position = pos
	burst.emitting = true
	root.get_tree().create_timer(0.55).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)
