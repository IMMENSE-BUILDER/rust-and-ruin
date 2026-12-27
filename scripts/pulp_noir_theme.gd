extends Node

signal background_sleep_changed(sleeping: bool)
signal noir_filter_changed(enabled: bool)

const POSTPROCESS_SHADER := preload("res://assets/pulp_noir/shaders/pulp_noir_postprocess.gdshader")
const OUTLINE_SHADER := preload("res://assets/pulp_noir/shaders/pulp_ink_outline.gdshader")
const COMIC_FONT := preload("res://assets/fonts/ui_bold.tres")

# Pulp Comic-Noir palette constants
const COLOR_INK_BLACK := Color(0.051, 0.051, 0.071, 1.0)
const COLOR_SLATE_BG := Color(0.169, 0.227, 0.259, 1.0)
const COLOR_BRUISED_PURPLE := Color(0.141, 0.106, 0.184, 1.0)
const COLOR_CHERRY_RED := Color(0.851, 0.145, 0.145, 1.0)
const COLOR_TAXI_YELLOW := Color(0.949, 0.718, 0.020, 1.0)
const COLOR_EMERALD_NEON := Color(0.090, 0.651, 0.451, 1.0)
const COLOR_MUZZLE_ORANGE := Color(0.949, 0.361, 0.020, 1.0)
const COLOR_STREETLIGHT_WARM := Color(1.0, 0.682, 0.259, 1.0)
const COLOR_PAPER_WHITE := Color(0.957, 0.937, 0.902, 1.0)

const KILL_WORDS := ["POW!", "BLAM!", "CRACK!", "WHAM!", "SNAP!"]
const HEAVY_WORDS := ["KABOOM!", "SMASH!", "KRAKOOM!", "CRUNCH!"]
const POPUP_COLORS := [COLOR_TAXI_YELLOW, COLOR_MUZZLE_ORANGE, COLOR_CHERRY_RED, COLOR_EMERALD_NEON]

var noir_filter_enabled: bool = false
var is_offloaded: bool = false

var _post_layer: CanvasLayer = null
var _post_rect: ColorRect = null
var _post_mat: ShaderMaterial = null
var _outline_mat: ShaderMaterial = null
var _skel_outline_mat: ShaderMaterial = null
var _styled_materials: Dictionary = {} # original material instance_id -> styled StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _popup_cooldown: float = 0.0
var _offload_layer: CanvasLayer = null
var _offload_prev_paused: bool = false
var _offload_prev_muted: bool = false
var _bg_sleeping: bool = false
var _bg_prev_muted: bool = false
var _js_resume_cb: Variant = null
var _js_vis_cb: Variant = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_setup_shared_outline_material()
	_setup_postprocess_layer()
	_setup_offload_system()
	get_tree().node_added.connect(_on_node_added)
	call_deferred("_sweep_tree", get_tree().root)


func _exit_tree() -> void:
	if get_tree() and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	_styled_materials.clear()
	_outline_mat = null
	_skel_outline_mat = null
	_post_mat = null


func _process(delta: float) -> void:
	if _popup_cooldown > 0.0:
		_popup_cooldown = maxf(0.0, _popup_cooldown - delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F9:
			toggle_noir_filter()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F10:
			if is_offloaded:
				exit_offload()
			else:
				enter_offload()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_set_background_sleep(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_set_background_sleep(false)


func _setup_offload_system() -> void:
	# Desktop fallback sleep curtain (CanvasLayer above modals)
	_offload_layer = CanvasLayer.new()
	_offload_layer.name = "OffloadOverlay"
	_offload_layer.layer = 100
	_offload_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_offload_layer.visible = false

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.05, 0.07, 0.98)
	_offload_layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_offload_layer.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "GAME OFFLOADED — LOW RESOURCE SLEEP MODE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COLOR_TAXI_YELLOW)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "3D rendering & audio paused so your PC stays cool while you work."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var resume_btn := Button.new()
	resume_btn.text = "RESUME GAME"
	resume_btn.custom_minimum_size = Vector2(220, 48)
	resume_btn.pressed.connect(exit_offload)
	vbox.add_child(resume_btn)

	add_child(_offload_layer)

	# Web browser integration: true 0% GPU offload curtain + automatic tab visibility sleep
	if OS.has_feature("web"):
		_js_resume_cb = JavaScriptBridge.create_callback(func(_args: Array) -> void:
			call_deferred("exit_offload")
		)
		_js_vis_cb = JavaScriptBridge.create_callback(func(args: Array) -> void:
			var hidden := bool(args[0]) if args.size() > 0 else false
			call_deferred("_set_background_sleep", hidden)
		)
		var win := JavaScriptBridge.get_interface("window")
		if win != null:
			win._rrResumeFromOffload = _js_resume_cb
			win._rrOnVisibilityChange = _js_vis_cb
		JavaScriptBridge.eval("""
			(function() {
				if (!window._rrVisHooked) {
					window._rrVisHooked = true;
					document.addEventListener('visibilitychange', function() {
						if (window._rrOnVisibilityChange) {
							window._rrOnVisibilityChange(document.hidden);
						}
					});
				}
			})();
		""")


func is_background_sleeping() -> bool:
	return _bg_sleeping


func _set_background_sleep(sleeping: bool) -> void:
	if is_offloaded or sleeping == _bg_sleeping:
		return
	_bg_sleeping = sleeping
	background_sleep_changed.emit(sleeping)
	if sleeping:
		_bg_prev_muted = AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0, true)
		OS.low_processor_usage_mode = true
		Engine.max_fps = 1
		if OS.has_feature("web"):
			RenderingServer.render_loop_enabled = false
	else:
		RenderingServer.render_loop_enabled = true
		Engine.max_fps = 60
		OS.low_processor_usage_mode = false
		AudioServer.set_bus_mute(0, _bg_prev_muted)


