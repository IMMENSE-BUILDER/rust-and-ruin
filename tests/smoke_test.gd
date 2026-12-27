extends Node
## Headless end-to-end check of the core loop. Run with tests/run_smoke_test.sh.

const PATH_TIMEOUT_TICKS := 2100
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
	await _test_weapon_roles()
	await _test_armor_break()
	await _test_perfect_dodge()
	await _test_hit_stop()
	await _test_clear_during_death_fall()
	await _test_adaptive_audio()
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
	var before: float = GameState.get_weapon_stats("pistol")["damage"]
	_main.shop_3d.select_item("ar")
	_main.shop_3d._hovered_id = "pistol"
	_main.shop_3d.trigger_secondary_on_selected()
	_main.shop_3d._hovered_id = ""
	_check(GameState.get_weapon_level("pistol") == 2, "armory upgrades the item shown in the panel")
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


## Fires one bullet at a still enemy and returns the damage it took.
func _shoot_enemy(enemy: Node3D, weapon: String, distance: float, side: float = 0.0, from_behind: bool = false) -> float:
	var facing := -enemy.global_transform.basis.z * (-1.0 if from_behind else 1.0)
	var lateral := facing.cross(Vector3.UP) * side
	var hp_before: float = enemy.hp
	var bullet := BULLET_SCENE.instantiate()
	_main.add_child(bullet)
	bullet.weapon = weapon
	bullet.setup(enemy.global_position + facing * distance + lateral + Vector3.UP * 0.8, -facing, 60.0, 10.0)
	await _ticks(15)
	return hp_before - enemy.hp


func _spawn_target(kind: int) -> Node3D:
	for e in _enemies():
		e.free()
	_main.player.global_position = Vector3(0.0, 0.0, 14.0)
	var enemy: Node3D = _main._spawn_infected(kind, Vector3(0.0, 0.0, 2.0))
	enemy.rotation.y = PI
	enemy.move_speed = 0.0
	enemy.max_hp = 2000.0
	enemy.hp = 2000.0
	await _ticks(2)
	return enemy


func _test_weapon_roles() -> void:
	await _prepare_arena()
	var enemy: Node3D = await _spawn_target(INFECTED.Kind.SHAMBLER)
	_check(is_equal_approx(await _shoot_enemy(enemy, "pistol", 3.0), 16.0), "centered pistol shots crit")
	_check(is_equal_approx(await _shoot_enemy(enemy, "pistol", 3.0, 0.25), 10.0), "off-center pistol shots do not crit")
	_check(await _shoot_enemy(enemy, "smg", 2.0) > await _shoot_enemy(enemy, "smg", 9.0) + 2.0, "SMG hits harder up close")
	_check(await _shoot_enemy(enemy, "shotgun", 2.0) > await _shoot_enemy(enemy, "shotgun", 8.0) + 2.0, "shotgun falls off with range")
	await _shoot_enemy(enemy, "lmg", 3.0)
	_check(enemy._slow_factor < 1.0, "LMG hits slow enemies")
	enemy = await _spawn_target(INFECTED.Kind.BRUTE)
	_check(is_equal_approx(await _shoot_enemy(enemy, "pistol", 3.0, 0.0, true), 16.0), "pistol crits armored enemies from behind")
	enemy.free()

	var player: Node3D = _main.player
	player.global_position = Vector3(0.0, 0.0, 6.0)
	GameState.scrap = 500
	_check(GameState.buy_weapon("shotgun") and GameState.equipped_weapon_id == "shotgun", "shotgun can be bought and equipped")
	GameState.buy_weapon("ar")
	for wid in ["pistol", "pistol", "pistol", "pistol", "ar"]:
		GameState.equipped_weapon_id = wid
		player._fire_weapon(GameState.get_weapon_stats(wid))
	_check(player._burst_shots == 0, "swapping to the rifle starts a fresh burst")
	GameState.equip_weapon("shotgun")
	var ammo := GameState.player_mag_ammo
	player._fire_weapon(GameState.get_weapon_stats("shotgun"))
	var pellets := 0
	for child in _main.get_children():
		if child.get("weapon") == "shotgun":
			pellets += 1
	_check(pellets == 8 and GameState.player_mag_ammo == ammo - 1, "one shell fires eight pellets")


func _test_armor_break() -> void:
	for kind in INFECTED.PLATE_MESHES:
		var enemy: Node3D = await _spawn_target(kind)
		var blocked: float = await _shoot_enemy(enemy, "ar", 3.0)
		enemy._charge_windup = 0.0
		_check(blocked < 6.0, "kind %d armor blocks frontal shots" % kind)
		var plate_before: float = enemy._plate_hp
		enemy.take_hit(10.0, Vector3.FORWARD, 1.0, true)
		_check(is_equal_approx(plate_before - enemy._plate_hp, 5.0), "piercing defenses wear kind %d armor" % kind)
		var mesh_name: String = INFECTED.PLATE_MESHES[kind][0]
		enemy.take_hit(enemy._plate_hp / 4.0 + 1.0, Vector3.FORWARD, 1.0, true, "launcher")
		_check(enemy._plate_hp == 0.0 and enemy.find_child(mesh_name, true, false) == null, "launcher breaks kind %d armor off" % kind)
		var hp_before: float = enemy.hp
		enemy.take_hit(10.0, enemy.global_transform.basis.z, 0.25)
		_check(is_equal_approx(hp_before - enemy.hp, 10.0), "kind %d takes full damage once broken" % kind)
		enemy.free()


