extends Node3D

const INFECTED_SCENE := preload("res://scenes/infected.tscn")
const TURRET_SCENE := preload("res://scenes/turret.tscn")
const WIRE_SCENE := preload("res://scenes/wire_trap.tscn")
const MINE_SCENE := preload("res://scenes/landmine.tscn")
const BARRICADE_SCENE := preload("res://scenes/barricade.tscn")
const PICKUP_SCENE := preload("res://scenes/scrap_pickup.tscn")
const HELI_DROP_SCRIPT := preload("res://scripts/heli_drop_intro.gd")

const STRAGGLER_COUNT := 3
# Keyed by infected.gd Kind. The Crusher also roars when it charges.
const SPAWN_CALLS := {1: "call_runner", 2: "call_brute", 3: "call_spitter", 4: "call_bloater", 5: "call_juggernaut", 6: "call_crusher"}
const THREAT_WEIGHTS := {2: 2.5, 3: 1.5, 4: 2.0, 5: 3.5, 6: 3.5}

const SPAWN_GATES := [
	Vector3(0.0, 0.0, -17.4),
	Vector3(0.0, 0.0, 17.4),
	Vector3(-17.4, 0.0, 0.0),
	Vector3(17.4, 0.0, 0.0),
]

@onready var player: CharacterBody3D = $Player
@onready var shop_3d: Node3D = $Shop3D
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var camera_rig: Node3D = $CameraRig
@onready var map_container: Node3D = $MapContainer
@onready var hud: Node = $HUD
@onready var enemies_container: Node3D = $Entities/Enemies
@onready var defenses_container: Node3D = $Entities/Defenses
@onready var pickups_container: Node3D = $Entities/Pickups
@onready var build_preview: Node3D = $BuildPreview
@onready var preview_turret_mesh: Node3D = $BuildPreview/PreviewTurret
@onready var preview_gatling_mesh: Node3D = $BuildPreview/PreviewGatling
@onready var preview_rocket_mesh: Node3D = $BuildPreview/PreviewRocket
@onready var preview_laser_mesh: Node3D = $BuildPreview/PreviewLaser
@onready var preview_wire_mesh: Node3D = $BuildPreview/PreviewWire
@onready var preview_mine_mesh: Node3D = $BuildPreview/PreviewMine
@onready var preview_wood_mesh: Node3D = $BuildPreview/PreviewWoodBarricade
@onready var preview_metal_mesh: Node3D = $BuildPreview/PreviewMetalBarricade
@onready var preview_ring: MeshInstance3D = $BuildPreview/PreviewRing
@onready var aim_reticle: MeshInstance3D = $AimReticle

var _threat_check_t: float = 0.0
var _heli_intro: Node3D = null
var _camera_offset := Vector3(0.0, 12.2, 10.7)
var _cam_look_target := Vector3(0.0, 0.95, 0.0)
var _shake_trauma: float = 0.0
var _title_orbit_angle: float = 0.0
var _loaded_map_id: String = ""
var _active_map_node: Node3D = null
var _active_spawn_gates: Array[Vector3] = []
var _hidden_center_nodes: Array[Dictionary] = []
var _wave_pickups_spawned: bool = false
var _closing_shop_to_wave: bool = false
var _shop_return_to_playing: bool = false

var _spawn_queue: Array[Dictionary] = []
var _spawn_timer: float = 0.0
var _spawn_interval: float = 0.85
var _groan_timer: float = 2.5
var _rng := RandomNumberGenerator.new()

var _preview_valid: bool = false
var _preview_pos: Vector3 = Vector3.ZERO
var _preview_mat_valid: StandardMaterial3D
var _preview_mat_invalid: StandardMaterial3D
var _preview_mat_salvage: StandardMaterial3D
var _salvage_target: Node3D = null
var _phase_before_pause: GameState.Phase = GameState.Phase.PLAYING
var _last_mouse_pos: Vector2 = Vector2(-1.0, -1.0)


func _ready() -> void:
	_rng.randomize()
	_heli_intro = Node3D.new()
	_heli_intro.name = "HeliDropIntro"
	_heli_intro.set_script(HELI_DROP_SCRIPT)
	add_child(_heli_intro)
	_heli_intro.radio_line_changed.connect(hud.show_intro_radio_line)
	_heli_intro.intro_finished.connect(_on_intro_finished)

	hud.set_player_ref(player)
	hud.set_shop_ref(shop_3d)
	hud.start_game_pressed.connect(_on_start_game)
	hud.skip_intro_pressed.connect(func():
		if is_instance_valid(_heli_intro) and _heli_intro.has_method("skip_intro"):
			_heli_intro.skip_intro()
	)
	hud.start_wave_now_pressed.connect(_start_active_wave)
	hud.upgrade_chosen.connect(_on_upgrade_chosen)
	hud.open_armory_pressed.connect(_on_open_armory_during_prep)
	hud.restart_pressed.connect(_on_restart_game)
	hud.go_to_menu_pressed.connect(_on_go_to_menu)
	hud.toggle_pause_pressed.connect(_on_toggle_pause)
	PulpNoirTheme.background_sleep_changed.connect(_on_background_sleep_changed)
	hud.shop_primary_pressed.connect(func(): shop_3d.trigger_primary_on_selected())
	hud.shop_secondary_pressed.connect(func(): shop_3d.trigger_secondary_on_selected())
	hud.shop_prep_pressed.connect(func(): _close_3d_shop(false))
	hud.shop_next_wave_pressed.connect(func(): _close_3d_shop(true))

	shop_3d.hovered_item_changed.connect(func(_id: String): hud.refresh_shop_bar())
	shop_3d.selected_item_changed.connect(func(_id: String): hud.refresh_shop_bar())
	shop_3d.item_action_feedback.connect(func(msg: String, ok: bool):
		hud.refresh_shop_bar()
		if msg != "":
			hud.show_shop_feedback(msg, Color(0.45, 0.94, 0.56) if ok else Color(0.96, 0.45, 0.32))
	)
	shop_3d.soldier_spoke.connect(hud.show_soldier_comms)
	GameState.selected_map_changed.connect(_on_selected_map_changed)

	player.fired_shot.connect(add_camera_shake)
	player.player_damaged.connect(add_camera_shake)
	player.died.connect(_on_player_died)

	_preview_mat_valid = StandardMaterial3D.new()
	_preview_mat_valid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_mat_valid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview_mat_valid.albedo_color = Color(0.28, 0.90, 0.44, 0.55)

	_preview_mat_invalid = StandardMaterial3D.new()
	_preview_mat_invalid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_mat_invalid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview_mat_invalid.albedo_color = Color(0.95, 0.25, 0.22, 0.55)

	_preview_mat_salvage = StandardMaterial3D.new()
	_preview_mat_salvage.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_mat_salvage.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview_mat_salvage.albedo_color = Color(0.98, 0.72, 0.20, 0.72)

	build_preview.visible = false
	_setup_wire_preview_glow()
	_init_map_from_state()
	GameState.set_phase(GameState.Phase.TITLE)