func enter_offload() -> void:
	if is_offloaded:
		return
	is_offloaded = true
	_offload_prev_paused = get_tree().paused
	_offload_prev_muted = AudioServer.is_bus_mute(0)
	get_tree().paused = true
	AudioServer.set_bus_mute(0, true)
	OS.low_processor_usage_mode = true
	Engine.max_fps = 1

	if OS.has_feature("web"):
		RenderingServer.render_loop_enabled = false
		JavaScriptBridge.eval("""
			(function() {
				var el = document.getElementById('rr-offload-curtain');
				if (!el) {
					el = document.createElement('div');
					el.id = 'rr-offload-curtain';
					el.style.cssText = 'position:fixed;inset:0;z-index:99999;background:#0a0c10;color:#f4efe6;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:16px;font-family:system-ui,sans-serif;text-align:center;padding:24px;';
					el.innerHTML = '<div style="font-size:28px;font-weight:800;letter-spacing:2px;color:#f2b705;">GAME OFFLOADED (0% GPU)</div>'
						+ '<div style="font-size:15px;opacity:0.82;max-width:460px;">3D rendering, physics, and audio are completely suspended so your PC uses near-zero resources while you work.</div>'
						+ '<button id="rr-resume-btn" style="margin-top:8px;padding:14px 36px;font-size:16px;font-weight:800;letter-spacing:1px;background:#f2b705;color:#0d0d12;border:3px solid #000;box-shadow:4px 4px 0 #000;cursor:pointer;">RESUME GAME</button>';
					document.body.appendChild(el);
					document.getElementById('rr-resume-btn').addEventListener('click', function() {
						el.style.display = 'none';
						if (window._rrResumeFromOffload) window._rrResumeFromOffload();
					});
				}
				el.style.display = 'flex';
			})();
		""")
	else:
		Engine.max_fps = 2
		if is_instance_valid(_offload_layer):
			_offload_layer.visible = true


func exit_offload() -> void:
	if not is_offloaded:
		return
	is_offloaded = false
	RenderingServer.render_loop_enabled = true
	Engine.max_fps = 60
	OS.low_processor_usage_mode = false
	AudioServer.set_bus_mute(0, _offload_prev_muted)
	get_tree().paused = _offload_prev_paused
	if is_instance_valid(_offload_layer):
		_offload_layer.visible = false
	if OS.has_feature("web"):
		JavaScriptBridge.eval("var el=document.getElementById('rr-offload-curtain');if(el)el.style.display='none';")


func set_noir_filter(enabled: bool) -> void:
	noir_filter_enabled = enabled
	if _post_mat != null:
		_post_mat.set_shader_parameter("noir_mode", 1.0 if enabled else 0.0)
	noir_filter_changed.emit(noir_filter_enabled)


func toggle_noir_filter() -> void:
	set_noir_filter(not noir_filter_enabled)


func _setup_shared_outline_material() -> void:
	_outline_mat = ShaderMaterial.new()
	_outline_mat.shader = OUTLINE_SHADER
	_outline_mat.set_shader_parameter("outline_color", Color(0.06, 0.07, 0.10, 1.0))
	_outline_mat.set_shader_parameter("outline_width", 0.008)
	_outline_mat.set_shader_parameter("distance_scale", 0.00035)

	_skel_outline_mat = ShaderMaterial.new()
	_skel_outline_mat.shader = OUTLINE_SHADER
	_skel_outline_mat.set_shader_parameter("outline_color", Color(0.06, 0.07, 0.10, 1.0))
	_skel_outline_mat.set_shader_parameter("outline_width", 0.0035)
	_skel_outline_mat.set_shader_parameter("distance_scale", 0.00018)