func _test_perfect_dodge() -> void:
	var player: Node3D = _main.player
	await _prepare_arena()
	await _ticks(60)
	var hp := GameState.player_hp
	player.invuln_timer = 0.0
	player._start_jump()
	player.take_hit(5.0, false)
	_check(Engine.time_scale == 1.0, "acid puddles do not count as a perfect dodge")
	player.take_hit(20.0)
	_check(GameState.player_hp == hp and Engine.time_scale < 1.0, "a last-moment dodge slows time")
	_check(player._sword_combo_step == 2 and player._sword_cooldown == 0.0, "a perfect dodge readies the sword finisher")
	await get_tree().create_timer(0.8, true, false, true).timeout
	for i in range(60):
		await get_tree().process_frame
	_check(Engine.time_scale == 1.0, "time returns to normal")
	player.invuln_timer = 0.0
	player._start_jump()
	await _ticks(15)
	player.take_hit(20.0)
	_check(Engine.time_scale == 1.0, "a late dodge is not perfect")
	player.invuln_timer = 0.3
	player._start_jump()
	player.take_hit(20.0)
	_check(Engine.time_scale == 1.0, "damage immunity does not grant a perfect dodge")
	await _ticks(60)
	player.invuln_timer = 0.05
	player._start_jump()
	await _ticks(6)
	player.take_hit(20.0)
	_check(Engine.time_scale < 1.0, "a dodge counts once leftover immunity has expired")
	for i in range(60):
		await get_tree().process_frame


func _test_hit_stop() -> void:
	await _prepare_arena()
	for source in ["", "ar"]:
		var enemy: Node3D = await _spawn_target(INFECTED.Kind.BRUTE)
		enemy.take_hit(99999.0, Vector3.FORWARD, 1.0, true, source)
		_check((Engine.time_scale < 1.0) == (source != ""), "heavy kill hit-stop only follows the player's own hits (%s)" % ("defense" if source == "" else source))
		for i in range(40):
			await get_tree().process_frame
	await get_tree().physics_frame
	CombatFeel.hit_stop(0.06)
	var frozen_frames := 0
	while Engine.time_scale < 1.0 and frozen_frames < 30:
		await get_tree().process_frame
		frozen_frames += 1
	_check(frozen_frames >= 3 and frozen_frames <= 6, "a 60 ms hit-stop lasts about four frames (%d)" % frozen_frames)
	for i in range(30):
		await get_tree().process_frame
	var shocked: Node3D = await _spawn_target(INFECTED.Kind.BRUTE)
	shocked.take_hit(5.0, Vector3.FORWARD, 1.0, true, "ar")
	shocked.hp = 0.5
	shocked.apply_electric_shock(3.0, 500.0, 0.5)
	await _ticks(3)
	_check(not is_instance_valid(shocked) and Engine.time_scale == 1.0, "Shock Wire kills do not hit-stop")
	GameState.combat_intensity = 0.0
	CombatFeel.hit_stop(0.07)
	_check(Engine.time_scale == 1.0, "impact effects can be turned off")
	GameState.combat_intensity = 1.0


func _test_clear_during_death_fall() -> void:
	await _prepare_arena()
	for kind in [INFECTED.Kind.SHAMBLER, INFECTED.Kind.BLOATER]:
		_main._spawn_infected(kind, Vector3(0.0, 0.0, -9.0)).take_hit(99999.0, Vector3.FORWARD, 1.0, true)
	await _ticks(2)
	for body in get_tree().get_nodes_in_group("death_fx"):
		body.free()
	# The test runner fails on any engine error a leftover animation would log here.
	await _ticks(30)


func _test_adaptive_audio() -> void:
	await _prepare_arena()
	_check(_main._get_threat_level() == 0.0, "an empty street is calm")
	_main._spawn_infected(INFECTED.Kind.SHAMBLER, Vector3(0.0, 0.0, -9.0))
	var light: float = _main._get_threat_level()
	_main._spawn_infected(INFECTED.Kind.BEHEMOTH, Vector3(0.0, 0.0, -12.0))
	_check(light > 0.0 and light < 0.5 and _main._get_threat_level() == 1.0, "threat rises with the horde and peaks on a boss")
	_main.player.invuln_timer = 5.0
	for i in range(60):
		# A randomly placed pickup may heal the player.
		GameState.player_hp = GameState.player_max_hp * 0.2
		await _ticks(1)
	_check(AudioManager._low_health_duck > 0.9, "low health ducks the music")
	GameState.player_hp = GameState.player_max_hp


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
					var kind: int = {-1.5: INFECTED.Kind.JUGGERNAUT, 1.5: INFECTED.Kind.BRUTE}.get(offset, INFECTED.Kind.SHAMBLER)
					var spread := Vector3(offset, 0, 0) if absf(gate.x) < 1.0 else Vector3(0, 0, offset)
					_main._spawn_infected(kind, gate + spread)
			var arrived := {}
			var spawned := _enemies().size()
			for e in _enemies():
				e.collision_mask &= ~4
			for tick in range(PATH_TIMEOUT_TICKS):
				_main.player.global_position = goal
				_main.player.invuln_timer = 1.0
				await get_tree().physics_frame
				for e in _enemies():
					if e.global_position.distance_to(goal) < 2.4:
						arrived[e.get_instance_id()] = true
				if arrived.size() == spawned:
					break
			total += spawned
			stuck += spawned - arrived.size()
		_check(stuck == 0, "%s: %d of %d enemies reached the player" % [map_id, total - stuck, total])
