extends Node3D

signal radio_line_changed(speaker: String, text: String, emotion: String, duration: float)
signal intro_finished

const HELI_SCENE := preload("res://assets/models/tactical_helicopter.glb")
const RADIO_PITCH_SCALE := 1.06

var _total_duration := 13.8
var _hover_end := 2.2
var _drop_start := 3.6
var _drop_end := 10.2
var _cam_blend_start := 11.2
var _cam_blend_end := 13.5

var _heli_root: Node3D
var _main_rotor: Node3D
var _tail_rotor: Node3D
var _rope_mesh: MeshInstance3D
var _wash_particles: CPUParticles3D
var _spotlight: SpotLight3D

var _active := false
var _elapsed := 0.0
var _spawn_pos := Vector3.ZERO
var _player_ref: CharacterBody3D = null
var _camera_rig: Node3D = null
var _camera: Camera3D = null
var _gameplay_cam_offset := Vector3(0.0, 12.2, 10.7)

var _touched_down := false
var _rope_detached := false
var _dialogue_lines: Array = []
var _next_line_idx := 0
var _line_times: Array[float] = []

var _heli_hover_pos := Vector3.ZERO
var _heli_start_pos := Vector3.ZERO
var _heli_exit_pos := Vector3.ZERO


func start_intro(
	spawn_pos: Vector3,
	player: CharacterBody3D,
	cam_rig: Node3D,
	cam: Camera3D,
	cam_offset: Vector3,
	map_info: Dictionary
) -> void:
	_cleanup_visuals()
	_spawn_pos = spawn_pos
	_player_ref = player
	_camera_rig = cam_rig
	_camera = cam
	_gameplay_cam_offset = cam_offset
	_elapsed = 0.0
	_touched_down = false
	_rope_detached = false
	_next_line_idx = 0
	_dialogue_lines = map_info.get("intro_lines", [])

	# Compute exact radio schedule from voice clip durations so lines never clip each other
	_line_times.clear()
	var cursor := 0.25
	var durs: Array[float] = []
	for i in range(_dialogue_lines.size()):
		var entry: Dictionary = _dialogue_lines[i]
		var vpath := String(entry.get("voice", ""))
		var d := AudioManager.get_voice_duration(vpath, RADIO_PITCH_SCALE)
		_line_times.append(cursor)
		durs.append(d)
		cursor += d + 0.35

	var line0_end := (_line_times[0] + durs[0]) if durs.size() > 0 else 3.2
	var line2_start := _line_times[2] if _line_times.size() > 2 else maxf(6.2, cursor - 2.6)
	_hover_end = minf(2.1, line0_end * 0.55)
	_drop_start = maxf(_hover_end + 0.35, line0_end - 0.85)
	_drop_end = maxf(_drop_start + 3.2, line2_start - 0.15)
	_cam_blend_start = _drop_end + 0.45
	_total_duration = maxf(6.8, cursor + 0.45)
	_cam_blend_end = _total_duration - 0.15

	_heli_hover_pos = _spawn_pos + Vector3(0.0, 8.8, 0.0)
	_heli_start_pos = _spawn_pos + Vector3(-16.0, 11.2, -10.5)
	_heli_exit_pos = _spawn_pos + Vector3(24.0, 14.5, -18.0)

	_build_heli_rig(String(map_info.get("id", "ruined_intersection")))

	if is_instance_valid(_player_ref):
		_player_ref.global_position = _spawn_pos + Vector3(0.0, 7.6, 0.0)
		_player_ref.visible = false
		_player_ref.set_physics_process(false)

	_active = true
	visible = true
	AudioManager.start_heli_loop(-11.0)
	_update_visuals(0.0)


func skip_intro() -> void:
	if not _active:
		return
	_finish_intro()


func is_active() -> bool:
	return _active