func _init_map_from_state() -> void:
	if map_container.get_child_count() > 0 and GameState.selected_map_id == "ruined_intersection":
		_active_map_node = map_container.get_child(0) as Node3D
		_loaded_map_id = "ruined_intersection"
		_refresh_map_markers()
		player.reset_player(_get_map_player_spawn())
	else:
		_load_map(GameState.selected_map_id)


func _on_selected_map_changed(map_id: String) -> void:
	if GameState.phase == GameState.Phase.TITLE:
		_load_map(map_id)


func _load_map(map_id: String) -> void:
	if _loaded_map_id == map_id and is_instance_valid(_active_map_node):
		_refresh_map_markers()
		return
	var info: Dictionary = GameState.MAP_CATALOG.get(map_id, GameState.MAP_CATALOG["ruined_intersection"])
	var scene_path := String(info.get("scene", "res://scenes/maps/ruined_intersection.tscn"))
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return
	for child in map_container.get_children():
		map_container.remove_child(child)
		child.queue_free()
	var inst := packed.instantiate() as Node3D
	map_container.add_child(inst)
	_active_map_node = inst
	_loaded_map_id = map_id
	_refresh_map_markers()
	if is_instance_valid(player):
		player.reset_player(_get_map_player_spawn())


func _refresh_map_markers() -> void:
	_active_spawn_gates.clear()
	if is_instance_valid(_active_map_node):
		var gates_node := _active_map_node.get_node_or_null("SpawnGates")
		if gates_node:
			for c in gates_node.get_children():
				if c is Node3D:
					_active_spawn_gates.append((c as Node3D).position)
	if _active_spawn_gates.is_empty():
		for g in SPAWN_GATES:
			_active_spawn_gates.append(g)


func _get_spawn_gates() -> Array[Vector3]:
	if _active_spawn_gates.is_empty():
		_refresh_map_markers()
	return _active_spawn_gates


func _get_map_player_spawn() -> Vector3:
	if is_instance_valid(_active_map_node):
		var marker := _active_map_node.get_node_or_null("PlayerSpawn") as Node3D
		if marker:
			return marker.position
	var info := GameState.get_selected_map_info()
	return info.get("player_spawn", Vector3.ZERO)


func _setup_wire_preview_glow() -> void:
	if not is_instance_valid(preview_wire_mesh):
		return
	var rail := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.65, 0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.35, 0.92, 1.0)
	bm.material = mat
	rail.mesh = bm
	rail.position = Vector3(0.0, 0.30, 0.0)
	preview_wire_mesh.add_child(rail)


func add_camera_shake(amount: float) -> void:
	if GameState.combat_intensity <= 0.0:
		_shake_trauma = 0.0
		return
	_shake_trauma = minf(1.0, _shake_trauma + amount * GameState.combat_intensity)


func _on_start_game() -> void:
	_clear_dynamic_entities()
	_load_map(GameState.selected_map_id)
	GameState.reset_run()
	var spawn_pos := _get_map_player_spawn()
	player.reset_player(spawn_pos)
	get_tree().paused = false
	_spawn_supply_pickups(3)
	GameState.start_auto_save()
	GameState.set_phase(GameState.Phase.INTRO)
	if is_instance_valid(_heli_intro) and _heli_intro.has_method("start_intro"):
		_heli_intro.start_intro(spawn_pos, player, camera_rig, camera, _camera_offset, GameState.get_selected_map_info())
	else:
		_on_intro_finished()


func _on_intro_finished() -> void:
	if GameState.phase != GameState.Phase.INTRO:
		return
	_cam_look_target = player.global_position + Vector3(0.0, 0.6, 0.0)
	camera_rig.global_position = player.global_position + _camera_offset
	camera.look_at(_cam_look_target, Vector3.UP)
	_start_active_wave()


func _on_restart_game() -> void:
	get_tree().paused = false
	if is_instance_valid(_heli_intro) and _heli_intro.has_method("is_active") and _heli_intro.is_active():
		AudioManager.stop_heli_loop()
		_heli_intro._cleanup_visuals()
		_heli_intro._active = false
	_clear_dynamic_entities()
	_load_map(GameState.selected_map_id)
	GameState.reset_run()
	player.reset_player(_get_map_player_spawn())
	_cam_look_target = player.global_position + Vector3(0.0, 0.6, 0.0)
	camera_rig.global_position = player.global_position + _camera_offset
	_spawn_supply_pickups(3)
	_start_active_wave()
	GameState.start_auto_save()


func _on_go_to_menu() -> void:
	get_tree().paused = false
	if is_instance_valid(_heli_intro) and _heli_intro.has_method("is_active") and _heli_intro.is_active():
		AudioManager.stop_heli_loop()
		_heli_intro._cleanup_visuals()
		_heli_intro._active = false
	_spawn_queue.clear()
	_clear_dynamic_entities()
	build_preview.visible = false
	aim_reticle.visible = false
	GameState.set_build_mode(GameState.BuildMode.NONE)
	GameState.reset_run()
	player.reset_player(_get_map_player_spawn())
	GameState.set_phase(GameState.Phase.TITLE)


func _on_background_sleep_changed(sleeping: bool) -> void:
	if sleeping and (GameState.phase == GameState.Phase.PLAYING or GameState.phase == GameState.Phase.PREP):
		_on_toggle_pause()


func _on_toggle_pause() -> void:
	if GameState.phase == GameState.Phase.PLAYING or GameState.phase == GameState.Phase.PREP:
		_phase_before_pause = GameState.phase
		GameState.set_phase(GameState.Phase.PAUSED)
		get_tree().paused = true
	elif GameState.phase == GameState.Phase.PAUSED:
		get_tree().paused = false
		GameState.set_phase(_phase_before_pause)


