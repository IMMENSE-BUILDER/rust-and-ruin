class_name RigHelper
extends RefCounted

static var _dust_mesh_cache: Dictionary = {}
static var _dust_mat_cache: Dictionary = {}


static func setup_skeletal_mesh(model_root: Node3D, target_height: float = 1.76, is_female: bool = false) -> Dictionary:
	var result := {"is_skeletal": false, "skeleton": null, "anim_player": null, "clips": {}, "micro_anim": null}
	if not is_instance_valid(model_root):
		return result
	var skels := model_root.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return result
	var skel := skels[0] as Skeleton3D
	var anims := model_root.find_children("*", "AnimationPlayer", true, false)
	var ap: AnimationPlayer = anims[0] as AnimationPlayer if not anims.is_empty() else null

	# Tripo glTF exports stand +Y up with +X forward and normalized ~1.0m height.
	# Rotate Armature +90 deg Y (+X -> -Z forward) and scale uniformly to target_height.
	var arm := model_root.get_node_or_null("Armature") as Node3D
	if arm == null:
		arm = skel.get_parent() as Node3D
	if is_instance_valid(arm) and arm != model_root:
		var cur_h := 1.0
		var skel_meshes := model_root.find_children("*", "MeshInstance3D", true, false)
		for sm in skel_meshes:
			var mi := sm as MeshInstance3D
			if mi and mi.mesh:
				var mh := mi.get_aabb().size.y
				if mh > 0.25:
					cur_h = mh
					break
		var s := clampf(target_height / maxf(0.1, cur_h), 0.5, 3.0)
		arm.scale = Vector3(s, s, s)
		# Verify if L_Hand/R_Hand span Z (meaning +X forward) and rotate to -Z forward
		var rh := skel.find_bone("R_Hand")
		var lh := skel.find_bone("L_Hand")
		if rh != -1 and lh != -1:
			var rp := skel.get_bone_global_pose(rh).origin
			var lp := skel.get_bone_global_pose(lh).origin
			if absf(rp.z - lp.z) > absf(rp.x - lp.x):
				arm.rotation.y = PI * 0.5 if rp.z > lp.z else -PI * 0.5

	var clips := {}
	if is_instance_valid(ap):
		for anim_name in ap.get_animation_list():
			var lower := String(anim_name).to_lower()
			var anim := ap.get_animation(anim_name)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR
				_strip_horizontal_root_motion(anim, skel)
			if lower.contains("idle") and not clips.has("idle"):
				clips["idle"] = anim_name
			elif lower.contains("run") and not clips.has("run"):
				clips["run"] = anim_name
			elif lower.contains("shoot") and not clips.has("shoot"):
				clips["shoot"] = anim_name
			elif lower.contains("walk") and not clips.has("walk"):
				clips["walk"] = anim_name
		_build_locomotion_clips(ap, skel, clips)

	var micro := skel.get_node_or_null("BodyMicroAnim") as BodyMicroAnim
	if micro == null:
		micro = BodyMicroAnim.new()
		micro.name = "BodyMicroAnim"
		skel.add_child(micro)
	micro.setup(is_female, model_root)

	result["is_skeletal"] = true
	result["skeleton"] = skel
	result["anim_player"] = ap
	result["clips"] = clips
	result["micro_anim"] = micro
	return result


static func _locomotion_bone_weight(track_path: String, is_sprint: bool) -> float:
	var colon := track_path.rfind(":")
	var bname := track_path.substr(colon + 1) if colon != -1 else track_path
	# Lower body / legs drive stride length cleanly
	if bname.contains("Thigh") or bname.contains("Calf") or bname.contains("Foot") or bname.contains("Toe") or bname.contains("Knee") or bname == "Pelvis":
		return 0.94 if is_sprint else 0.56
	# Arms: calm natural swing when walking; controlled athletic drive (less flail) when sprinting
	if bname.contains("Clavicle") or bname.contains("Upperarm") or bname.contains("Forearm") or bname.contains("Elbow") or bname.contains("Hand") or bname.contains("Thumb") or bname.contains("Index") or bname.contains("Mid") or bname.contains("Ring") or bname.contains("Pinky"):
		return 0.60 if is_sprint else 0.25
	# Torso, spine, neck & head: upright & poised when walking; focused & steady when sprinting
	return 0.54 if is_sprint else 0.24


