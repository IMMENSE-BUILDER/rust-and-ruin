extends StaticBody3D

enum BarricadeType {
	WOOD,
	METAL,
}

@export var barricade_type: BarricadeType = BarricadeType.WOOD

var hp: float = 185.0
var max_hp: float = 185.0
var _brute_resist: float = 0.90
var _reflect_dmg: float = 0.0
var _flash_t: float = 0.0
var _shake_t: float = 0.0
var _shake_amp: float = 0.0
var _anim_t: float = 0.0
var _place_anim_active: bool = false

@onready var wood_model: Node3D = $WoodModel
@onready var metal_model: Node3D = $MetalModel
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var hp_bar_bg: MeshInstance3D = $HealthBarBG
@onready var hp_bar_fill: MeshInstance3D = $HealthBarBG/HealthBarFill


func _ready() -> void:
	_apply_type_setup(true)
	GameState.repair_all_defenses_requested.connect(repair_full)
	GameState.defense_stats_changed.connect(_refresh_stats)


func play_place_anim() -> void:
	if not is_inside_tree():
		return
	_place_anim_active = true
	var active := metal_model if barricade_type == BarricadeType.METAL else wood_model
	var dust_col := Color(0.55, 0.58, 0.62) if barricade_type == BarricadeType.METAL else Color(0.64, 0.52, 0.36)
	RigHelper.spawn_dust_burst(get_tree().current_scene, global_position + Vector3(0, 0.12, 0), dust_col, 12, 4.0, 0.32, 0.11)

	active.position.y = 0.45
	active.scale = Vector3(0.75, 1.28, 0.75)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(active, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(active, "scale", Vector3(1.14, 0.84, 1.14), 0.15)
	tw.chain().tween_property(active, "scale", Vector3(0.96, 1.05, 0.96), 0.08)
	tw.chain().tween_property(active, "scale", Vector3.ONE, 0.08)
	tw.chain().tween_callback(func():
		_place_anim_active = false
	)


func get_barricade_id() -> String:
	return "metal_barricade" if barricade_type == BarricadeType.METAL else "wood_barricade"


func setup(btype: BarricadeType) -> void:
	barricade_type = btype
	if is_inside_tree():
		_apply_type_setup(true)


func _apply_type_setup(reset_hp: bool) -> void:
	var is_metal := (barricade_type == BarricadeType.METAL)
	wood_model.visible = not is_metal
	metal_model.visible = is_metal

	var stats := GameState.get_barricade_stats("metal_barricade" if is_metal else "wood_barricade")
	max_hp = float(stats["max_hp"])
	_brute_resist = float(stats["brute_resist"])
	_reflect_dmg = float(stats["reflect_dmg"])
	if reset_hp:
		hp = max_hp

	var box := BoxShape3D.new()
	if is_metal:
		box.size = Vector3(2.35, 1.25, 0.72)
		hp_bar_bg.position.y = 1.55
	else:
		box.size = Vector3(2.20, 1.05, 0.65)
		hp_bar_bg.position.y = 1.35
	collider.shape = box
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


func _physics_process(delta: float) -> void:
	_anim_t += delta
	var active := metal_model if barricade_type == BarricadeType.METAL else wood_model

	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0 and not _place_anim_active:
			wood_model.scale = Vector3.ONE
			metal_model.scale = Vector3.ONE

	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)
		var decay := _shake_t / 0.20
		active.rotation.z = sin(_anim_t * 58.0) * _shake_amp * decay
		active.rotation.x = cos(_anim_t * 46.0) * (_shake_amp * 0.85) * decay
		active.position.x = sin(_anim_t * 64.0) * (_shake_amp * 0.45) * decay
		if _shake_t <= 0.0:
			active.rotation = Vector3.ZERO
			active.position.x = 0.0