func _clear_dynamic_entities() -> void:
	_restore_center_obstructions()
	_wave_pickups_spawned = false
	_closing_shop_to_wave = false
	if is_instance_valid(shop_3d):
		shop_3d.visible = false
		shop_3d.is_open = false
		shop_3d.is_animating = false
		if shop_3d.has_method("hide_soldier_immediate"):
			shop_3d.hide_soldier_immediate()
	for container in [enemies_container, defenses_container, pickups_container]:
		for c in container.get_children():
			c.queue_free()
	for fx in get_tree().get_nodes_in_group("death_fx"):
		if is_instance_valid(fx):
			fx.queue_free()


func _count_queued_enemies() -> int:
	var count := 0
	for entry in _spawn_queue:
		if entry.get("pack", false):
			count += 1 + int(entry.get("escorts", 0))
		else:
			count += 1
	return count


func _start_active_wave() -> void:
	GameState.set_build_mode(GameState.BuildMode.NONE)
	GameState.shop_time_left = 0.0
	GameState.set_phase(GameState.Phase.PLAYING)
	_build_wave_queue(GameState.wave)
	GameState.enemies_remaining = _count_queued_enemies()
	GameState.stats_changed.emit()
	_spawn_timer = 0.25
	AudioManager.play_sfx("wave_horn", -2.5, 0.02)

	var w := GameState.wave
	if w % 5 == 0:
		GameState.emit_toast("BOSS WAVE %d — PLAGUE BEHEMOTH & ARMORED PACKS INBOUND!" % w, Color(0.45, 0.98, 0.30))
	elif w >= 6:
		GameState.emit_toast("WAVE %d — ARMORED PACKS, JUGGERNAUTS & CRUSHERS INBOUND!" % w, Color(0.98, 0.42, 0.22))
	elif w == 4:
		GameState.emit_toast("WAVE 4 — ARMORED ESCORT PACKS & SIEGE CRUSHERS INBOUND!", Color(0.98, 0.38, 0.20))
	elif w == 3:
		GameState.emit_toast("WAVE 3 — JUGGERNAUTS, BLOATERS & FLANKING RUNNERS!", Color(0.98, 0.45, 0.22))
	elif w == 2:
		GameState.emit_toast("WAVE 2 — FLANKING RUNNERS, ACID SPITTERS & BRUTES!", Color(0.98, 0.48, 0.24))
	else:
		var map_info := GameState.get_selected_map_info()
		GameState.emit_toast(String(map_info.get("wave1_toast", "WAVE 1 — HOLD THE INTERSECTION!")), Color(map_info.get("accent", Color(0.95, 0.72, 0.30))))

	if PulpNoirTheme.is_background_sleeping():
		_on_toggle_pause()


func _build_wave_queue(w: int) -> void:
	_spawn_queue.clear()
	var total := 8 + w * 4
	_spawn_interval = maxf(0.28, 0.90 - float(w - 1) * 0.065)

	var brute_count := 0
	if w >= 2:
		brute_count = 1 + int((w - 2) / 2)

	var spitter_count := 0
	if w >= 2:
		spitter_count = mini(5, 1 + int(w / 2))

	var bloater_count := 0
	if w >= 3:
		bloater_count = mini(5, 1 + int((w - 2) / 2))

	var juggernaut_count := 0
	if w >= 3:
		juggernaut_count = mini(4, 1 + int((w - 3) / 3))

	var crusher_count := 0
	if w >= 4:
		crusher_count = mini(4, 1 + int((w - 4) / 3))

	var behemoth_count := 1 if (w % 5 == 0) else 0

	var runner_count := 0
	if w == 1:
		runner_count = 3
	else:
		runner_count = int(total * minf(0.36, 0.22 + float(w - 2) * 0.035))

	# Wave 4+: form coordinated Armored/Shielded Packs (Brutes/Juggernauts escorting Runners)
	var pack_entries: Array[Dictionary] = []
	var pack_runners_used := 0
	if w >= 4:
		var escorts_per_pack := 2 if w < 6 else 3
		var desired_packs := mini(3, 1 + int((w - 4) / 2))
		# Prefer Juggernaut packs first, then Brute packs
		while pack_entries.size() < desired_packs and juggernaut_count > 0:
			juggernaut_count -= 1
			pack_entries.append({"pack": true, "leader": 5, "escorts": escorts_per_pack, "flank": true})
			pack_runners_used += escorts_per_pack
		while pack_entries.size() < desired_packs and brute_count > 0:
			brute_count -= 1
			pack_entries.append({"pack": true, "leader": 2, "escorts": escorts_per_pack, "flank": true})
			pack_runners_used += escorts_per_pack

	var solo_runners := maxi(0, runner_count - pack_runners_used)
	var specials := brute_count + spitter_count + bloater_count + juggernaut_count + crusher_count + behemoth_count + runner_count
	var shambler_count := maxi(2, total - specials)

	for i in range(shambler_count):
		_spawn_queue.append({"kind": 0, "flank": false}) # SHAMBLER

	# In wave 2+, designate flanking Runners that target player turrets/defenses directly
	var flank_runner_count := 0
	if w >= 2 and solo_runners > 0:
		var flank_ratio := minf(0.60, 0.42 + float(w - 2) * 0.05)
		flank_runner_count = maxi(1, int(round(float(solo_runners) * flank_ratio)))

	for i in range(solo_runners):
		_spawn_queue.append({"kind": 1, "flank": i < flank_runner_count}) # RUNNER

	for i in range(spitter_count):
		_spawn_queue.append({"kind": 3, "flank": false}) # SPITTER
	for i in range(bloater_count):
		_spawn_queue.append({"kind": 4, "flank": false}) # BLOATER
	_spawn_queue.shuffle()

	for b in range(brute_count):
		var insert_idx := clampi(int(float(_spawn_queue.size()) * (0.28 + 0.55 * float(b) / maxf(1.0, float(brute_count)))), 0, _spawn_queue.size())
		_spawn_queue.insert(insert_idx, {"kind": 2, "flank": false}) # BRUTE

	for j in range(juggernaut_count):
		var insert_idx := clampi(int(float(_spawn_queue.size()) * (0.40 + 0.48 * float(j) / maxf(1.0, float(juggernaut_count)))), 0, _spawn_queue.size())
		_spawn_queue.insert(insert_idx, {"kind": 5, "flank": false}) # JUGGERNAUT

	for p_idx in range(pack_entries.size()):
		var insert_idx := clampi(int(float(_spawn_queue.size()) * (0.34 + 0.46 * float(p_idx) / maxf(1.0, float(pack_entries.size())))), 0, _spawn_queue.size())
		_spawn_queue.insert(insert_idx, pack_entries[p_idx])

	for c in range(crusher_count):
		var insert_idx := clampi(int(float(_spawn_queue.size()) * (0.50 + 0.42 * float(c) / maxf(1.0, float(crusher_count)))), 0, _spawn_queue.size())
		_spawn_queue.insert(insert_idx, {"kind": 6, "flank": false}) # CRUSHER

	if behemoth_count > 0:
		var boss_idx := clampi(int(float(_spawn_queue.size()) * 0.35), 0, _spawn_queue.size())
		_spawn_queue.insert(boss_idx, {"kind": 7, "flank": false}) # BEHEMOTH