func _build_heli_rig(map_id: String) -> void:
	_heli_root = Node3D.new()
	_heli_root.name = "TacticalHelicopter"
	add_child(_heli_root)

	var inst := HELI_SCENE.instantiate() as Node3D
	inst.scale = Vector3(1.18, 1.18, 1.18)
	_heli_root.add_child(inst)

	_main_rotor = inst.find_child("MainRotor", true, false) as Node3D
	_tail_rotor = inst.find_child("TailRotor", true, false) as Node3D

	# Searchlight cone from helicopter nose/belly
	_spotlight = SpotLight3D.new()
	_spotlight.position = Vector3(0.0, -0.8, -1.2)
	_spotlight.rotation_degrees = Vector3(-76.0, 0.0, 0.0)
	_spotlight.light_color = Color(0.92, 0.96, 1.0) if map_id == "frostbite_plaza" else Color(1.0, 0.92, 0.76)
	_spotlight.light_energy = 1.4
	_spotlight.spot_range = 16.0
	_spotlight.spot_angle = 28.0
	_heli_root.add_child(_spotlight)

	# Tactical fast-rope mesh (khaki braided nylon for high visibility)
	_rope_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.052
	cyl.bottom_radius = 0.052
	cyl.height = 1.0
	cyl.radial_segments = 8
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.62, 0.54, 0.38)
	rmat.roughness = 0.88
	cyl.material = rmat
	_rope_mesh.mesh = cyl
	_rope_mesh.visible = false
	add_child(_rope_mesh)

	# Rotor-wash dust / snow ring on the ground
	_wash_particles = CPUParticles3D.new()
	_wash_particles.position = _spawn_pos + Vector3(0.0, 0.18, 0.0)
	_wash_particles.amount = 36
	_wash_particles.lifetime = 0.65
	_wash_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_wash_particles.emission_ring_radius = 2.6
	_wash_particles.emission_ring_inner_radius = 0.6
	_wash_particles.emission_ring_height = 0.2
	_wash_particles.direction = Vector3(0.0, 0.35, 0.0)
	_wash_particles.spread = 85.0
	_wash_particles.initial_velocity_min = 3.2
	_wash_particles.initial_velocity_max = 5.8
	_wash_particles.gravity = Vector3(0.0, -3.5, 0.0)
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.16, 0.16, 0.16)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(0.84, 0.90, 0.96, 0.65) if map_id == "frostbite_plaza" else Color(0.58, 0.54, 0.46, 0.58)
	pmesh.material = pmat
	_wash_particles.mesh = pmesh
	_wash_particles.emitting = true
	add_child(_wash_particles)


func _set_player_foot_ring_visible(show_ring: bool) -> void:
	if is_instance_valid(_player_ref) and _player_ref.has_node("FootRing"):
		(_player_ref.get_node("FootRing") as Node3D).visible = show_ring


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta

	# Trigger timed voiced radio lines
	while _next_line_idx < _dialogue_lines.size() and _next_line_idx < _line_times.size():
		if _elapsed >= float(_line_times[_next_line_idx]):
			var entry: Dictionary = _dialogue_lines[_next_line_idx]
			var speaker := String(entry.get("speaker", "OVERWATCH"))
			var text := String(entry.get("text", ""))
			var vpath := String(entry.get("voice", ""))
			var emotion := String(entry.get("emotion", "tactical"))
			var dur := AudioManager.play_voice_line(vpath, {
				"mode": "radio",
				"emotion": emotion,
				"volume_db": 1.6,
				"pitch_scale": RADIO_PITCH_SCALE,
				"ptt": true,
				"squelch": true,
			})
			radio_line_changed.emit(speaker, text, emotion, dur)
			_next_line_idx += 1
		else:
			break

	_update_visuals(delta)

	if _elapsed >= _total_duration:
		_finish_intro()