func restore_outlines(meshes: Array[MeshInstance3D]) -> void:
	for mi in meshes:
		if is_instance_valid(mi) and _should_receive_ink_outline(mi):
			mi.material_overlay = _skel_outline_mat if mi.skin != null else _outline_mat


func _setup_postprocess_layer() -> void:
	_post_layer = CanvasLayer.new()
	_post_layer.name = "PulpNoirPostProcess"
	_post_layer.layer = 1 # Above 3D world, strictly below HUDLayer (10) and ModalLayer (20)
	_post_layer.process_mode = Node.PROCESS_MODE_ALWAYS

	_post_mat = ShaderMaterial.new()
	_post_mat.shader = POSTPROCESS_SHADER
	_post_mat.set_shader_parameter("noir_mode", 1.0 if noir_filter_enabled else 0.0)
	_post_mat.set_shader_parameter("noir_red_preserve", 1.0)

	_post_rect = ColorRect.new()
	_post_rect.name = "PulpNoirQuad"
	_post_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_rect.color = Color.WHITE
	_post_rect.material = _post_mat

	_post_layer.add_child(_post_rect)
	add_child(_post_layer)


func _sweep_tree(root: Node) -> void:
	if not is_instance_valid(root):
		return
	_style_node(root)
	for child in root.get_children():
		_sweep_tree(child)


func _on_node_added(node: Node) -> void:
	if node is MeshInstance3D or node is WorldEnvironment or node is DirectionalLight3D or node is OmniLight3D:
		# Pass an id: the node may be freed before the deferred call runs
		_style_node_by_id.call_deferred(node.get_instance_id())


func _style_node_by_id(node_id: int) -> void:
	var node := instance_from_id(node_id) as Node
	if node != null:
		_style_node(node)


func _style_node(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is MeshInstance3D:
		_style_mesh_instance(node as MeshInstance3D)
	elif node is WorldEnvironment:
		_style_world_environment(node as WorldEnvironment)
	elif node is DirectionalLight3D:
		_style_directional_light(node as DirectionalLight3D)
	elif node is OmniLight3D:
		_style_omni_light(node as OmniLight3D)


func _style_mesh_instance(mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi) or mi.mesh == null:
		return
	var lower_name := mi.name.to_lower()
	# Skip VFX, reticles, telegraphs, and world-space UI bars
	if lower_name.contains("reticle") or lower_name.contains("telegraph") or lower_name.contains("healthbar") or lower_name.contains("preview") or lower_name.contains("flash"):
		return

	# Preserve original PBR textures/specular sheen on skinned skeletal characters and Tripo HD props
	if mi.skin == null and not lower_name.contains("tripo_"):
		if mi.material_override is StandardMaterial3D:
			var mat_ov := mi.material_override as StandardMaterial3D
			if _is_stylizable_material(mat_ov):
				mi.material_override = _get_or_create_matte_cel_material(mat_ov)
		else:
			var surf_count := mi.mesh.get_surface_count()
			for i in range(surf_count):
				var active_mat: Material = mi.get_active_material(i)
				if active_mat is StandardMaterial3D and _is_stylizable_material(active_mat as StandardMaterial3D):
					mi.set_surface_override_material(i, _get_or_create_matte_cel_material(active_mat as StandardMaterial3D))

	# Apply shared inverted-hull ink outline to key interactive/cover 3D entities (not flat ground/sidewalks)
	if _should_receive_ink_outline(mi):
		mi.material_overlay = _skel_outline_mat if mi.skin != null else _outline_mat


func _is_stylizable_material(mat: StandardMaterial3D) -> bool:
	if mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return false
	if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	return true


func _get_or_create_matte_cel_material(orig: StandardMaterial3D) -> StandardMaterial3D:
	var key := orig.get_instance_id()
	if _styled_materials.has(key):
		var cached := _styled_materials[key] as StandardMaterial3D
		if is_instance_valid(cached):
			return cached

	var styled := orig.duplicate() as StandardMaterial3D
	# Clean matte stylized finish without crushing shadow halves to black
	styled.roughness = clampf(maxf(styled.roughness, 0.88), 0.85, 1.0)
	styled.metallic = minf(styled.metallic, 0.10)
	styled.normal_enabled = false
	styled.roughness_texture = null
	styled.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	styled.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	_styled_materials[key] = styled
	return styled


func _should_receive_ink_outline(mi: MeshInstance3D) -> bool:
	if mi.mesh is PlaneMesh:
		return false
	var lower_name := mi.name.to_lower()
	if lower_name.contains("asphalt") or lower_name.contains("ground") or lower_name.contains("sidewalk") or lower_name.contains("crosswalk") or lower_name.contains("plaza") or lower_name.contains("curb") or lower_name.contains("ice") or lower_name.contains("snow"):
		return false

	var cur: Node = mi
	var depth := 0
	while cur != null and depth < 6:
		var cname := cur.name.to_lower()
		if cname == "player" or cname == "enemies" or cname == "defenses" or cname == "pickups" or cname == "shop3d":
			return true
		if cname.contains("car") or cname.contains("barrier") or cname.contains("crate") or cname.contains("stall") or cname.contains("turret") or cname.contains("barricade") or cname.contains("lamp"):
			return true
		cur = cur.get_parent()
		depth += 1
	return false


func _style_world_environment(we: WorldEnvironment) -> void:
	if not is_instance_valid(we) or we.environment == null:
		return
	var env := we.environment.duplicate() as Environment
	var parent_name := we.get_parent().name.to_lower() if we.get_parent() else ""
	var is_winter := parent_name.contains("frostbite") or parent_name.contains("winter")

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.13, 0.18, 1.0) if is_winter else Color(0.09, 0.10, 0.13, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.44, 0.52, 0.62, 1.0) if is_winter else Color(0.42, 0.47, 0.54, 1.0)
	env.ambient_light_energy = 0.78
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.18, 0.24, 1.0) if is_winter else Color(0.13, 0.13, 0.19, 1.0)
	env.fog_density = 0.009
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.95
	we.environment = env


