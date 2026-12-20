class_name BodyMicroAnim
extends SkeletonModifier3D

# Smooth, non-repetitive, spring-physics-driven body micro-animations for both male and female rigs.
# Runs as a SkeletonModifier3D right after AnimationPlayer so it layers seamlessly on top of idle/walk/sprint.

const FEMALE_JIGGLE_SHADER := preload("res://shaders/female_jiggle.gdshader")

var is_female: bool = false

# Live motion telemetry fed from Player (or CharacterPreview3D)
var _speed_norm: float = 0.0       # 0 = idle, ~0.6 = walk, 1.0 = sprint
var _is_sprinting: bool = false
var _is_airborne: bool = false
var _jump_vel_y: float = 0.0
var _yaw_rate: float = 0.0
var _step_phase: float = 0.0
var _local_vel: Vector3 = Vector3.ZERO
var _prev_local_vel: Vector3 = Vector3.ZERO

# Non-repeating multi-frequency organic clock
var _t: float = 0.0

# 2nd-order spring-damper states (position + velocity)
var _torso_pitch: float = 0.0
var _torso_pitch_v: float = 0.0
var _turn_twist: float = 0.0
var _turn_twist_v: float = 0.0
var _land_compress: float = 0.0
var _land_compress_v: float = 0.0

# Female secondary soft-tissue 3D spring states (in Skeleton3D local space: +X front, +Y up, +Z right)
var _chest_pos: Vector3 = Vector3.ZERO
var _chest_vel: Vector3 = Vector3.ZERO
var _hip_pos: Vector3 = Vector3.ZERO
var _hip_vel: Vector3 = Vector3.ZERO
var _hair_pos: Vector3 = Vector3.ZERO
var _hair_vel: Vector3 = Vector3.ZERO
var _prev_step_sin: float = 0.0

# Cached bone indices
var _b_pelvis: int = -1
var _b_waist: int = -1
var _b_spine1: int = -1
var _b_spine2: int = -1
var _b_neck: int = -1
var _b_head: int = -1
var _b_clav_l: int = -1
var _b_clav_r: int = -1
var _b_thigh_l: int = -1
var _b_thigh_r: int = -1
var _b_calf_l: int = -1
var _b_calf_r: int = -1
var _bones_cached: bool = false

var _jiggle_mat: ShaderMaterial = null


func setup(female: bool, model_root: Node3D) -> void:
	is_female = female
	_bones_cached = false
	_t = randf() * 17.0 # Desync initial phase so nothing feels canned
	if is_female and is_instance_valid(model_root):
		_apply_female_jiggle_shader(model_root)


func _apply_female_jiggle_shader(model_root: Node3D) -> void:
	var mis := model_root.find_children("*", "MeshInstance3D", true, false)
	for n in mis:
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var orig := mi.mesh.surface_get_material(0)
		if orig is StandardMaterial3D:
			var std := orig as StandardMaterial3D
			if std.albedo_texture == null:
				continue
			var sm := ShaderMaterial.new()
			sm.shader = FEMALE_JIGGLE_SHADER
			sm.set_shader_parameter("albedo_tex", std.albedo_texture)
			if std.normal_texture:
				sm.set_shader_parameter("normal_tex", std.normal_texture)
			if std.roughness_texture:
				sm.set_shader_parameter("roughness_tex", std.roughness_texture)
			if std.metallic_texture:
				sm.set_shader_parameter("metallic_tex", std.metallic_texture)
			# Preserve Pulp Comic-Noir outline pass if present
			if std.next_pass:
				sm.next_pass = std.next_pass
			mi.set_surface_override_material(0, sm)
			_jiggle_mat = sm
			break


func set_motion_state(
	local_vel: Vector3,
	speed_norm: float,
	sprinting: bool,
	airborne: bool,
	jump_vel_y: float,
	yaw_rate: float,
	step_phase: float
) -> void:
	_local_vel = local_vel
	_speed_norm = clampf(speed_norm, 0.0, 1.4)
	_is_sprinting = sprinting
	_is_airborne = airborne
	_jump_vel_y = jump_vel_y
	_yaw_rate = clampf(yaw_rate, -12.0, 12.0)
	_step_phase = step_phase


func add_impulse(vertical_strength: float, lateral_strength: float = 0.0, forward_strength: float = 0.0) -> void:
	# Inject physical impulse on jump takeoff, landing touchdown, sword slash, or hit stagger
	_land_compress_v += vertical_strength * 2.2
	_torso_pitch_v += forward_strength * 2.4
	if is_female:
		# Skeleton local space: +X is forward, +Y is up, +Z is right
		_chest_vel += Vector3(forward_strength * 0.14, vertical_strength * 0.22, lateral_strength * 0.14)
		_hip_vel += Vector3(-forward_strength * 0.10, vertical_strength * 0.19, lateral_strength * 0.12)
		_hair_vel += Vector3(-forward_strength * 0.16, vertical_strength * 0.16, -lateral_strength * 0.18)