func _update_visuals(delta: float) -> void:
	# Spin rotors rapidly
	if is_instance_valid(_main_rotor):
		_main_rotor.rotation.y += delta * 34.0
	if is_instance_valid(_tail_rotor):
		_tail_rotor.rotation.x += delta * 42.0

	var hover_bob := sin(_elapsed * 3.8) * 0.18
	var hover_roll := sin(_elapsed * 2.3) * 0.045

	# Helicopter flight path: approach -> hover -> climb out
	if is_instance_valid(_heli_root):
		if _elapsed < _hover_end:
			var t := clampf(_elapsed / maxf(0.01, _hover_end), 0.0, 1.0)
			var ease_t := 1.0 - pow(1.0 - t, 3.0)
			_heli_root.global_position = _heli_start_pos.lerp(_heli_hover_pos, ease_t) + Vector3(0.0, hover_bob, 0.0)
			_heli_root.rotation = Vector3(lerpf(-0.18, 0.06, ease_t), lerpf(-0.95, -0.45, ease_t), lerpf(-0.22, hover_roll, ease_t))
		elif _elapsed < _drop_end + 0.35:
			_heli_root.global_position = _heli_hover_pos + Vector3(0.0, hover_bob, 0.0)
			_heli_root.rotation = Vector3(0.04 + sin(_elapsed * 1.9) * 0.025, -0.45, hover_roll)
		else:
			var exit_span := maxf(0.2, _total_duration - (_drop_end + 0.35))
			var t_out := clampf((_elapsed - (_drop_end + 0.35)) / exit_span, 0.0, 1.0)
			var ease_out := t_out * t_out * (2.2 - 1.2 * t_out)
			_heli_root.global_position = _heli_hover_pos.lerp(_heli_exit_pos, ease_out)
			_heli_root.rotation = Vector3(lerpf(0.04, -0.32, clampf(t_out * 2.0, 0.0, 1.0)), lerpf(-0.45, -0.82, t_out), lerpf(hover_roll, -0.24, t_out))
			AudioManager.set_heli_loop_volume(lerpf(-11.0, -28.0, t_out))
			if is_instance_valid(_wash_particles) and t_out > 0.25:
				_wash_particles.emitting = false

	# Rope & Player fast-rope descent
	var heli_winch_world := _heli_root.global_position + Vector3(0.0, -0.95, 0.0) if is_instance_valid(_heli_root) else _heli_hover_pos
	if _elapsed >= _drop_start and _elapsed <= _drop_end:
		var dt := clampf((_elapsed - _drop_start) / maxf(0.01, _drop_end - _drop_start), 0.0, 1.0)
		var smooth_dt := dt * dt * (3.0 - 2.0 * dt)
		var rope_len := maxf(0.2, heli_winch_world.y - _spawn_pos.y)
		if is_instance_valid(_rope_mesh):
			_rope_mesh.visible = true
			_rope_mesh.scale = Vector3(1.0, rope_len, 1.0)
			_rope_mesh.global_position = Vector3(_spawn_pos.x, _spawn_pos.y + rope_len * 0.5, _spawn_pos.z)
		if is_instance_valid(_player_ref):
			_player_ref.visible = true
			_set_player_foot_ring_visible(false)
			var sway := sin(_elapsed * 5.2) * (1.0 - smooth_dt) * 0.14
			var py := lerpf(heli_winch_world.y - 0.85, _spawn_pos.y, smooth_dt)
			_player_ref.global_position = Vector3(_spawn_pos.x + sway, py, _spawn_pos.z)
			if _player_ref.has_node("ModelRoot"):
				var mr := _player_ref.get_node("ModelRoot") as Node3D
				mr.rotation.x = lerpf(0.16, 0.0, smooth_dt)
				mr.rotation.y = lerpf(2.65, 3.14, smooth_dt)
	elif _elapsed > _drop_end:
		if not _touched_down:
			_touched_down = true
			if is_instance_valid(_player_ref):
				_player_ref.visible = true
				_set_player_foot_ring_visible(true)
				_player_ref.global_position = _spawn_pos
				if _player_ref.has_node("ModelRoot"):
					(_player_ref.get_node("ModelRoot") as Node3D).rotation = Vector3.ZERO
			AudioManager.play_sfx("roll", -4.0, 0.05)
			RigHelper.spawn_dust_burst(get_parent(), _spawn_pos + Vector3(0.0, 0.15, 0.0), Color(0.68, 0.66, 0.60), 14, 4.4, 0.38, 0.13)
		# Retract rope up into chopper
		if is_instance_valid(_rope_mesh):
			var retract_t := clampf((_elapsed - _drop_end) / 0.45, 0.0, 1.0)
			if retract_t >= 1.0:
				_rope_mesh.visible = false
				_rope_detached = true
			else:
				var rem_len := maxf(0.15, (heli_winch_world.y - _spawn_pos.y) * (1.0 - retract_t))
				_rope_mesh.visible = true
				_rope_mesh.scale = Vector3(1.0, rem_len, 1.0)
				_rope_mesh.global_position = Vector3(heli_winch_world.x, heli_winch_world.y - rem_len * 0.5, heli_winch_world.z)

	# Cinematic camera -> smooth blend to top-down gameplay camera
	if is_instance_valid(_camera_rig) and is_instance_valid(_camera):
		var cin_pos := _spawn_pos + Vector3(8.8, 6.6, 14.2)
		var cin_look := _spawn_pos + Vector3(0.0, 5.4, 0.0)
		if _elapsed >= _drop_start:
			var track_t := clampf((_elapsed - _drop_start) / maxf(0.01, _drop_end - _drop_start), 0.0, 1.0)
			var ease_track := track_t * track_t * (3.0 - 2.0 * track_t)
			cin_pos = (_spawn_pos + Vector3(8.8, 6.6, 14.2)).lerp(_spawn_pos + Vector3(6.8, 8.2, 13.8), ease_track)
			cin_look = (_spawn_pos + Vector3(0.0, 5.4, 0.0)).lerp(_spawn_pos + Vector3(0.0, 3.6, 0.0), ease_track)

		var game_pos := _spawn_pos + _gameplay_cam_offset
		var game_look := _spawn_pos + Vector3(0.0, 0.6, 0.0)

		if _elapsed < _cam_blend_start:
			_camera_rig.global_position = cin_pos
			_camera.look_at(cin_look, Vector3.UP)
		else:
			var bt := clampf((_elapsed - _cam_blend_start) / maxf(0.01, _cam_blend_end - _cam_blend_start), 0.0, 1.0)
			var smooth_bt := bt * bt * (3.0 - 2.0 * bt)
			_camera_rig.global_position = cin_pos.lerp(game_pos, smooth_bt)
			_camera.look_at(cin_look.lerp(game_look, smooth_bt), Vector3.UP)


func _finish_intro() -> void:
	_active = false
	AudioManager.stop_heli_loop()
	AudioManager.stop_voice(false)
	if is_instance_valid(_player_ref):
		_player_ref.visible = true
		_set_player_foot_ring_visible(true)
		_player_ref.global_position = _spawn_pos
		if _player_ref.has_node("ModelRoot"):
			(_player_ref.get_node("ModelRoot") as Node3D).rotation = Vector3.ZERO
		_player_ref.set_physics_process(true)
	if is_instance_valid(_camera_rig) and is_instance_valid(_camera):
		_camera_rig.global_position = _spawn_pos + _gameplay_cam_offset
		_camera.look_at(_spawn_pos + Vector3(0.0, 0.6, 0.0), Vector3.UP)
	_cleanup_visuals()
	visible = false
	intro_finished.emit()


func _cleanup_visuals() -> void:
	for c in get_children():
		c.queue_free()
	_heli_root = null
	_main_rotor = null
	_tail_rotor = null
	_rope_mesh = null
	_wash_particles = null
	_spotlight = null