func _on_upgrade_chosen(upgrade_id: String) -> void:
	if GameState.phase != GameState.Phase.PERK:
		return
	GameState.apply_upgrade(upgrade_id)
	_open_3d_shop(false)


func _on_open_armory_during_prep() -> void:
	if GameState.phase == GameState.Phase.PREP:
		_open_3d_shop(true)


func _hide_center_obstructions() -> void:
	_restore_center_obstructions()
	if is_instance_valid(_active_map_node):
		var tree_node := _active_map_node.find_child("CenterChristmasTree", true, false) as Node3D
		if tree_node:
			var col := tree_node.get_node_or_null("CollisionShape3D") as CollisionShape3D
			_hidden_center_nodes.append({
				"node": tree_node,
				"was_visible": tree_node.visible,
				"col": col,
				"was_disabled": col.disabled if col else false,
			})
			tree_node.visible = false
			if col:
				col.set_deferred("disabled", true)

	for def in get_tree().get_nodes_in_group("defenses"):
		var d3 := def as Node3D
		if d3 == null or not is_instance_valid(d3) or d3.is_queued_for_deletion():
			continue
		if Vector2(d3.global_position.x, d3.global_position.z).length() < 5.8:
			var col := d3.get_node_or_null("CollisionShape3D") as CollisionShape3D
			_hidden_center_nodes.append({
				"node": d3,
				"was_visible": d3.visible,
				"col": col,
				"was_disabled": col.disabled if col else false,
			})
			d3.visible = false
			if col:
				col.set_deferred("disabled", true)


func _restore_center_obstructions() -> void:
	for entry in _hidden_center_nodes:
		var n: Node3D = entry.get("node")
		if is_instance_valid(n):
			n.visible = bool(entry.get("was_visible", true))
		var col: CollisionShape3D = entry.get("col")
		if is_instance_valid(col):
			col.set_deferred("disabled", bool(entry.get("was_disabled", false)))
	_hidden_center_nodes.clear()


func _open_3d_shop(from_prep: bool, from_playing: bool = false) -> void:
	if shop_3d.is_open:
		return
	_closing_shop_to_wave = false
	_shop_return_to_playing = from_playing
	GameState.set_build_mode(GameState.BuildMode.NONE)
	_hide_center_obstructions()
	if is_instance_valid(player):
		var p_dist := Vector2(player.global_position.x, player.global_position.z).length()
		if p_dist < 6.0:
			player.global_position = Vector3(-5.9, 0.0, 4.2)
		player.look_at(Vector3(0.0, player.global_position.y, 0.0), Vector3.UP)
	if not from_prep and not from_playing:
		_wave_pickups_spawned = false
	GameState.set_phase(GameState.Phase.UPGRADE)
	shop_3d.open_shop()


func _close_3d_shop(start_wave_immediately: bool) -> void:
	if not shop_3d.is_open or shop_3d.is_animating:
		return
	_closing_shop_to_wave = start_wave_immediately
	var return_playing := _shop_return_to_playing
	_shop_return_to_playing = false
	shop_3d.close_shop(func():
		player.suppress_jump()
		_restore_center_obstructions()
		if return_playing:
			GameState.set_phase(GameState.Phase.PLAYING)
			return
		if not _wave_pickups_spawned:
			_wave_pickups_spawned = true
			_spawn_supply_pickups(2)
		if _closing_shop_to_wave:
			_closing_shop_to_wave = false
			_start_active_wave()
		else:
			GameState.set_phase(GameState.Phase.PREP)
			GameState.emit_toast("PREP PHASE — DEPLOY PURCHASED DEFENSES [1-8], [B] SHOP, OR START WAVE", Color(0.45, 0.88, 0.55))
	)


func _on_player_died() -> void:
	GameState.save_records()
	GameState.set_phase(GameState.Phase.GAMEOVER)


