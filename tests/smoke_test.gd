extends Node
## Headless end-to-end check of the core loop. Run with tests/run_smoke_test.sh.

const PATH_TIMEOUT_TICKS := 1500
const INFECTED := preload("res://scripts/infected.gd")
const BULLET_SCENE := preload("res://scenes/bullet.tscn")

var _failures := 0
var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		_failures += 1


func _ticks(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame


func _run() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.change_scene_to_file("res://scenes/main.tscn")
	await _ticks(5)
	_main = tree.current_scene

	await _start_run()
	await _test_first_wave_to_shop()
	await _test_upgrades()
	await _test_placement()
	await _test_focus_pause()
	await _test_gamepad()
	await _test_perk_limits()
	await _test_game_over_and_restart()
	await _test_skins()
	await _test_knockback()
	await _test_tungsten_core()
	await _test_pathing()

	print("SMOKE TEST %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	tree.quit(0 if _failures == 0 else 1)


func _start_run() -> void:
	_main._on_start_game()
	_main._heli_intro.skip_intro()
	await _ticks(5)
	_check(GameState.phase == GameState.Phase.PLAYING, "run starts in combat")
	_main._on_go_to_menu()
	_main._on_start_game()
	PulpNoirTheme._set_background_sleep(true)
	_main._heli_intro.skip_intro()
	_check(GameState.phase == GameState.Phase.PAUSED, "a wave starting unfocused is paused")
	PulpNoirTheme._set_background_sleep(false)
	_main._on_toggle_pause()
	await _ticks(2)
	_check(GameState.get_weapon_level("pistol") == GameState.STARTING_ITEM_LEVEL, "pistol starts at the starting level")


func _enemies() -> Array[Node]:
	return get_tree().get_nodes_in_group("enemies")


func _test_first_wave_to_shop() -> void:
	var guard := 0
	while GameState.phase == GameState.Phase.PLAYING and guard < 6000:
		guard += 1
		_main.player.invuln_timer = 1.0
		for e in _enemies():
			e.take_hit(9999.0, Vector3.FORWARD, 1.0, true)
		await get_tree().physics_frame
	_check(GameState.phase == GameState.Phase.PERK, "clearing a wave offers a perk")
	_check(_main.hud.upgrade_overlay.visible, "perk screen is visible")
	_check(_main.hud.upgrade_cards_row.get_child_count() == 3, "three perk cards are shown")
	await _ticks(40)
	var perk_id: String = _main.hud._perk_choice_ids[0]
	_main.hud._choose_perk(perk_id)
	await _ticks(2)
	_check(GameState.get_perk_rank(perk_id) == 1, "chosen perk is applied")
	_check(GameState.phase == GameState.Phase.UPGRADE, "armory opens after the perk")
	_check(GameState.wave == 2, "wave counter advances")


func _wait_for_shop() -> void:
	var guard := 0
	while _main.shop_3d.is_animating and guard < 400:
		guard += 1
		await get_tree().physics_frame


func _test_upgrades() -> void:
	await _wait_for_shop()
	GameState.scrap = 1000
	_main.shop_3d.select_item("pistol")
	_main.shop_3d._hovered_id = "light_armor"
	_main.shop_3d.trigger_secondary_on_selected()
	_check(GameState.get_weapon_level("pistol") == 1, "upgrade ignores a selected item that is not shown")
	_main.shop_3d._hovered_id = ""
	var before: float = GameState.get_weapon_stats("pistol")["damage"]
	_main.shop_3d.select_item("pistol")
	_main.shop_3d.trigger_secondary_on_selected()
	_check(GameState.get_weapon_level("pistol") == 2, "armory upgrades the pistol")
	_check(GameState.scrap == 960, "upgrade costs the listed Scrap")
	_check(float(GameState.get_weapon_stats("pistol")["damage"]) > before, "upgraded pistol hits harder")
	GameState.upgrade_weapon("pistol")
	_check(not GameState.upgrade_weapon("pistol"), "level 3 is the cap")
	_check(GameState.buy_weapon("ar") and GameState.get_weapon_level("ar") == 1, "new weapons are sold at level 1")
	_check(not GameState.upgrade_armor("heavy_armor"), "unowned armor cannot be upgraded")
	GameState.buy_armor("heavy_armor")
	var hp_before := GameState.player_max_hp
	_check(GameState.upgrade_armor("heavy_armor") and GameState.player_max_hp > hp_before, "armor upgrade raises max HP")
	GameState.scrap = 0
	_check(not GameState.upgrade_weapon("ar"), "upgrade is refused without Scrap")
	GameState.scrap = 500


func _test_placement() -> void:
	_check(GameState.buy_gear("sentry"), "sentry can be bought")
	_main._close_3d_shop(false)
	await _wait_for_shop()
	await _ticks(3)
	_check(GameState.phase == GameState.Phase.PREP, "leaving the armory enters prep")
	_main.player.global_position = Vector3(0.0, 0.0, 6.0)
	_main.camera_rig.global_position = _main.player.global_position + _main._camera_offset
	GameState.set_build_mode(GameState.BuildMode.SENTRY)
	_main._try_place_defense(_main.camera.unproject_position(Vector3(2.0, 0.0, 4.0)))
	_check(get_tree().get_nodes_in_group("turrets").size() == 1, "sentry is placed")
	GameState.set_build_mode(GameState.BuildMode.NONE)


func _test_focus_pause() -> void:
	PulpNoirTheme._set_background_sleep(true)
	_check(GameState.phase == GameState.Phase.PAUSED and get_tree().paused, "losing focus pauses the game")
	PulpNoirTheme._set_background_sleep(false)
	_check(GameState.phase == GameState.Phase.PAUSED, "game stays paused when focus returns")
	_main._on_toggle_pause()
	_check(GameState.phase == GameState.Phase.PREP and not get_tree().paused, "resume returns to the previous phase")
	await _ticks(2)


func _press_pad(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await _ticks(3)


func _test_gamepad() -> void:
	GameState.buy_gear("sentry")
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	_check(GameState.build_mode == GameState.BuildMode.SENTRY, "gamepad selects a turret")
	await _press_pad(JOY_BUTTON_B)
	_check(GameState.build_mode == GameState.BuildMode.NONE and not _main.player.is_jumping, "gamepad cancels building without jumping")
	await _test_gamepad_placement()
	var turret: Node = get_tree().get_first_node_in_group("turrets")
	turret.hp = turret.max_hp * 0.5
	var full: float = turret.max_hp
	GameState.barricade_hp_mult *= 1.4
	GameState.defense_stats_changed.emit()
	_check(turret.max_hp > full and is_equal_approx(turret.hp, turret.max_hp * 0.5), "placed turrets gain perk health")
	await _press_pad(JOY_BUTTON_DPAD_UP)
	await _wait_for_shop()
	GameState.scrap = 500
	await _press_pad(JOY_BUTTON_DPAD_UP)
	_check(is_equal_approx(turret.hp, turret.max_hp), "gamepad repairs defenses in the armory")
	_check(GameState.phase == GameState.Phase.UPGRADE, "gamepad opens the armory")
	var selected: String = _main.shop_3d.get_selected_id()
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	_check(_main.shop_3d.get_selected_id() != selected, "gamepad browses armory items")
	await _press_pad(JOY_BUTTON_B)
	await _wait_for_shop()
	await _ticks(3)
	_check(GameState.phase == GameState.Phase.PREP, "gamepad closes the armory")
	await _press_pad(JOY_BUTTON_BACK)
	_check(GameState.phase == GameState.Phase.PLAYING, "gamepad starts the wave")
	_main.player.invuln_timer = 5.0
	await _press_pad(JOY_BUTTON_START)
	_check(GameState.phase == GameState.Phase.PAUSED, "gamepad pauses")
	await _press_pad(JOY_BUTTON_START)
	_check(GameState.phase == GameState.Phase.PLAYING, "gamepad resumes")
	var frags := GameState.grenade_ammo
	await _press_pad(JOY_BUTTON_LEFT_SHOULDER)
	_check(GameState.grenade_ammo == frags - 1, "gamepad throws a grenade")


func _pull_trigger(value: float, device: int = 1) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = JOY_AXIS_TRIGGER_RIGHT
	event.axis_value = value
	Input.parse_input_event(event)
	await _ticks(3)


func _test_gamepad_placement() -> void:
	var player: Node3D = _main.player
	for use_trigger in [true, false]:
		var built := GameState.defenses_built
		var ammo := GameState.player_mag_ammo
		if GameState.get_gear_stock("sentry") <= 0:
			GameState.buy_gear("sentry")
		player.global_position = Vector3(-4.0 if use_trigger else 4.0, 0.0, 6.0)
		await _press_pad(JOY_BUTTON_DPAD_RIGHT)
		if use_trigger:
			await _pull_trigger(0.6)
			await _pull_trigger(0.9)
			_check(player._pad_device == 1, "aim follows the controller in use")
			await _ticks(20)
			await _pull_trigger(0.0)
		else:
			await _press_pad(JOY_BUTTON_A)
		var label := "trigger" if use_trigger else "A button"
		_check(GameState.defenses_built == built + 1, "%s places one defense" % label)
		_check(GameState.player_mag_ammo == ammo, "%s placement does not fire" % label)
		GameState.set_build_mode(GameState.BuildMode.NONE)


func _test_perk_limits() -> void:
	for i in range(GameState.MAX_PERK_RANK + 3):
		GameState.apply_upgrade("hollow_point")
	_check(GameState.get_perk_rank("hollow_point") == GameState.MAX_PERK_RANK, "perk ranks are capped")
	_check(GameState.weapon_damage_mult < 2.3, "capped perk damage stays bounded")
	_check(GameState.weapon_ap_bonus > 0.0, "third rank grants the capstone")
	for i in range(30):
		for choice in GameState.pick_random_upgrades(3):
			if choice["id"] == "hollow_point":
				_check(false, "maxed perks are not offered")
				return
	_check(true, "maxed perks are not offered")


func _test_game_over_and_restart() -> void:
	var died_on := GameState.wave
	GameState.player_hp = 1.0
	_main.player.invuln_timer = 0.0
	_main.player.take_hit(9999.0)
	await _ticks(3)
	_check(GameState.phase == GameState.Phase.GAMEOVER, "zero health ends the run")
	_check(_main.hud.gameover_stats_label.text.contains("WAVES CLEARED: %d " % (died_on - 1)), "game over counts cleared waves only")
	_main._on_restart_game()
	await _ticks(5)
	_check(GameState.wave == 1 and GameState.perk_ranks.is_empty() and GameState.get_weapon_level("pistol") == 1, "restart resets the run")


func _test_skins() -> void:
	for character in GameState.CHARACTER_ORDER:
		GameState.set_selected_character(character)
		var seen := {}
		for skin in GameState.SKIN_ORDER:
			GameState.set_selected_skin(skin)
			await _ticks(1)
			var body := SurvivorSkin._find_body_mesh(_main.player.survivor_mesh)
			var mat := body.get_surface_override_material(0) as ShaderMaterial
			seen[mat.get_shader_parameter("vest_color") if mat else null] = true
		_check(seen.size() == GameState.SKIN_ORDER.size(), "%s survivor recolors for every skin" % character)


func _prepare_arena() -> void:
	_main._on_go_to_menu()
	_main._on_start_game()
	_main._heli_intro.skip_intro()
	await _ticks(3)
	for e in _enemies():
		e.free()
	_main._spawn_queue.clear()
	# A queued entry behind an endless timer keeps the wave open.
	_main._spawn_queue.append({"kind": 0, "flank": false})
	_main._spawn_timer = 9999.0


func _test_knockback() -> void:
	GameState.set_selected_map("ruined_intersection")
	await _prepare_arena()
	_main.player.global_position = Vector3.ZERO
	var enemy: Node3D = _main._spawn_infected(0, Vector3(0.0, 0.0, -8.0))
	await _ticks(5)
	var start := enemy.global_position.z
	await _ticks(8)
	var walked := enemy.global_position.z - start
	start = enemy.global_position.z
	enemy.apply_knockback(Vector3(0.0, 0.0, -1.0), 3.6)
	await _ticks(8)
	_check(enemy.global_position.z - start < walked - 0.3, "hits push enemies back")


func _test_tungsten_core() -> void:
	await _prepare_arena()
	_main.player.global_position = Vector3(0.0, 0.0, 14.0)
	for pierce in [0.85, 1.0]:
		var enemy: Node3D = _main._spawn_infected(INFECTED.Kind.JUGGERNAUT, Vector3(0.0, 0.0, -6.0))
		await _ticks(3)
		var hp_before: float = enemy.hp
		var facing := -enemy.global_transform.basis.z
		var bullet := BULLET_SCENE.instantiate()
		_main.add_child(bullet)
		bullet.setup(enemy.global_position + facing * 3.0 + Vector3.UP * 0.8, -facing, 50.0, 10.0, true, pierce)
		await _ticks(8)
		var dealt: float = hp_before - enemy.hp
		_check(dealt > 0.0 and is_equal_approx(dealt, 10.0) == (pierce >= 1.0), "turret round at %.2f pierce deals %.1f of 10 to a Juggernaut" % [pierce, dealt])
		enemy.free()


func _test_pathing() -> void:
	for map_id in GameState.MAP_ORDER:
		GameState.set_selected_map(map_id)
		await _prepare_arena()
		var total := 0
		var stuck := 0
		for goal in [Vector3.ZERO, Vector3(0, 0, 3.4), Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(3, 0, 8)]:
			for e in _enemies():
				e.free()
			for gate in _main._get_spawn_gates():
				for offset in [-1.5, -0.5, 0.5, 1.5]:
					var spread := Vector3(offset, 0, 0) if absf(gate.x) < 1.0 else Vector3(0, 0, offset)
					_main._spawn_infected(0, gate + spread)
			var arrived := {}
			var spawned := _enemies().size()
			for e in _enemies():
				e.collision_mask &= ~4
			for tick in range(PATH_TIMEOUT_TICKS):
				_main.player.global_position = goal
				_main.player.invuln_timer = 1.0
				await get_tree().physics_frame
				for e in _enemies():
					if e.global_position.distance_to(goal) < 2.0:
						arrived[e.get_instance_id()] = true
				if arrived.size() == spawned:
					break
			total += spawned
			stuck += spawned - arrived.size()
		_check(stuck == 0, "%s: %d of %d walkers reached the player" % [map_id, total - stuck, total])
