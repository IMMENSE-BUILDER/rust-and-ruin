class_name SwordVFX
extends RefCounted

# Lightweight WebGL 2.0 compatible procedural VFX for the back-sword hack-and-slash system.

static var _arc_mesh_cache: Dictionary = {}
static var _cut_mesh: BoxMesh = null
static var _ring_mesh: TorusMesh = null


static func build_back_sword(parent_pivot: Node3D, accent_color: Color = Color(1.0, 0.62, 0.18)) -> Dictionary:
	if not is_instance_valid(parent_pivot):
		return {}

	var old := parent_pivot.get_node_or_null("BackSwordMount")
	if old:
		parent_pivot.remove_child(old)
		old.queue_free()

	var mount := Node3D.new()
	mount.name = "BackSwordMount"
	# Positioned on upper-mid back (+Z is back in survivor_mesh local space), angled diagonally
	# so the hilt rises clearly over the right shoulder (+X, +Y) and tip angles toward left hip (-X, -Y).
	mount.position = Vector3(0.02, 0.36, 0.21)
	mount.rotation_degrees = Vector3(7.0, 0.0, -34.0)
	parent_pivot.add_child(mount)

	var m_scabbard := _make_mat(Color(0.11, 0.12, 0.14), 0.35, 0.62)
	var m_wrap := _make_mat(Color(0.18, 0.16, 0.15), 0.10, 0.84)
	var m_guard := _make_mat(Color(0.28, 0.30, 0.34), 0.85, 0.30)
	var m_accent := _make_mat(accent_color, 0.60, 0.30, accent_color, 0.55)
	var m_blade := _make_mat(Color(0.84, 0.88, 0.94), 0.92, 0.18)
	var m_edge := _make_mat(Color(0.96, 0.98, 1.0), 0.95, 0.12, Color(0.85, 0.92, 1.0), 0.35)

	# Scabbard stays strapped to the back even while slashing
	var scabbard := Node3D.new()
	scabbard.name = "Scabbard"
	mount.add_child(scabbard)
	_add_box(scabbard, Vector3(0.056, 0.84, 0.036), Vector3(0.0, -0.10, 0.0), m_scabbard)
	# Scabbard metal collar & tip cap
	_add_box(scabbard, Vector3(0.064, 0.055, 0.044), Vector3(0.0, 0.30, 0.0), m_guard)
	_add_box(scabbard, Vector3(0.062, 0.060, 0.042), Vector3(0.0, -0.50, 0.0), m_guard)
	# Accent strap band
	_add_box(scabbard, Vector3(0.066, 0.045, 0.046), Vector3(0.0, 0.12, 0.0), m_accent)

	# Sheathed sword (hidden during active slash, visible when carried)
	var sheathed_sword := Node3D.new()
	sheathed_sword.name = "SheathedSword"
	mount.add_child(sheathed_sword)
	# Guard (tsuba) sitting right at scabbard mouth
	_add_box(sheathed_sword, Vector3(0.145, 0.026, 0.065), Vector3(0.0, 0.34, 0.0), m_guard)
	_add_box(sheathed_sword, Vector3(0.150, 0.012, 0.070), Vector3(0.0, 0.34, 0.0), m_accent)
	# Hilt (tsuka) protruding above right shoulder
	_add_box(sheathed_sword, Vector3(0.042, 0.25, 0.036), Vector3(0.0, 0.48, 0.0), m_wrap)
	# Pommel cap
	_add_box(sheathed_sword, Vector3(0.050, 0.032, 0.044), Vector3(0.0, 0.615, 0.0), m_guard)
	# Subtle exposed blade glint at collar
	_add_box(sheathed_sword, Vector3(0.038, 0.028, 0.016), Vector3(0.0, 0.322, 0.0), m_blade)
	_add_box(sheathed_sword, Vector3(0.010, 0.028, 0.018), Vector3(0.018, 0.322, 0.0), m_edge)

	return {
		"mount": mount,
		"scabbard": scabbard,
		"sheathed_sword": sheathed_sword,
	}