static func _make_blended_locomotion_anim(idle_anim: Animation, run_anim: Animation, is_sprint: bool) -> Animation:
	var out := run_anim.duplicate(true) as Animation
	out.loop_mode = Animation.LOOP_LINEAR

	# Map idle tracks by (path + type) for fast pose lookup
	var idle_rot_tracks: Dictionary = {}
	var idle_pos_tracks: Dictionary = {}
	for i in range(idle_anim.get_track_count()):
		var p := String(idle_anim.track_get_path(i))
		var t := idle_anim.track_get_type(i)
		if t == Animation.TYPE_ROTATION_3D:
			idle_rot_tracks[p] = i
		elif t == Animation.TYPE_POSITION_3D:
			idle_pos_tracks[p] = i

	for i in range(out.get_track_count()):
		var p := String(out.track_get_path(i))
		var t := out.track_get_type(i)
		var w := _locomotion_bone_weight(p, is_sprint)
		var kc := out.track_get_key_count(i)
		if t == Animation.TYPE_ROTATION_3D and idle_rot_tracks.has(p):
			var idle_idx := int(idle_rot_tracks[p])
			var q_idle: Quaternion = idle_anim.rotation_track_interpolate(idle_idx, 0.0).normalized()
			for k in range(kc):
				var q_run: Quaternion = (out.track_get_key_value(i, k) as Quaternion).normalized()
				if q_idle.dot(q_run) < 0.0:
					q_run = -q_run
				out.track_set_key_value(i, k, q_idle.slerp(q_run, w).normalized())
		elif t == Animation.TYPE_POSITION_3D and idle_pos_tracks.has(p):
			var idle_idx := int(idle_pos_tracks[p])
			var p_idle: Vector3 = idle_anim.position_track_interpolate(idle_idx, 0.0)
			var pos_w := 0.72 if is_sprint else 0.34
			for k in range(kc):
				var p_run: Vector3 = out.track_get_key_value(i, k) as Vector3
				out.track_set_key_value(i, k, p_idle.lerp(p_run, pos_w))

	return out


static func _build_locomotion_clips(ap: AnimationPlayer, _skel: Skeleton3D, clips: Dictionary) -> void:
	if not is_instance_valid(ap):
		return
	var idle_name := String(clips.get("idle", ""))
	var run_name := String(clips.get("run", ""))
	if idle_name == "" or run_name == "":
		return
	var idle_anim := ap.get_animation(idle_name)
	var run_anim := ap.get_animation(run_name)
	if idle_anim == null or run_anim == null:
		return

	var lib: AnimationLibrary = ap.get_animation_library("") if ap.has_animation_library("") else null
	if lib == null:
		lib = AnimationLibrary.new()
		ap.add_animation_library("", lib)

	if not lib.has_animation("walk_cycle"):
		var walk_anim := _make_blended_locomotion_anim(idle_anim, run_anim, false)
		lib.add_animation("walk_cycle", walk_anim)
	clips["walk"] = "walk_cycle"

	if not lib.has_animation("sprint_cycle"):
		var sprint_anim := _make_blended_locomotion_anim(idle_anim, run_anim, true)
		lib.add_animation("sprint_cycle", sprint_anim)
	clips["run"] = "sprint_cycle"


static func _strip_horizontal_root_motion(anim: Animation, skel: Skeleton3D) -> void:
	if anim == null or not is_instance_valid(skel):
		return
	if anim.has_meta("root_motion_stripped"):
		return
	var root_idx := skel.find_bone("BoneRoot")
	var hip_idx := skel.find_bone("Hip")
	var br_rest := skel.get_bone_rest(root_idx) if root_idx != -1 else Transform3D.IDENTITY
	var root_rot_track := -1
	var hip_pos_track := -1
	for i in range(anim.get_track_count()):
		var tpath := String(anim.track_get_path(i))
		var ttype := anim.track_get_type(i)
		if ttype == Animation.TYPE_ROTATION_3D and tpath.ends_with(":BoneRoot"):
			root_rot_track = i
		elif ttype == Animation.TYPE_POSITION_3D and (tpath.ends_with(":Hip") or tpath.ends_with(":BoneRoot")):
			hip_pos_track = i
	if hip_pos_track == -1:
		anim.set_meta("root_motion_stripped", true)
		return
	var target_is_hip := String(anim.track_get_path(hip_pos_track)).ends_with(":Hip")
	var hip_rest_y := skel.get_bone_rest(hip_idx).origin.y if hip_idx != -1 else 0.0
	var kc := anim.track_get_key_count(hip_pos_track)
	for k in range(kc):
		var t := anim.track_get_key_time(hip_pos_track, k)
		var p_local := anim.track_get_key_value(hip_pos_track, k) as Vector3
		if target_is_hip and root_idx != -1:
			var q_root := br_rest.basis.get_rotation_quaternion()
			if root_rot_track != -1:
				q_root = anim.rotation_track_interpolate(root_rot_track, t)
			var p_skel := br_rest.origin + q_root * p_local
			var locked_y := maxf(br_rest.origin.y * 0.78, p_skel.y)
			var p_skel_locked := Vector3(0.0, locked_y, 0.0)
			var p_fixed := q_root.inverse() * (p_skel_locked - br_rest.origin)
			anim.track_set_key_value(hip_pos_track, k, p_fixed)
		else:
			anim.track_set_key_value(hip_pos_track, k, Vector3(0.0, maxf(hip_rest_y * 0.78, p_local.y), 0.0))
	anim.set_meta("root_motion_stripped", true)