func _handle_shop_gamepad(event: InputEventJoypadButton) -> void:
	if not event.pressed:
		return
	match event.button_index:
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER:
			shop_3d.select_adjacent_item(-1)
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER:
			shop_3d.select_adjacent_item(1)
		JOY_BUTTON_A:
			shop_3d.trigger_primary_on_selected()
		JOY_BUTTON_Y:
			shop_3d.trigger_secondary_on_selected()
		JOY_BUTTON_X:
			hud.restock_ammo()
		JOY_BUTTON_DPAD_UP:
			hud.repair_defenses()
		JOY_BUTTON_B:
			_close_3d_shop(false)
		JOY_BUTTON_BACK:
			_close_3d_shop(true)
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_last_mouse_pos = event.position

	if GameState.phase == GameState.Phase.UPGRADE:
		if shop_3d.handle_shop_input(event):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE or event.is_action_pressed("toggle_armory"):
				_close_3d_shop(false)
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventJoypadButton:
			_handle_shop_gamepad(event)
		return

	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
		if GameState.build_mode != GameState.BuildMode.NONE:
			GameState.set_build_mode(GameState.BuildMode.NONE)
			AudioManager.play_sfx("ui_click", -5.0)
			get_viewport().set_input_as_handled()
			return
		if GameState.phase == GameState.Phase.PLAYING or GameState.phase == GameState.Phase.PREP or GameState.phase == GameState.Phase.PAUSED:
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			_on_toggle_pause()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pad_pause"):
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		_on_toggle_pause()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("cancel_build"):
		if GameState.build_mode != GameState.BuildMode.NONE:
			GameState.set_build_mode(GameState.BuildMode.NONE)
			player.suppress_jump()
			AudioManager.play_sfx("ui_click", -5.0)
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
			if GameState.phase == GameState.Phase.PLAYING or GameState.phase == GameState.Phase.PREP:
				player.try_throw_grenade()
				return

	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		return

	if event.is_action_pressed("throw_grenade"):
		player.try_throw_grenade()
		return
	elif event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		if GameState.build_mode == GameState.BuildMode.NONE and is_instance_valid(player) and player.has_method("try_swap_weapon"):
			player.try_swap_weapon()
		return

	# Defense building, salvage, and shop are only available BEFORE the wave starts (PREP phase)
	if GameState.phase != GameState.Phase.PREP:
		return

	if event.is_action_pressed("pad_start_wave"):
		_start_active_wave()
		return
	elif (event is InputEventJoypadButton or event is InputEventJoypadMotion) and event.is_action_pressed("shoot") and GameState.build_mode != GameState.BuildMode.NONE:
		# An analog trigger sends many events per pull; only the first one counts.
		if player.shoot_suppressed:
			return
		if GameState.build_mode == GameState.BuildMode.SALVAGE:
			_try_salvage_defense()
		else:
			_try_place_defense()
		return
	elif event.is_action_pressed("toggle_armory"):
		_open_3d_shop(true, false)
		return
	elif event.is_action_pressed("salvage_mode"):
		_toggle_salvage_mode()
	elif event.is_action_pressed("build_1"):
		_toggle_build_key(GameState.BuildMode.SENTRY)
	elif event.is_action_pressed("build_2"):
		_toggle_build_key(GameState.BuildMode.GATLING)
	elif event.is_action_pressed("build_3"):
		_toggle_build_key(GameState.BuildMode.ROCKET)
	elif event.is_action_pressed("build_4"):
		_toggle_build_key(GameState.BuildMode.WIRE)
	elif event.is_action_pressed("build_5"):
		_toggle_build_key(GameState.BuildMode.MINE)
	elif event.is_action_pressed("build_6"):
		_toggle_build_key(GameState.BuildMode.WOOD_BARRICADE)
	elif event.is_action_pressed("build_7"):
		_toggle_build_key(GameState.BuildMode.METAL_BARRICADE)
	elif event.is_action_pressed("build_8"):
		_toggle_build_key(GameState.BuildMode.LASER)
	elif event.is_action_pressed("place_turret"):
		_cycle_unlocked_group([GameState.BuildMode.SENTRY, GameState.BuildMode.GATLING, GameState.BuildMode.ROCKET, GameState.BuildMode.LASER])
	elif event.is_action_pressed("place_wire"):
		_cycle_unlocked_group([GameState.BuildMode.WIRE, GameState.BuildMode.MINE, GameState.BuildMode.WOOD_BARRICADE, GameState.BuildMode.METAL_BARRICADE])
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if GameState.build_mode == GameState.BuildMode.SALVAGE:
			_try_salvage_defense(event.position)
		elif GameState.build_mode != GameState.BuildMode.NONE:
			_try_place_defense(event.position)


func _cycle_unlocked_group(modes: Array[GameState.BuildMode]) -> void:
	var ready_modes: Array[GameState.BuildMode] = []
	for m in modes:
		var gid := GameState.get_gear_id_for_mode(m)
		if GameState.get_gear_stock(gid) > 0:
			ready_modes.append(m)
	if ready_modes.is_empty():
		AudioManager.play_sfx("empty", -3.0)
		GameState.emit_toast("None ready — Buy defenses in 3D Shop [B]!", Color(0.95, 0.55, 0.25))
		return
	var idx := ready_modes.find(GameState.build_mode)
	var next_mode: GameState.BuildMode = ready_modes[(idx + 1) % ready_modes.size()]
	if idx == -1:
		next_mode = ready_modes[0]
	_toggle_build_key(next_mode)


func _toggle_salvage_mode() -> void:
	if GameState.build_mode == GameState.BuildMode.SALVAGE:
		GameState.set_build_mode(GameState.BuildMode.NONE)
		AudioManager.play_sfx("ui_click", -4.0)
		return
	AudioManager.play_sfx("ui_click", -4.0)
	player.suppress_shoot()
	GameState.set_build_mode(GameState.BuildMode.SALVAGE)


func _toggle_build_key(mode: GameState.BuildMode) -> void:
	if GameState.build_mode == mode:
		GameState.set_build_mode(GameState.BuildMode.NONE)
		return
	var gid := GameState.get_gear_id_for_mode(mode)
	if GameState.get_gear_stock(gid) <= 0:
		AudioManager.play_sfx("empty", -3.0)
		GameState.emit_toast("No %s Ready — Buy in 3D Shop [B]!" % String(GameState.GEAR_CATALOG[gid]["name"]), Color(0.95, 0.55, 0.25))
		return
	if GameState.is_mode_cap_reached(mode):
		AudioManager.play_sfx("empty", -3.0)
		GameState.emit_toast(GameState.get_cap_reached_message(gid), Color(0.95, 0.35, 0.28))
		return
	AudioManager.play_sfx("ui_click", -4.0)
	player.suppress_shoot()
	GameState.set_build_mode(mode)


func _process(delta: float) -> void:
	_update_camera(delta)
	_update_build_preview()

	if GameState.phase == GameState.Phase.PLAYING:
		_process_wave_spawning(delta)

	_threat_check_t -= delta
	if _threat_check_t <= 0.0:
		_threat_check_t = 0.25
		AudioManager.set_threat(_get_threat_level())


## 0 when calm, 1 when the player is swarmed or facing a boss.
func _get_threat_level() -> float:
	if GameState.phase != GameState.Phase.PLAYING:
		return 0.0
	var pressure := 0.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_boss():
			return 1.0
		var near := clampf(1.0 - e.global_position.distance_to(player.global_position) / 20.0, 0.2, 1.0)
		pressure += near * float(THREAT_WEIGHTS.get(int(e.kind), 1.0))
	return clampf(pressure / 9.0, 0.0, 1.0)