static func build_active_slash_sword(parent_root: Node3D, accent_color: Color = Color(1.0, 0.62, 0.18)) -> Dictionary:
	if not is_instance_valid(parent_root):
		return {}

	var old := parent_root.get_node_or_null("ActiveSwordPivot")
	if old:
		parent_root.remove_child(old)
		old.queue_free()

	var pivot := Node3D.new()
	pivot.name = "ActiveSwordPivot"
	pivot.position = Vector3(0.0, 1.44, 0.0)
	pivot.visible = false
	parent_root.add_child(pivot)

	# Sword extends forward along -Z from the hand offset so rotating pivot.y sweeps the blade cleanly
	var blade_holder := Node3D.new()
	blade_holder.name = "BladeHolder"
	blade_holder.position = Vector3(0.0, 0.0, -0.34)
	pivot.add_child(blade_holder)

	var m_wrap := _make_mat(Color(0.15, 0.14, 0.14), 0.10, 0.80)
	var m_guard := _make_mat(Color(0.32, 0.35, 0.40), 0.88, 0.25)
	var m_accent := _make_mat(accent_color, 0.50, 0.25, accent_color, 0.95)
	var m_blade := _make_mat(Color(0.88, 0.92, 0.98), 0.94, 0.14, Color(0.70, 0.84, 1.0), 0.35)
	var m_edge := _make_mat(Color(1.0, 0.98, 0.94), 0.0, 0.10, Color(1.0, 0.86, 0.52), 1.45)

	# Hilt & guard
	_add_box(blade_holder, Vector3(0.044, 0.044, 0.26), Vector3(0.0, 0.0, 0.13), m_wrap, false)
	_add_box(blade_holder, Vector3(0.16, 0.070, 0.030), Vector3(0.0, 0.0, 0.0), m_guard, false)
	_add_box(blade_holder, Vector3(0.165, 0.074, 0.014), Vector3(0.0, 0.0, -0.008), m_accent, false)
	# Long tapered blade extending toward -Z
	_add_box(blade_holder, Vector3(0.022, 0.078, 0.98), Vector3(0.0, 0.0, -0.50), m_blade, false)
	# Glowing cutting edge strip
	var edge_mi := _add_box(blade_holder, Vector3(0.014, 0.024, 1.02), Vector3(0.0, -0.036, -0.52), m_edge, false)
	# Blade tip bevel
	_add_box(blade_holder, Vector3(0.018, 0.056, 0.18), Vector3(0.0, 0.010, -1.04), m_blade, false, Vector3(12.0, 0.0, 0.0))

	return {
		"pivot": pivot,
		"blade_holder": blade_holder,
		"edge_mat": m_edge,
		"edge_mesh": edge_mi,
	}