static func play_skeletal_anim(rig: Dictionary, clip_key: String, blend: float = 0.14, speed: float = 1.0) -> void:
	if not bool(rig.get("is_skeletal", false)):
		return
	var ap := rig.get("anim_player", null) as AnimationPlayer
	if not is_instance_valid(ap):
		return
	var clips: Dictionary = rig.get("clips", {})
	var anim_name := String(clips.get(clip_key, clips.get("idle", "")))
	if anim_name == "":
		return
	if ap.current_animation != anim_name or not ap.is_playing():
		ap.play(anim_name, blend, 1.0, speed < 0.0)
	ap.speed_scale = speed


static func snapshot_transforms(root: Node3D) -> Dictionary:
	var xforms: Dictionary = {}
	_collect_xforms_recursive(root, Transform3D.IDENTITY, xforms)
	return xforms


static func _collect_xforms_recursive(node: Node, parent_xform: Transform3D, xforms: Dictionary) -> void:
	for child in node.get_children():
		if child is Node3D:
			var c3 := child as Node3D
			var mx := parent_xform * c3.transform
			xforms[c3] = mx
			_collect_xforms_recursive(c3, mx, xforms)


static func create_pivot(
	model_root: Node3D,
	parent_node: Node3D,
	pivot_name: String,
	model_space_pos: Vector3,
	part_names: Array,
	xforms: Dictionary,
	parent_model_xform: Transform3D = Transform3D.IDENTITY
) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = pivot_name
	parent_node.add_child(pivot)
	pivot.transform = parent_model_xform.affine_inverse() * Transform3D(Basis(), model_space_pos)
	var pivot_model_xform: Transform3D = parent_model_xform * pivot.transform

	for raw_name in part_names:
		var pname := String(raw_name)
		var part := model_root.find_child(pname, true, false) as Node3D
		if part == null or not xforms.has(part):
			continue
		var old_parent := part.get_parent()
		if old_parent:
			old_parent.remove_child(part)
		pivot.add_child(part)
		part.transform = pivot_model_xform.affine_inverse() * (xforms[part] as Transform3D)

	return pivot


static func collect_meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root == null:
		return out
	_collect_meshes_rec(root, out)
	return out


static func _collect_meshes_rec(node: Node, out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		_collect_meshes_rec(child, out)


static func set_meshes_overlay(meshes: Array[MeshInstance3D], mat: Material) -> void:
	for m in meshes:
		if is_instance_valid(m):
			m.material_overlay = mat


static func create_flash_material(color: Color = Color(1.0, 0.88, 0.78, 0.58)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = false
	mat.albedo_color = color
	return mat


static func spawn_muzzle_flash_node(parent: Node3D, local_pos: Vector3, flash_scale: float = 1.0, flash_color: Color = Color(1.0, 0.82, 0.34, 0.92)) -> Node3D:
	var root := Node3D.new()
	root.name = "MuzzleFlashFX"
	root.position = local_pos
	root.visible = false
	parent.add_child(root)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = flash_color

	for rot_z in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
		var fin := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.32 * flash_scale, 0.05 * flash_scale, 0.10 * flash_scale)
		bm.material = mat
		fin.mesh = bm
		fin.rotation.z = rot_z
		fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fin)

	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09 * flash_scale
	sm.height = 0.18 * flash_scale
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(flash_color.r, flash_color.g, flash_color.b, 1.0).lightened(0.45)
	sm.material = cmat
	core.mesh = sm
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)

	return root


static func spawn_dust_burst(
	scene_root: Node,
	pos: Vector3,
	color: Color = Color(0.62, 0.58, 0.50),
	count: int = 10,
	vel_max: float = 3.8,
	lifetime: float = 0.34,
	box_size: float = 0.11
) -> void:
	if scene_root == null or not scene_root.is_inside_tree():
		return
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.amount = count
	burst.lifetime = lifetime
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 82.0
	burst.initial_velocity_min = vel_max * 0.38
	burst.initial_velocity_max = vel_max
	burst.gravity = Vector3(0, -10.0, 0)
	var mesh_key := snappedf(box_size, 0.01)
	var bm := _dust_mesh_cache.get(mesh_key, null) as BoxMesh
	if bm == null:
		bm = BoxMesh.new()
		bm.size = Vector3(mesh_key, mesh_key, mesh_key)
		_dust_mesh_cache[mesh_key] = bm
	var col_key := color.to_html(false)
	var bmat := _dust_mat_cache.get(col_key, null) as StandardMaterial3D
	if bmat == null:
		bmat = StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.albedo_color = color
		_dust_mat_cache[col_key] = bmat
	burst.mesh = bm
	burst.material_override = bmat
	scene_root.add_child(burst)
	burst.global_position = pos
	burst.emitting = true
	scene_root.get_tree().create_timer(lifetime + 0.14).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)