func _update_camera(delta: float) -> void:
	if GameState.phase == GameState.Phase.INTRO:
		return

	if GameState.phase == GameState.Phase.TITLE:
		_title_orbit_angle += delta * 0.14
		var orbit_pos := Vector3(sin(_title_orbit_angle) * 4.5, 0.0, cos(_title_orbit_angle) * 4.5)
		camera_rig.global_position = orbit_pos + _camera_offset
		_cam_look_target = Vector3(0.0, 0.5, 0.0)
		camera.look_at(_cam_look_target, Vector3.UP)
		return

	if GameState.phase == GameState.Phase.UPGRADE:
		var shop_cam_pos := Vector3(0.0, 6.05, 10.65)
		var shop_look := Vector3(0.0, 1.32, -0.35)
		camera_rig.global_position = camera_rig.global_position.lerp(shop_cam_pos, minf(1.0, delta * 5.2))
		_cam_look_target = _cam_look_target.lerp(shop_look, minf(1.0, delta * 6.0))
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		camera.look_at(_cam_look_target, Vector3.UP)
		return

	var aim_offset := Vector3.ZERO
	if is_instance_valid(player):
		var to_aim: Vector3 = player.aim_world_pos - player.global_position
		to_aim.y = 0.0
		if to_aim.length() > 0.1:
			aim_offset = to_aim.limit_length(8.0) * 0.16

	var target_rig := player.global_position + aim_offset + _camera_offset
	camera_rig.global_position = camera_rig.global_position.lerp(target_rig, minf(1.0, delta * 7.5))

	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.2)
		var mag := _shake_trauma * _shake_trauma * 0.45
		camera.h_offset = _rng.randf_range(-mag, mag)
		camera.v_offset = _rng.randf_range(-mag, mag)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

	var desired_look := player.global_position + aim_offset * 0.5 + Vector3(0.0, 0.95, 0.0)
	_cam_look_target = _cam_look_target.lerp(desired_look, minf(1.0, delta * 9.0))
	camera.look_at(_cam_look_target, Vector3.UP)


func _update_stragglers() -> void:
	if not _spawn_queue.is_empty() or enemies_container.get_child_count() > STRAGGLER_COUNT:
		return
	for e in enemies_container.get_children():
		e.set("is_hunting", true)


func _process_wave_spawning(delta: float) -> void:
	if not _spawn_queue.is_empty():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = _spawn_interval
			var entry: Dictionary = _spawn_queue.pop_front()
			if entry.get("pack", false):
				_spawn_armored_pack(int(entry.get("leader", 2)), int(entry.get("escorts", 2)), bool(entry.get("flank", true)))
			else:
				_spawn_infected(int(entry.get("kind", 0)), Vector3.INF, bool(entry.get("flank", false)))

	_update_stragglers()

	var alive_count := enemies_container.get_child_count()
	GameState.enemies_remaining = _count_queued_enemies() + alive_count

	if alive_count > 0:
		_groan_timer -= delta
		if _groan_timer <= 0.0:
			_groan_timer = _rng.randf_range(3.0, 6.0)
			AudioManager.play_sfx("zombie_groan", -10.0, 0.14)

	if _spawn_queue.is_empty() and alive_count == 0:
		_complete_wave()


func _pick_flank_gate() -> Vector3:
	var gates := _get_spawn_gates()
	var candidates: Array[Vector3] = []
	var aim_dir := Vector3.FORWARD
	if is_instance_valid(player):
		var v: Vector3 = player.aim_world_pos - player.global_position
		v.y = 0.0
		if v.length_squared() > 0.04:
			aim_dir = v.normalized()
	for gate in gates:
		var from_center: Vector3 = gate.normalized()
		if from_center.dot(aim_dir) < 0.35:
			candidates.append(gate)
	if candidates.is_empty():
		return gates[_rng.randi_range(0, gates.size() - 1)]
	return candidates[_rng.randi_range(0, candidates.size() - 1)]


func _spawn_armored_pack(leader_kind: int, escort_count: int, flank_escorts: bool) -> void:
	var gates := _get_spawn_gates()
	var gate: Vector3 = gates[_rng.randi_range(0, gates.size() - 1)]
	var inward := Vector3(-gate.x, 0.0, -gate.z).normalized()
	var side := Vector3(-inward.z, 0.0, inward.x)
	var leader := _spawn_infected(leader_kind, gate + inward * 0.65, false)
	for i in range(escort_count):
		var lat := (float(i) - float(escort_count - 1) * 0.5) * 1.15
		var escort_offset := -inward * 1.35 + side * lat
		var escort_pos := gate - inward * 0.65 + side * lat
		escort_pos.x = clampf(escort_pos.x, -17.5, 17.5)
		escort_pos.z = clampf(escort_pos.z, -17.5, 17.5)
		_spawn_infected(1, escort_pos, flank_escorts, leader, escort_offset)


func _spawn_infected(kind_idx: int, override_pos: Vector3 = Vector3.INF, flank_defenses: bool = false, escort_leader: Node3D = null, escort_offset: Vector3 = Vector3.ZERO) -> Node3D:
	var spawn_pos := override_pos
	if spawn_pos == Vector3.INF:
		var gates := _get_spawn_gates()
		var gate: Vector3 = _pick_flank_gate() if flank_defenses else gates[_rng.randi_range(0, gates.size() - 1)]
		var jitter := Vector3(_rng.randf_range(-1.6, 1.6), 0.0, _rng.randf_range(-1.6, 1.6))
		spawn_pos = gate + jitter

	var enemy := INFECTED_SCENE.instantiate()
	enemies_container.add_child(enemy)
	enemy.global_position = spawn_pos
	enemy.setup(kind_idx, GameState.wave, player, flank_defenses, escort_leader, escort_offset)
	enemy.died_enemy.connect(_on_enemy_died)
	enemy.spawn_minion_requested.connect(_on_boss_spawn_minion)

	if SPAWN_CALLS.has(kind_idx):
		AudioManager.play_sfx(SPAWN_CALLS[kind_idx], -5.0, 0.08, 1400)

	if kind_idx == 7: # BEHEMOTH
		AudioManager.play_sfx("wave_horn", -1.0, 0.02)
		var map_info := GameState.get_selected_map_info()
		GameState.emit_toast(String(map_info.get("boss_toast", "PLAGUE BEHEMOTH HAS ENTERED THE INTERSECTION!")), Color(0.45, 0.98, 0.32))
	return enemy


func _on_boss_spawn_minion(enemy_kind: int, spawn_pos: Vector3) -> void:
	if GameState.phase != GameState.Phase.PLAYING:
		return
	_spawn_infected(enemy_kind, spawn_pos, true)