static func spawn_slash_arc(
	scene_root: Node,
	world_pos: Vector3,
	yaw_rad: float,
	combo_step: int,
	radius: float = 3.45
) -> void:
	if not is_instance_valid(scene_root):
		return

	var is_heavy := (combo_step >= 2)
	# Strictly frontal ~115-120 deg arc (never 360 deg)
	var arc_deg := 120.0 if is_heavy else 112.0
	var inner_r := radius * (0.44 if is_heavy else 0.50)
	var outer_r := radius * (1.06 if is_heavy else 1.00)
	var duration := 0.24 if is_heavy else 0.19

	var holder := Node3D.new()
	holder.name = "SwordSlashVFX"
	scene_root.add_child(holder)
	holder.global_position = world_pos + Vector3(0.0, 1.36, 0.0)

	var start_yaw := yaw_rad + (deg_to_rad(-24.0) if combo_step == 0 else (deg_to_rad(24.0) if combo_step == 1 else deg_to_rad(-18.0)))
	var end_yaw := yaw_rad + (deg_to_rad(26.0) if combo_step == 0 else (deg_to_rad(-26.0) if combo_step == 1 else deg_to_rad(22.0)))
	holder.rotation.y = start_yaw

	# Diagonal tilt for hits 1 & 2, crisp slight heavy cleave tilt for hit 3
	if combo_step == 0:
		holder.rotation.z = deg_to_rad(18.0)
		holder.rotation.x = deg_to_rad(-6.0)
	elif combo_step == 1:
		holder.rotation.z = deg_to_rad(-18.0)
		holder.rotation.x = deg_to_rad(6.0)
	else:
		holder.rotation.z = deg_to_rad(6.0)
		holder.rotation.x = deg_to_rad(-4.0)

	var outer_color := Color(1.0, 0.68, 0.20, 0.94) if is_heavy else Color(1.0, 0.56, 0.16, 0.88)
	var core_color := Color(1.0, 0.97, 0.86, 0.98) if is_heavy else Color(0.88, 0.96, 1.0, 0.96)

	var mat_outer := StandardMaterial3D.new()
	mat_outer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_outer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_outer.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_outer.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_outer.vertex_color_use_as_albedo = true
	mat_outer.albedo_color = outer_color
	mat_outer.no_depth_test = false

	var mat_core := StandardMaterial3D.new()
	mat_core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_core.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_core.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_core.vertex_color_use_as_albedo = true
	mat_core.albedo_color = core_color

	var outer_mi := MeshInstance3D.new()
	outer_mi.mesh = _get_crescent_mesh(arc_deg, inner_r, outer_r, 18)
	outer_mi.material_override = mat_outer
	outer_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(outer_mi)

	var core_mi := MeshInstance3D.new()
	core_mi.mesh = _get_crescent_mesh(arc_deg, lerpf(inner_r, outer_r, 0.42), outer_r * 0.96, 18)
	core_mi.material_override = mat_core
	core_mi.position.y = 0.03
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(core_mi)

	# Heavy 3rd hit adds a second cross-angled frontal crescent for dramatic impact within 120 deg
	if is_heavy:
		var cross_mi := MeshInstance3D.new()
		cross_mi.mesh = _get_crescent_mesh(arc_deg, inner_r * 1.06, outer_r * 1.04, 18)
		cross_mi.material_override = mat_outer
		cross_mi.rotation_degrees = Vector3(0.0, 0.0, -24.0)
		cross_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(cross_mi)

	# Flip winding visually for reverse backhand slash
	if combo_step == 1:
		holder.scale = Vector3(-0.84, 0.84, 0.84)
	else:
		holder.scale = Vector3(0.84, 0.84, 0.84)

	var target_scale := Vector3(-1.14, 1.14, 1.14) if combo_step == 1 else Vector3(1.18 if is_heavy else 1.12, 1.14, 1.18 if is_heavy else 1.12)

	var tw := scene_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", target_scale, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(holder, "rotation:y", end_yaw, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat_outer, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat_core, "albedo_color:a", 0.0, duration * 0.85).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		if is_instance_valid(holder):
			holder.queue_free()
	)


static func spawn_escape_shockwave_ring(scene_root: Node, world_pos: Vector3, max_radius: float = 3.8) -> void:
	if not is_instance_valid(scene_root):
		return
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.86
		_ring_mesh.outer_radius = 1.0
		_ring_mesh.rings = 24
		_ring_mesh.ring_segments = 8

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.78, 0.30, 0.85)

	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(ring)
	ring.global_position = Vector3(world_pos.x, 0.16, world_pos.z)
	ring.scale = Vector3(0.45, 0.25, 0.45)

	var tw := scene_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_radius, 0.12, max_radius), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
	)


static func spawn_jump_ground_vfx(scene_root: Node, world_pos: Vector3, is_landing: bool = false) -> void:
	if not is_instance_valid(scene_root):
		return
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.86
		_ring_mesh.outer_radius = 1.0
		_ring_mesh.rings = 24
		_ring_mesh.ring_segments = 8

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.92, 0.86, 0.76, 0.62 if is_landing else 0.52)

	var ring := MeshInstance3D.new()
	ring.name = "JumpGroundVFX"
	ring.mesh = _ring_mesh
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(ring)
	ring.global_position = Vector3(world_pos.x, 0.06, world_pos.z)
	ring.scale = Vector3(0.32, 0.14, 0.32)

	var max_r := 1.48 if is_landing else 1.18
	var dur := 0.26 if is_landing else 0.20
	var tw := scene_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_r, 0.06, max_r), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
	)

	var dust_col := Color(0.76, 0.72, 0.66) if is_landing else Color(0.84, 0.80, 0.74)
	RigHelper.spawn_dust_burst(scene_root, Vector3(world_pos.x, 0.08, world_pos.z), dust_col, 9 if is_landing else 6, 3.2 if is_landing else 2.5, 0.28, 0.075)