func _cache_bones(skel: Skeleton3D) -> void:
	_b_pelvis = skel.find_bone("Pelvis")
	_b_waist = skel.find_bone("Waist")
	_b_spine1 = skel.find_bone("Spine01")
	_b_spine2 = skel.find_bone("Spine02")
	_b_neck = skel.find_bone("NeckTwist01")
	_b_head = skel.find_bone("Head")
	_b_clav_l = skel.find_bone("L_Clavicle")
	_b_clav_r = skel.find_bone("R_Clavicle")
	_b_thigh_l = skel.find_bone("L_Thigh")
	_b_thigh_r = skel.find_bone("R_Thigh")
	_b_calf_l = skel.find_bone("L_Calf")
	_b_calf_r = skel.find_bone("R_Calf")
	_bones_cached = true


func _process_modification() -> void:
	var skel := get_skeleton()
	if skel == null:
		return
	if not _bones_cached:
		_cache_bones(skel)

	var dt := clampf(get_process_delta_time(), 0.001, 0.05)
	_t += dt

	# Compute smooth local acceleration
	var accel := (_local_vel - _prev_local_vel) / dt
	_prev_local_vel = _local_vel
	accel = accel.limit_length(35.0)

	# 1. Non-repeating organic breathing & idle alertness (irrational frequency ratios)
	var breath := sin(_t * 1.73) * 0.62 + sin(_t * 0.67 + 1.1) * 0.26 + sin(_t * 2.91 + 0.4) * 0.12
	var idle_weight := 1.0 - clampf(_speed_norm * 1.6, 0.0, 1.0)
	var micro_look_y := (sin(_t * 0.53) * 0.55 + sin(_t * 0.89 + 2.1) * 0.45) * 0.075 * idle_weight
	var micro_look_x := (sin(_t * 0.41 + 0.7) * 0.6 + cos(_t * 0.77) * 0.4) * 0.032 * idle_weight

	# 2. Spring-damper for torso acceleration/braking & landing compression
	var target_pitch := clampf(-accel.z * 0.0045, -0.10, 0.10)
	if _is_airborne:
		target_pitch += clampf(_jump_vel_y * 0.015, -0.10, 0.14)
	_torso_pitch_v += ((target_pitch - _torso_pitch) * 65.0 - _torso_pitch_v * 10.5) * dt
	_torso_pitch = clampf(_torso_pitch + _torso_pitch_v * dt, -0.22, 0.22)

	var target_twist := clampf(_yaw_rate * 0.032, -0.20, 0.20)
	_turn_twist_v += ((target_twist - _turn_twist) * 85.0 - _turn_twist_v * 12.0) * dt
	_turn_twist = clampf(_turn_twist + _turn_twist_v * dt, -0.26, 0.26)

	_land_compress_v += ((0.0 - _land_compress) * 90.0 - _land_compress_v * 11.5) * dt
	_land_compress = clampf(_land_compress + _land_compress_v * dt, -0.22, 0.25)

	# Apply additive micro-rotations on Skeleton3D bones (remember Tripo local axes: +X forward, +Y up, +Z right)
	# Pitch forward/back = rotation around Z; Yaw left/right = rotation around Y; Roll/tilt = rotation around X
	var breath_pitch := breath * (0.022 if idle_weight > 0.3 else 0.014)
	_add_bone_rot(skel, _b_spine1, Vector3(0.0, _turn_twist * 0.25, -(_torso_pitch * 0.55 + _land_compress * 0.45)))
	_add_bone_rot(skel, _b_spine2, Vector3(0.0, _turn_twist * 0.35, -(_torso_pitch * 0.45 - breath_pitch)))
	_add_bone_rot(skel, _b_neck, Vector3(0.0, _turn_twist * 0.45 + micro_look_y * 0.45, micro_look_x * 0.4))
	_add_bone_rot(skel, _b_head, Vector3(0.0, _turn_twist * 0.55 + micro_look_y * 0.55, micro_look_x * 0.6))
	_add_bone_rot(skel, _b_clav_l, Vector3(breath * 0.022, 0.0, 0.0))
	_add_bone_rot(skel, _b_clav_r, Vector3(-breath * 0.022, 0.0, 0.0))

	# Airborne jump leg poise (subtle athletic knee tuck on ascent, relaxed extension on descent)
	if _is_airborne:
		var tuck := clampf((_jump_vel_y + 2.0) / 10.0, 0.0, 1.0)
		_add_bone_rot(skel, _b_thigh_l, Vector3(0.0, 0.0, tuck * 0.34))
		_add_bone_rot(skel, _b_thigh_r, Vector3(0.0, 0.0, tuck * 0.22))
		_add_bone_rot(skel, _b_calf_l, Vector3(0.0, 0.0, -tuck * 0.42))
		_add_bone_rot(skel, _b_calf_r, Vector3(0.0, 0.0, -tuck * 0.28))

	# 3. Female-specific smooth hip-sway & 2nd-order secondary spring physics
	if is_female:
		var step_s := sin(_step_phase)
		var step_c := cos(_step_phase)
		var move_w := clampf(_speed_norm, 0.0, 1.15) * (0.0 if _is_airborne else 1.0)

		# Smooth feminine hip-drop & upper-torso counter-balance while walking/running
		var hip_roll := step_s * (0.068 if not _is_sprinting else 0.052) * move_w
		var hip_yaw := step_c * (0.055 if not _is_sprinting else 0.045) * move_w
		_add_bone_rot(skel, _b_pelvis, Vector3(hip_roll, hip_yaw, 0.0))
		_add_bone_rot(skel, _b_waist, Vector3(-hip_roll * 0.65, -hip_yaw * 0.55, 0.0))

		# Detect footstep strike (zero-crossing of sin(_step_phase)) for natural soft vertical bounce impulse
		if not _is_airborne and move_w > 0.15:
			if (_prev_step_sin <= 0.0 and step_s > 0.0) or (_prev_step_sin >= 0.0 and step_s < 0.0):
				var step_imp := (0.052 if _is_sprinting else 0.028) * move_w
				var side_imp := (0.018 if step_s > 0.0 else -0.018) * move_w
				_chest_vel.y -= step_imp
				_chest_vel.z += side_imp
				_hip_vel.y -= step_imp * 0.85
				_hip_vel.z -= side_imp * 1.15
				_hair_vel.y -= step_imp * 0.70
		_prev_step_sin = step_s

		# Continuous physical inertia forces (acceleration, turning centrifugal lag, gravity/airborne float)
		var air_y_force := clampf(-_jump_vel_y * 0.018, -0.14, 0.14) if _is_airborne else 0.0
		var lat_inertia := clampf(-_yaw_rate * 0.008 - accel.x * 0.0014, -0.09, 0.09)
		var fwd_inertia := clampf(accel.z * 0.0012, -0.08, 0.08)

		# Chest spring (stiffness=115, damping=9.2 -> silky responsive 1.5-oscillation settle)
		var chest_target := Vector3(fwd_inertia, air_y_force + breath * 0.0022, lat_inertia)
		_chest_vel += ((chest_target - _chest_pos) * 115.0 - _chest_vel * 9.2) * dt
		_chest_pos = (_chest_pos + _chest_vel * dt).clamp(Vector3(-0.014, -0.018, -0.014), Vector3(0.014, 0.018, 0.014))

		# Hip/glute spring (stiffness=135, damping=10.5 -> firmer, realistic soft settle)
		var hip_target := Vector3(-fwd_inertia * 0.7, air_y_force * 0.8, -lat_inertia * 0.8 + hip_roll * 0.06)
		_hip_vel += ((hip_target - _hip_pos) * 135.0 - _hip_vel * 10.5) * dt
		_hip_pos = (_hip_pos + _hip_vel * dt).clamp(Vector3(-0.012, -0.015, -0.014), Vector3(0.012, 0.015, 0.014))

		# Hair-tip spring (stiffness=82, damping=7.4 -> soft airy follow-through)
		var hair_target := Vector3(-fwd_inertia * 1.2 - move_w * 0.008, air_y_force * 1.1, -lat_inertia * 1.3)
		_hair_vel += ((hair_target - _hair_pos) * 82.0 - _hair_vel * 7.4) * dt
		_hair_pos = (_hair_pos + _hair_vel * dt).clamp(Vector3(-0.022, -0.020, -0.022), Vector3(0.022, 0.020, 0.022))

		if is_instance_valid(_jiggle_mat):
			_jiggle_mat.set_shader_parameter("chest_spring", _chest_pos)
			_jiggle_mat.set_shader_parameter("hip_spring", _hip_pos)
			_jiggle_mat.set_shader_parameter("hair_spring", _hair_pos)
			_jiggle_mat.set_shader_parameter("chest_asym", step_s * move_w)
			_jiggle_mat.set_shader_parameter("breath_phase", breath)


func _add_bone_rot(skel: Skeleton3D, bone_idx: int, euler_delta: Vector3) -> void:
	if bone_idx == -1 or euler_delta.length_squared() < 0.0000001:
		return
	var cur := skel.get_bone_pose_rotation(bone_idx)
	var delta_q := Quaternion.from_euler(euler_delta)
	skel.set_bone_pose_rotation(bone_idx, (cur * delta_q).normalized())