func _on_enemy_died(world_pos: Vector3, scrap_drop: int, score_val: int, was_brute: bool, enemy_kind: int) -> void:
	GameState.kills += 1
	PulpNoirTheme.spawn_kill_popup(world_pos, was_brute or enemy_kind >= 5, enemy_kind == 7)
	if enemy_kind == 7: # BEHEMOTH Boss
		GameState.brutes_killed += 1
		GameState.add_scrap(45)
		GameState.emit_toast("PLAGUE BEHEMOTH SLAIN! +45 SCRAP!", Color(0.45, 0.98, 0.34))
	elif was_brute:
		GameState.brutes_killed += 1
		if GameState.brutes_killed % 2 == 0:
			GameState.add_scrap(25)
			GameState.emit_toast("+25 SCRAP (Heavy Bounty!)", Color(0.98, 0.78, 0.25))
	GameState.add_score(score_val)
	GameState.enemies_remaining = maxi(0, GameState.enemies_remaining - 1)

	var p := PICKUP_SCENE.instantiate()
	pickups_container.add_child(p)
	var heal_amt := 45.0 if enemy_kind == 7 else (18.0 if (was_brute or _rng.randf() < 0.09) else 0.0)
	p.setup(world_pos, scrap_drop, heal_amt, player, 0)

	# Special infected (Runners, Spitters, Bloaters, Brutes, Juggernauts, Crushers, Bosses) drop ammo packs
	var ammo_drop := 0
	match enemy_kind:
		1: # RUNNER
			ammo_drop = 10
		2: # BRUTE
			ammo_drop = 24
		3: # SPITTER
			ammo_drop = 14
		4: # BLOATER
			ammo_drop = 18
		5: # JUGGERNAUT
			ammo_drop = 32
		6: # CRUSHER
			ammo_drop = 32
		7: # BEHEMOTH
			ammo_drop = 60

	if ammo_drop > 0:
		var ap := PICKUP_SCENE.instantiate()
		pickups_container.add_child(ap)
		var offset := Vector3(_rng.randf_range(-0.65, 0.65), 0.0, _rng.randf_range(-0.65, 0.65))
		var ammo_pos := world_pos + offset
		ammo_pos.x = clampf(ammo_pos.x, -15.8, 15.8)
		ammo_pos.z = clampf(ammo_pos.z, -15.8, 15.8)
		ap.setup(ammo_pos, 0, 0.0, player, ammo_drop)


func _complete_wave() -> void:
	AudioManager.play_sfx("wave_clear", -3.0)
	GameState.add_score(GameState.wave * 250)
	var scrap_bonus := GameState.get_wave_clear_scrap_bonus(GameState.wave)
	GameState.last_wave_scrap_bonus = GameState.add_scrap(scrap_bonus)
	GameState.restock_grenades(2)
	GameState.refill_ammo_between_waves()
	# Restore both character and all active turrets to full health at the end of the wave
	GameState.player_hp = GameState.player_max_hp
	for t in get_tree().get_nodes_in_group("turrets"):
		if is_instance_valid(t) and t.has_method("repair_full"):
			t.repair_full()
	GameState.stats_changed.emit()
	GameState.emit_toast("WAVE CLEARED — HP & TURRETS RESTORED TO FULL!", Color(0.45, 0.96, 0.56))
	GameState.wave += 1
	GameState.save_records()
	GameState.set_phase(GameState.Phase.PERK)


func _find_clear_pickup_pos() -> Vector3:
	var space := get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = 0.72
	for _attempt in range(18):
		var candidate := Vector3(_rng.randf_range(-10.5, 10.5), 0.0, _rng.randf_range(-10.5, 10.5))
		if is_instance_valid(player) and candidate.distance_to(player.global_position) < 1.8:
			continue
		if space:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = sphere
			q.transform = Transform3D(Basis(), candidate + Vector3(0.0, 0.75, 0.0))
			q.collision_mask = 1
			if not space.intersect_shape(q, 1).is_empty():
				continue
		return candidate
	return Vector3(0.0, 0.0, 4.2)


func _spawn_supply_pickups(count: int) -> void:
	for i in range(count):
		var pos := _find_clear_pickup_pos()
		var p := PICKUP_SCENE.instantiate()
		pickups_container.add_child(p)
		p.setup(pos, 13, 12.0 if i == 0 else 0.0, player, 16 if i == 1 else 0)


func _get_cursor_world_pos(override_screen_pos: Vector2 = Vector2(-1.0, -1.0)) -> Vector3:
	if override_screen_pos.x < 0.0 and player.is_using_gamepad:
		return player.aim_world_pos
	var mouse_pos := override_screen_pos if override_screen_pos.x >= 0.0 else (_last_mouse_pos if _last_mouse_pos.x >= 0.0 else get_viewport().get_mouse_position())
	var ray_origin := camera.project_ray_origin(mouse_pos)
	var ray_dir := camera.project_ray_normal(mouse_pos)
	var plane := Plane(Vector3.UP, 0.0)
	var hit: Variant = plane.intersects_ray(ray_origin, ray_dir)
	if hit is Vector3:
		return hit
	return player.aim_world_pos


