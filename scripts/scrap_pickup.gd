extends Area3D

@export var scrap_value: int = 12
@export var heal_value: float = 0.0
@export var ammo_value: int = 0

@onready var visual: Node3D = $Visual
@onready var ammo_visual: Node3D = $AmmoVisual

var _age: float = 0.0
var _player_ref: Node3D = null
var _pull_speed: float = 0.0
var _pop_t: float = 0.28


func setup(pos: Vector3, scrap_amt: int, heal_amt: float, player_node: Node3D, ammo_amt: int = 0) -> void:
	global_position = Vector3(pos.x, 0.0, pos.z)
	scrap_value = scrap_amt
	heal_value = heal_amt
	ammo_value = ammo_amt
	_player_ref = player_node
	_pop_t = 0.28
	_pull_speed = 0.0
	if is_inside_tree():
		_apply_visual_mode()


func _ready() -> void:
	_age = randf() * TAU
	_apply_visual_mode()


func _apply_visual_mode() -> void:
	var is_ammo_only := (ammo_value > 0 and scrap_value <= 0 and heal_value <= 0.0)
	if is_instance_valid(visual):
		visual.visible = not is_ammo_only
	if is_instance_valid(ammo_visual):
		ammo_visual.visible = is_ammo_only


func _physics_process(delta: float) -> void:
	_age += delta
	var pop_h := 0.0
	if _pop_t > 0.0:
		_pop_t = maxf(0.0, _pop_t - delta)
		var pt := 1.0 - (_pop_t / 0.28)
		pop_h = sin(pt * PI) * 0.42

	var magnet_lift := 0.0
	if is_instance_valid(_player_ref):
		var d := global_position.distance_to(_player_ref.global_position)
		if d < 3.8:
			var pull_dir := (_player_ref.global_position - global_position)
			pull_dir.y = 0.0
			var closeness := clampf(1.0 - (d / 3.8), 0.0, 1.0)
			_pull_speed = lerpf(_pull_speed, 7.5 + closeness * 11.5, minf(1.0, delta * 10.0))
			if pull_dir.length_squared() > 0.001:
				global_position += pull_dir.normalized() * _pull_speed * delta
			magnet_lift = closeness * 0.35
			var active_node := ammo_visual if (is_instance_valid(ammo_visual) and ammo_visual.visible) else visual
			if is_instance_valid(active_node):
				active_node.rotation.z = lerpf(active_node.rotation.z, 0.22 * closeness, minf(1.0, delta * 12.0))
		else:
			_pull_speed = move_toward(_pull_speed, 0.0, delta * 18.0)

		if d < 1.15:
			_collect()
			return

	if is_instance_valid(visual) and visual.visible:
		visual.rotation.y += delta * 2.4
		visual.position.y = 0.16 + sin(_age * 3.8) * 0.08 + pop_h + magnet_lift
	if is_instance_valid(ammo_visual) and ammo_visual.visible:
		ammo_visual.rotation.y += delta * 2.6
		ammo_visual.position.y = 0.20 + sin(_age * 4.0) * 0.08 + pop_h + magnet_lift


func _collect() -> void:
	if scrap_value > 0:
		GameState.add_scrap(scrap_value)
	if heal_value > 0.0:
		GameState.heal_player(heal_value)
		GameState.emit_toast("+%d HP Medkit" % int(heal_value), Color(0.45, 0.90, 0.52))
	if ammo_value > 0:
		var gained := GameState.add_ammo(ammo_value)
		if gained > 0:
			GameState.emit_toast("+%d Ammo" % gained, Color(0.96, 0.80, 0.30))
	AudioManager.play_sfx("pickup", -5.0, 0.08)
	queue_free()