func _style_directional_light(dl: DirectionalLight3D) -> void:
	if not is_instance_valid(dl):
		return
	dl.light_color = Color(0.88, 0.92, 0.98, 1.0)
	dl.light_energy = 1.18


func _style_omni_light(ol: OmniLight3D) -> void:
	if not is_instance_valid(ol):
		return
	var lname := ol.name.to_lower()
	if lname.contains("muzzle"):
		ol.light_color = COLOR_MUZZLE_ORANGE
		return
	# Warm pools of 1930s streetlight cutting through cool noir night fog
	var parent_name := ol.get_parent().name.to_lower() if ol.get_parent() else ""
	if lname.contains("lamp") or parent_name.contains("lamp") or parent_name.contains("street"):
		ol.light_color = COLOR_STREETLIGHT_WARM
		ol.light_energy = maxf(ol.light_energy, 2.2)


func spawn_kill_popup(world_pos: Vector3, is_heavy: bool = false, is_boss: bool = false) -> void:
	if not is_boss and not is_heavy and _popup_cooldown > 0.0:
		return
	_popup_cooldown = 0.18 if not is_heavy else 0.06
	var word: String = HEAVY_WORDS[_rng.randi_range(0, HEAVY_WORDS.size() - 1)] if (is_heavy or is_boss) else KILL_WORDS[_rng.randi_range(0, KILL_WORDS.size() - 1)]
	var color: Color = COLOR_CHERRY_RED if is_boss else POPUP_COLORS[_rng.randi_range(0, POPUP_COLORS.size() - 1)]
	var scale_mult := 1.45 if is_boss else (1.18 if is_heavy else 0.95)
	spawn_comic_popup(world_pos + Vector3(0.0, 1.55, 0.0), word, color, scale_mult)


func spawn_explosion_popup(world_pos: Vector3) -> void:
	spawn_comic_popup(world_pos + Vector3(0.0, 1.85, 0.0), "BOOM!", COLOR_MUZZLE_ORANGE, 1.32)


func spawn_comic_popup(world_pos: Vector3, text: String, accent_color: Color = COLOR_TAXI_YELLOW, scale_mult: float = 1.0) -> void:
	var scene_root := get_tree().current_scene
	if not is_instance_valid(scene_root):
		return

	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = COMIC_FONT
	lbl.font_size = 64
	lbl.pixel_size = 0.011 * scale_mult
	lbl.modulate = accent_color
	lbl.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
	lbl.outline_size = 22
	# Alpha cut would move the label to the opaque pass, where the outline draws over the fill
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lbl.no_depth_test = true
	lbl.render_priority = 12
	lbl.outline_render_priority = 11
	scene_root.add_child(lbl)
	lbl.global_position = world_pos + Vector3(_rng.randf_range(-0.35, 0.35), 0.0, _rng.randf_range(-0.35, 0.35))
	lbl.rotation_degrees.z = _rng.randf_range(-11.0, 11.0)
	lbl.scale = Vector3(0.05, 0.05, 0.05)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 1.15, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(lbl, "modulate:a", 0.0, 0.18).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(lbl, "outline_modulate:a", 0.0, 0.18).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(lbl.queue_free)