func take_defense_damage(dmg: float, attacker: Node = null) -> void:
	hp -= dmg
	_update_hp_bar()
	_flash_t = 0.10
	_shake_t = 0.18
	_shake_amp = 0.08 if barricade_type == BarricadeType.WOOD else 0.05
	var active := metal_model if barricade_type == BarricadeType.METAL else wood_model
	if not _place_anim_active:
		active.scale = Vector3(1.06, 0.92, 1.06)

	if barricade_type == BarricadeType.METAL:
		AudioManager.play_sfx("shield_clang", -6.5, 0.10, 90)
		if _reflect_dmg > 0.0 and is_instance_valid(attacker) and attacker.has_method("take_hit"):
			attacker.take_hit(_reflect_dmg, (attacker.global_position - global_position).normalized(), 0.7)
	else:
		AudioManager.play_sfx("wood_hit", -5.5, 0.12, 90)

	if hp <= 0.0:
		_shatter()


func receive_brute_smash(dmg: float) -> void:
	var actual := dmg * _brute_resist
	hp -= actual
	_update_hp_bar()
	_flash_t = 0.14
	_shake_t = 0.24
	_shake_amp = 0.13
	var color := Color(0.55, 0.60, 0.65) if barricade_type == BarricadeType.METAL else Color(0.55, 0.38, 0.22)
	_spawn_debris(color, 10)
	AudioManager.play_sfx("shield_clang" if barricade_type == BarricadeType.METAL else "wood_hit", -3.5, 0.12, 80)
	if hp <= 0.0:
		var label := "Metal Barricade" if barricade_type == BarricadeType.METAL else "Wood Barricade"
		GameState.emit_toast("%s smashed by Brute!" % label, Color(0.95, 0.42, 0.24))
		_destroy_immediate()


func receive_crusher_charge(dmg: float) -> void:
	var charge_resist := 0.72 if barricade_type == BarricadeType.METAL else 1.0
	var actual := dmg * charge_resist
	hp -= actual
	_update_hp_bar()
	_flash_t = 0.16
	_shake_t = 0.26
	_shake_amp = 0.15
	var color := Color(0.55, 0.60, 0.65) if barricade_type == BarricadeType.METAL else Color(0.55, 0.38, 0.22)
	_spawn_debris(color, 16)
	AudioManager.play_sfx("shield_clang" if barricade_type == BarricadeType.METAL else "wood_hit", -2.5, 0.12, 80)
	if hp <= 0.0:
		var label := "Metal Barricade" if barricade_type == BarricadeType.METAL else "Wood Barricade"
		GameState.emit_toast("%s crushed by Siege Crusher!" % label, Color(0.98, 0.34, 0.20))
		_destroy_immediate()


func _destroy_immediate() -> void:
	remove_from_group("barricades")
	remove_from_group("defenses")
	collision_layer = 0
	if is_instance_valid(collider):
		collider.set_deferred("disabled", true)
	GameState.stats_changed.emit()
	queue_free()


func _shatter() -> void:
	var color := Color(0.55, 0.60, 0.65) if barricade_type == BarricadeType.METAL else Color(0.55, 0.38, 0.22)
	_spawn_debris(color, 14)
	_destroy_immediate()


func _update_hp_bar() -> void:
	if hp >= max_hp:
		hp_bar_bg.visible = false
		return
	hp_bar_bg.visible = true
	var r := clampf(hp / max_hp, 0.0, 1.0)
	hp_bar_fill.scale.x = maxf(0.01, r)
	hp_bar_fill.position.x = -(1.0 - r) * 0.52


func _spawn_debris(color: Color, count: int) -> void:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = count
	burst.lifetime = 0.36
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 70.0
	burst.initial_velocity_min = 3.0
	burst.initial_velocity_max = 7.0
	burst.gravity = Vector3(0, -14.0, 0)
	var m := BoxMesh.new()
	m.size = Vector3(0.14, 0.08, 0.22)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material = mat
	burst.mesh = m
	var root := get_tree().current_scene
	if root:
		root.add_child(burst)
		burst.global_position = global_position + Vector3(0, 0.55, 0)
		burst.emitting = true
		get_tree().create_timer(0.45).timeout.connect(func():
			if is_instance_valid(burst):
				burst.queue_free()
		)