func _find_salvage_target(world_pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := 2.2
	for def in get_tree().get_nodes_in_group("defenses"):
		var d3 := def as Node3D
		if d3 == null or not is_instance_valid(d3) or d3.is_queued_for_deletion():
			continue
		var chp = d3.get("hp")
		if chp != null and float(chp) <= 0.0:
			continue
		var dist := Vector2(d3.global_position.x - world_pos.x, d3.global_position.z - world_pos.z).length()
		if dist < best_d:
			best_d = dist
			best = d3
	return best


func _update_build_preview(override_screen_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	var in_play := (GameState.phase == GameState.Phase.PLAYING or GameState.phase == GameState.Phase.PREP)
	if is_instance_valid(aim_reticle):
		aim_reticle.visible = in_play and GameState.build_mode == GameState.BuildMode.NONE
		if aim_reticle.visible:
			aim_reticle.global_position = Vector3(player.aim_world_pos.x, 0.04, player.aim_world_pos.z)

	var mode := GameState.build_mode
	if mode == GameState.BuildMode.NONE or not in_play:
		build_preview.visible = false
		_salvage_target = null
		return

	build_preview.visible = true
	preview_turret_mesh.visible = (mode == GameState.BuildMode.SENTRY)
	preview_gatling_mesh.visible = (mode == GameState.BuildMode.GATLING)
	preview_rocket_mesh.visible = (mode == GameState.BuildMode.ROCKET)
	preview_laser_mesh.visible = (mode == GameState.BuildMode.LASER)
	preview_wire_mesh.visible = (mode == GameState.BuildMode.WIRE)
	preview_mine_mesh.visible = (mode == GameState.BuildMode.MINE)
	preview_wood_mesh.visible = (mode == GameState.BuildMode.WOOD_BARRICADE)
	preview_metal_mesh.visible = (mode == GameState.BuildMode.METAL_BARRICADE)

	var raw_pos := _get_cursor_world_pos(override_screen_pos)
	raw_pos.y = 0.0

	if mode == GameState.BuildMode.SALVAGE:
		_salvage_target = _find_salvage_target(raw_pos)
		build_preview.rotation.y = 0.0
		if is_instance_valid(_salvage_target):
			build_preview.global_position = Vector3(_salvage_target.global_position.x, 0.0, _salvage_target.global_position.z)
			preview_ring.material_override = _preview_mat_salvage
		else:
			build_preview.global_position = Vector3(clampf(raw_pos.x, -15.5, 15.5), 0.0, clampf(raw_pos.z, -15.5, 15.5))
			preview_ring.material_override = _preview_mat_invalid
		return

	_salvage_target = null
	var from_player := raw_pos - player.global_position
	from_player.y = 0.0
	if from_player.length() > 8.5:
		raw_pos = player.global_position + from_player.normalized() * 8.5

	_preview_pos = Vector3(clampf(raw_pos.x, -15.0, 15.0), 0.0, clampf(raw_pos.z, -15.0, 15.0))
	build_preview.global_position = _preview_pos

	if mode == GameState.BuildMode.WIRE or mode == GameState.BuildMode.WOOD_BARRICADE or mode == GameState.BuildMode.METAL_BARRICADE:
		var dir_to_aim := (_preview_pos - player.global_position)
		dir_to_aim.y = 0.0
		if dir_to_aim.length_squared() > 0.04:
			build_preview.rotation.y = atan2(-dir_to_aim.x, -dir_to_aim.z)
	else:
		build_preview.rotation.y = 0.0

	_preview_valid = _is_build_spot_valid(_preview_pos, mode)
	var mat := _preview_mat_valid if _preview_valid else _preview_mat_invalid
	preview_ring.material_override = mat


func _is_build_spot_valid(pos: Vector3, mode: GameState.BuildMode) -> bool:
	if pos.distance_to(player.global_position) < 0.90:
		return false

	var space := get_world_3d().direct_space_state
	if space:
		var q := PhysicsShapeQueryParameters3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.55 if mode == GameState.BuildMode.MINE else 0.68
		q.shape = sphere
		q.transform = Transform3D(Basis(), pos + Vector3(0, 0.85, 0))
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			return false

	var min_spacing := 1.15 if mode == GameState.BuildMode.MINE else 1.45
	for def in get_tree().get_nodes_in_group("defenses"):
		if is_instance_valid(def) and not def.is_queued_for_deletion() and def.global_position.distance_to(pos) < min_spacing:
			return false

	return true


func _try_salvage_defense(click_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	player.suppress_shoot()
	_update_build_preview(click_pos)
	if not is_instance_valid(_salvage_target):
		AudioManager.play_sfx("empty", -3.0)
		GameState.emit_toast("Hover a placed defense to salvage!", Color(0.95, 0.55, 0.25))
		return
	var gid := GameState.get_defense_gear_id(_salvage_target)
	var dname := String(GameState.GEAR_CATALOG.get(gid, {}).get("name", "Defense"))
	var refund := GameState.salvage_defense(_salvage_target)
	_salvage_target = null
	AudioManager.play_sfx("pickup", -2.5, 0.05)
	GameState.emit_toast("Salvaged %s (+%d Scrap)" % [dname, refund], Color(0.96, 0.78, 0.30))
	GameState.set_build_mode(GameState.BuildMode.NONE)


func _try_place_defense(click_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	player.suppress_shoot()
	var mode := GameState.build_mode
	var gid := GameState.get_gear_id_for_mode(mode)
	if GameState.is_mode_cap_reached(mode):
		AudioManager.play_sfx("empty", -3.0)
		GameState.emit_toast(GameState.get_cap_reached_message(gid), Color(0.95, 0.35, 0.28))
		GameState.set_build_mode(GameState.BuildMode.NONE)
		return

	if GameState.get_gear_stock(gid) <= 0:
		AudioManager.play_sfx("empty", -3.0)
		GameState.emit_toast("No %s Ready — Buy in 3D Shop [B]!" % String(GameState.GEAR_CATALOG.get(gid, {}).get("name", "Defense")), Color(0.95, 0.35, 0.28))
		GameState.set_build_mode(GameState.BuildMode.NONE)
		return

	_update_build_preview(click_pos)
	if not _preview_valid:
		AudioManager.play_sfx("empty", -3.0)
		GameState.emit_toast("Blocked — pick clear ground!", Color(0.95, 0.35, 0.28))
		return

	if not GameState.consume_gear_stock(gid):
		AudioManager.play_sfx("empty", -3.0)
		GameState.set_build_mode(GameState.BuildMode.NONE)
		return

	var obj: Node3D
	match mode:
		GameState.BuildMode.SENTRY:
			obj = TURRET_SCENE.instantiate()
			defenses_container.add_child(obj)
			obj.setup(0)
		GameState.BuildMode.GATLING:
			obj = TURRET_SCENE.instantiate()
			defenses_container.add_child(obj)
			obj.setup(1)
		GameState.BuildMode.ROCKET:
			obj = TURRET_SCENE.instantiate()
			defenses_container.add_child(obj)
			obj.setup(2)
		GameState.BuildMode.LASER:
			obj = TURRET_SCENE.instantiate()
			defenses_container.add_child(obj)
			obj.setup(3)
		GameState.BuildMode.WIRE:
			obj = WIRE_SCENE.instantiate()
			obj.rotation.y = build_preview.rotation.y
			defenses_container.add_child(obj)
		GameState.BuildMode.MINE:
			obj = MINE_SCENE.instantiate()
			defenses_container.add_child(obj)
		GameState.BuildMode.WOOD_BARRICADE:
			obj = BARRICADE_SCENE.instantiate()
			obj.rotation.y = build_preview.rotation.y
			defenses_container.add_child(obj)
			obj.setup(0)
		GameState.BuildMode.METAL_BARRICADE:
			obj = BARRICADE_SCENE.instantiate()
			obj.rotation.y = build_preview.rotation.y
			defenses_container.add_child(obj)
			obj.setup(1)

	obj.global_position = _preview_pos
	if obj.has_method("play_place_anim"):
		obj.play_place_anim()
	GameState.defenses_built += 1
	GameState.set_build_mode(GameState.BuildMode.NONE)
	AudioManager.play_sfx("place", -2.5, 0.05)
	GameState.stats_changed.emit()