static func spawn_hit_slash_fx(scene_root: Node, hit_pos: Vector3, is_finisher: bool = false) -> void:
	if not is_instance_valid(scene_root):
		return
	if _cut_mesh == null:
		_cut_mesh = BoxMesh.new()
		_cut_mesh.size = Vector3(1.15, 0.06, 0.06)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.92, 0.65, 0.96) if is_finisher else Color(0.95, 0.98, 1.0, 0.94)

	var root_fx := Node3D.new()
	scene_root.add_child(root_fx)
	root_fx.global_position = hit_pos + Vector3(0.0, 0.95, 0.0)
	root_fx.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, deg_to_rad(randf_range(-38.0, 38.0)))

	var bar1 := MeshInstance3D.new()
	bar1.mesh = _cut_mesh
	bar1.material_override = mat
	bar1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(bar1)

	if is_finisher:
		var bar2 := MeshInstance3D.new()
		bar2.mesh = _cut_mesh
		bar2.material_override = mat
		bar2.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		bar2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_fx.add_child(bar2)

	root_fx.scale = Vector3(0.55, 1.2, 1.0)
	var tw := scene_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root_fx, "scale", Vector3(1.55 if is_finisher else 1.25, 0.18, 0.18), 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.15).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		if is_instance_valid(root_fx):
			root_fx.queue_free()
	)

	# Bright spark burst + blood/hit splat
	var spark_col := Color(1.0, 0.78, 0.30) if is_finisher else Color(0.96, 0.84, 0.45)
	RigHelper.spawn_dust_burst(scene_root, hit_pos + Vector3(0.0, 0.85, 0.0), spark_col, 6 if is_finisher else 4, 5.2, 0.22, 0.065)


static func _get_crescent_mesh(arc_deg: float, inner_r: float, outer_r: float, segments: int) -> ArrayMesh:
	var key := "%d_%d_%d_%d" % [int(roundf(arc_deg)), int(roundf(inner_r * 100.0)), int(roundf(outer_r * 100.0)), segments]
	if _arc_mesh_cache.has(key):
		return _arc_mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var arc_rad := deg_to_rad(arc_deg)
	var start_a := -arc_rad * 0.5
	var verts_in: Array[Vector3] = []
	var verts_out: Array[Vector3] = []
	var cols_in: Array[Color] = []
	var cols_out: Array[Color] = []

	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var a := start_a + arc_rad * t
		# Forward is -Z, so sin(a) -> X, -cos(a) -> Z
		var dir := Vector3(sin(a), 0.0, -cos(a))
		# Taper thickness at start and end for a sleek crescent shape
		var taper := sin(t * PI)
		var r_in := lerpf(outer_r, inner_r, clampf(0.25 + taper * 0.75, 0.0, 1.0))
		var r_out := lerpf(outer_r * 0.90, outer_r, clampf(0.35 + taper * 0.65, 0.0, 1.0))
		verts_in.append(dir * r_in)
		verts_out.append(dir * r_out)
		# Leading edge (t -> 1) is brightest, tail (t -> 0) fades smoothly
		var alpha_trail := pow(t, 0.75) * clampf(taper * 2.2, 0.0, 1.0)
		cols_out.append(Color(1.0, 1.0, 1.0, alpha_trail))
		cols_in.append(Color(1.0, 0.85, 0.65, alpha_trail * 0.18))

	for i in range(segments):
		var i0 := i
		var i1 := i + 1
		# Triangle 1
		st.set_color(cols_in[i0])
		st.add_vertex(verts_in[i0])
		st.set_color(cols_out[i0])
		st.add_vertex(verts_out[i0])
		st.set_color(cols_out[i1])
		st.add_vertex(verts_out[i1])
		# Triangle 2
		st.set_color(cols_in[i0])
		st.add_vertex(verts_in[i0])
		st.set_color(cols_out[i1])
		st.add_vertex(verts_out[i1])
		st.set_color(cols_in[i1])
		st.add_vertex(verts_in[i1])

	var mesh := st.commit()
	_arc_mesh_cache[key] = mesh
	return mesh


static func _make_mat(color: Color, metallic: float = 0.72, roughness: float = 0.42, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, cast_shadow: bool = true, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
