extends Node

const SFX_PATHS := {
	"gunshot": "res://assets/audio/sfx_gunshot.wav",
	"pistol_shot": "res://assets/audio/sfx_pistol_shot.wav",
	"smg_shot": "res://assets/audio/sfx_smg_shot.wav",
	"lmg_shot": "res://assets/audio/sfx_lmg_shot.wav",
	"shotgun_shot": "res://assets/audio/sfx_shotgun_shot.wav",
	"armor_break": "res://assets/audio/sfx_armor_break.wav",
	"armor_block": "res://assets/audio/sfx_armor_block.wav",
	"crit": "res://assets/audio/sfx_crit.wav",
	"perfect_dodge": "res://assets/audio/sfx_perfect_dodge.wav",
	"heartbeat": "res://assets/audio/sfx_heartbeat.wav",
	"call_runner": "res://assets/audio/sfx_call_runner.wav",
	"call_brute": "res://assets/audio/sfx_call_brute.wav",
	"call_spitter": "res://assets/audio/sfx_call_spitter.wav",
	"call_bloater": "res://assets/audio/sfx_call_bloater.wav",
	"call_juggernaut": "res://assets/audio/sfx_call_juggernaut.wav",
	"call_crusher": "res://assets/audio/sfx_call_crusher.wav",
	"launcher_shot": "res://assets/audio/sfx_launcher_shot.wav",
	"weapon_swap": "res://assets/audio/sfx_weapon_swap.wav",
	"weapon_upgrade": "res://assets/audio/sfx_weapon_upgrade.wav",
	"turret_shot": "res://assets/audio/sfx_turret_shot.wav",
	"gatling_shot": "res://assets/audio/sfx_gatling_shot.wav",
	"rocket_launch": "res://assets/audio/sfx_rocket_launch.wav",
	"laser_zap": "res://assets/audio/sfx_laser_zap.wav",
	"explosion": "res://assets/audio/sfx_explosion.wav",
	"acid_spit": "res://assets/audio/sfx_acid_spit.wav",
	"grenade_throw": "res://assets/audio/sfx_grenade_throw.wav",
	"grenade_bounce": "res://assets/audio/sfx_grenade_bounce.wav",
	"wood_hit": "res://assets/audio/sfx_wood_hit.wav",
	"cover_hit": "res://assets/audio/sfx_cover_hit.wav",
	"crate_spin": "res://assets/audio/sfx_crate_spin.wav",
	"crate_open": "res://assets/audio/sfx_crate_open.wav",
	"roll": "res://assets/audio/sfx_roll.wav",
	"hit": "res://assets/audio/sfx_hit.wav",
	"hit_2": "res://assets/audio/sfx_hit_2.wav",
	"shield_clang": "res://assets/audio/sfx_shield_clang.wav",
	"armor_clang": "res://assets/audio/sfx_armor_clang.wav",
	"brute_smash": "res://assets/audio/sfx_brute_smash.wav",
	"heavy_slam": "res://assets/audio/sfx_heavy_slam.wav",
	"wire_snag": "res://assets/audio/sfx_wire_snag.wav",
	"place": "res://assets/audio/sfx_place.wav",
	"pickup": "res://assets/audio/sfx_pickup.wav",
	"wave_horn": "res://assets/audio/sfx_wave_horn.wav",
	"wave_clear": "res://assets/audio/sfx_wave_clear.wav",
	"player_hurt": "res://assets/audio/sfx_player_hurt.wav",
	"zombie_groan": "res://assets/audio/sfx_zombie_groan.wav",
	"ui_click": "res://assets/audio/sfx_ui_click.wav",
	"empty": "res://assets/audio/sfx_empty.wav",
	"dry_fire": "res://assets/audio/sfx_dry_fire.wav",
	"low_ammo": "res://assets/audio/sfx_low_ammo.wav",
	"crusher_roar": "res://assets/audio/sfx_crusher_roar.wav",
	"behemoth_slam": "res://assets/audio/sfx_behemoth_slam.wav",
	"ricochet": "res://assets/audio/sfx_ricochet.wav",
	"reload_start": "res://assets/audio/sfx_reload_start.wav",
	"reload_done": "res://assets/audio/sfx_reload_done.wav",
	"reload_mag_out": "res://assets/audio/sfx_reload_mag_out.wav",
	"reload_mag_in": "res://assets/audio/sfx_reload_mag_in.wav",
	"reload_bolt_rack": "res://assets/audio/sfx_reload_bolt_rack.wav",
	"electric_shock": "res://assets/audio/sfx_electric_shock.wav",
	"electric_crackle": "res://assets/audio/sfx_electric_crackle.wav",
	"electric_break": "res://assets/audio/sfx_electric_break.wav",
	"heli_loop": "res://assets/audio/sfx_heli_loop.wav",
	"radio_chirp": "res://assets/audio/sfx_radio_chirp.wav",
	"radio_ptt_in": "res://assets/audio/sfx_radio_ptt_in.wav",
	"radio_ptt_out": "res://assets/audio/sfx_radio_ptt_out.wav",
	"radio_urgent_beep": "res://assets/audio/sfx_radio_urgent_beep.wav",
	"radio_static_bed": "res://assets/audio/sfx_radio_static_bed.wav",
}

const SFX_VARIANTS := {
	"hit": ["hit", "hit_2"],
}

const MUSIC_PATH := "res://assets/audio/music_survival.ogg"
const BASE_MUSIC_DB := -12.0
const THREAT_MUSIC_PATHS := ["res://assets/audio/music_threat_dread.ogg", "res://assets/audio/music_threat_drums.ogg"]
const LOW_HEALTH_RATIO := 0.30
const LOW_HEALTH_DUCK_DB := 8.0
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const VOICE_RADIO_BUS := "VoiceRadio"
const VOICE_COMMANDER_BUS := "VoiceCommander"

const VOICE_PRELOAD_PATHS := [
	"res://assets/audio/voices/intro_frost_1.ogg",
	"res://assets/audio/voices/intro_frost_2.ogg",
	"res://assets/audio/voices/intro_frost_3.ogg",
	"res://assets/audio/voices/intro_ruined_1.ogg",
	"res://assets/audio/voices/intro_ruined_2.ogg",
	"res://assets/audio/voices/intro_ruined_3.ogg",
	"res://assets/audio/voices/vance_armor_1.ogg",
	"res://assets/audio/voices/vance_armor_2.ogg",
	"res://assets/audio/voices/vance_count10_1.ogg",
	"res://assets/audio/voices/vance_count10_2.ogg",
	"res://assets/audio/voices/vance_count5_1.ogg",
	"res://assets/audio/voices/vance_count5_2.ogg",
	"res://assets/audio/voices/vance_def_1.ogg",
	"res://assets/audio/voices/vance_def_2.ogg",
	"res://assets/audio/voices/vance_equip_1.ogg",
	"res://assets/audio/voices/vance_equip_2.ogg",
	"res://assets/audio/voices/vance_supply_1.ogg",
	"res://assets/audio/voices/vance_supply_2.ogg",
	"res://assets/audio/voices/vance_wave_1.ogg",
	"res://assets/audio/voices/vance_wave_2.ogg",
	"res://assets/audio/voices/vance_wave_3.ogg",
	"res://assets/audio/voices/vance_wave_4.ogg",
	"res://assets/audio/voices/vance_wbuy_1.ogg",
	"res://assets/audio/voices/vance_wbuy_2.ogg",
	"res://assets/audio/voices/vance_wbuy_3.ogg",
	"res://assets/audio/voices/vance_wupg_1.ogg",
	"res://assets/audio/voices/vance_wupg_2.ogg",
	"res://assets/audio/voices/vance_wupg_3.ogg",
]

signal voice_started(duration: float, emotion: String)
signal voice_finished

var _sfx_streams: Dictionary = {}
var _voice_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_index: int = 0
var _music_player: AudioStreamPlayer
var _heli_player: AudioStreamPlayer
var _threat_players: Array[AudioStreamPlayer] = []
var _threat_target: float = 0.0
var _threat: float = 0.0
var _low_health_duck: float = 0.0
var _heartbeat_t: float = 0.0
var _voice_player: AudioStreamPlayer
var _voice_radio_player: AudioStreamPlayer
var _voice_commander_player: AudioStreamPlayer
var _radio_static_player: AudioStreamPlayer
var _heli_active: bool = false
var _heli_base_db: float = -9.0
var _last_played_ms: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _audio_unlocked: bool = not OS.has_feature("web")

# Voice comms state & DSP metering
var _voice_active: bool = false
var _voice_pending_play: bool = false
var _voice_mode: String = "commander"
var _voice_emotion: String = "tactical"
var _voice_base_db: float = 1.2
var _voice_elapsed: float = 0.0
var _voice_duration: float = 0.0
var _voice_play_squelch_on_end: bool = true
var _voice_duck_amount: float = 0.0
var _voice_activity_smooth: float = 0.0
var _voice_token: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_setup_voice_buses()

	for key in SFX_PATHS.keys():
		var stream := load(SFX_PATHS[key])
		if stream:
			_sfx_streams[key] = stream

	for vpath in VOICE_PRELOAD_PATHS:
		_load_voice_stream(vpath)

	var sfx_bus := _resolve_bus(SFX_BUS)
	var music_bus := _resolve_bus(MUSIC_BUS)
	var radio_bus := _resolve_bus(VOICE_RADIO_BUS)
	var cmd_bus := _resolve_bus(VOICE_COMMANDER_BUS)

	for i in range(24):
		var p := AudioStreamPlayer.new()
		p.bus = sfx_bus
		p.max_polyphony = 1
		add_child(p)
		_sfx_pool.append(p)

	_music_player = AudioStreamPlayer.new()
	var music_stream := load(MUSIC_PATH)
	if music_stream is AudioStreamOggVorbis:
		music_stream.loop = true
	_music_player.stream = music_stream
	_music_player.bus = music_bus
	_music_player.volume_db = BASE_MUSIC_DB
	_music_player.autoplay = false
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	for path in THREAT_MUSIC_PATHS:
		var layer := AudioStreamPlayer.new()
		var layer_stream := load(path) as AudioStreamOggVorbis
		layer_stream.loop = true
		layer.stream = layer_stream
		layer.bus = music_bus
		layer.volume_db = -80.0
		add_child(layer)
		_threat_players.append(layer)

	_heli_player = AudioStreamPlayer.new()
	var heli_stream: AudioStream = _sfx_streams.get("heli_loop", null)
	if heli_stream is AudioStreamWAV:
		(heli_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(heli_stream as AudioStreamWAV).loop_begin = 0
		(heli_stream as AudioStreamWAV).loop_end = int(22050 * 2.0)
	_heli_player.stream = heli_stream
	_heli_player.bus = sfx_bus
	_heli_player.volume_db = -9.0
	_heli_player.autoplay = false
	_heli_player.finished.connect(_on_heli_finished)
	add_child(_heli_player)

	_voice_radio_player = AudioStreamPlayer.new()
	_voice_radio_player.bus = radio_bus
	_voice_radio_player.autoplay = false
	_voice_radio_player.finished.connect(_on_voice_finished.bind(_voice_radio_player))
	add_child(_voice_radio_player)

	_voice_commander_player = AudioStreamPlayer.new()
	_voice_commander_player.bus = cmd_bus
	_voice_commander_player.autoplay = false
	_voice_commander_player.finished.connect(_on_voice_finished.bind(_voice_commander_player))
	add_child(_voice_commander_player)

	_voice_player = _voice_commander_player

	_radio_static_player = AudioStreamPlayer.new()
	var static_stream: AudioStream = _sfx_streams.get("radio_static_bed", null)
	if static_stream is AudioStreamWAV:
		(static_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(static_stream as AudioStreamWAV).loop_begin = 0
		(static_stream as AudioStreamWAV).loop_end = int(22050 * 1.5)
	_radio_static_player.stream = static_stream
	_radio_static_player.bus = radio_bus
	_radio_static_player.volume_db = -25.0
	_radio_static_player.autoplay = false
	add_child(_radio_static_player)

	GameState.stats_changed.connect(_sync_mute_state)
	apply_volume_settings()
	_start_music_deferred()


func _resolve_bus(bus_name: String) -> String:
	return bus_name if AudioServer.get_bus_index(bus_name) != -1 else "Master"


func _setup_voice_buses() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) == -1:
		var m_idx := AudioServer.bus_count
		AudioServer.add_bus(m_idx)
		AudioServer.set_bus_name(m_idx, MUSIC_BUS)
		AudioServer.set_bus_send(m_idx, "Master")

	if AudioServer.get_bus_index(SFX_BUS) == -1:
		var s_idx := AudioServer.bus_count
		AudioServer.add_bus(s_idx)
		AudioServer.set_bus_name(s_idx, SFX_BUS)
		AudioServer.set_bus_send(s_idx, "Master")

	# Tactical Aviation / VHF Radio Bus (HP + LP Vocal Presence + Gentle Drive + Limiter)
	if AudioServer.get_bus_index(VOICE_RADIO_BUS) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, VOICE_RADIO_BUS)
		AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(idx, 0.5)

		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 320.0
		hp.resonance = 0.5
		AudioServer.add_bus_effect(idx, hp)

		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 3800.0
		lp.resonance = 0.55
		AudioServer.add_bus_effect(idx, lp)

		var dist := AudioEffectDistortion.new()
		dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		dist.drive = 0.14
		dist.pre_gain = 2.5
		dist.post_gain = 1.0
		AudioServer.add_bus_effect(idx, dist)

		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -1.0
		lim.threshold_db = -2.0
		AudioServer.add_bus_effect(idx, lim)

	# Close-Mic Field Commander Headset Bus (Warm clarity + peak limiter)
	if AudioServer.get_bus_index(VOICE_COMMANDER_BUS) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, VOICE_COMMANDER_BUS)
		AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(idx, 0.5)

		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 120.0
		hp.resonance = 0.5
		AudioServer.add_bus_effect(idx, hp)

		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -1.0
		lim.threshold_db = -2.0
		AudioServer.add_bus_effect(idx, lim)


func _process(delta: float) -> void:
	var target_duck := 1.0 if (_voice_active and not GameState.muted and GameState.sfx_volume > 0.01) else 0.0
	var duck_speed := 14.0 if target_duck > _voice_duck_amount else 5.0
	var prev_duck := _voice_duck_amount
	_voice_duck_amount = lerpf(_voice_duck_amount, target_duck, minf(1.0, delta * duck_speed))
	if absf(_voice_duck_amount - prev_duck) > 0.002:
		apply_volume_settings()

	_update_adaptive_mix(delta)

	if _voice_active:
		_voice_elapsed += delta
		var bus_name := VOICE_RADIO_BUS if _voice_mode == "radio" else VOICE_COMMANDER_BUS
		var bus_idx := AudioServer.get_bus_index(bus_name)
		var peak_norm := 0.0
		if bus_idx != -1 and not GameState.muted:
			var peak_db := AudioServer.get_bus_peak_volume_left_db(bus_idx, 0)
			if peak_db > -60.0:
				peak_norm = clampf((peak_db + 38.0) / 34.0, 0.0, 1.0)
		# Fallback expressive syllable-cadence envelope (works smoothly even on muted/headless/dummy audio)
		if peak_norm < 0.04 and _voice_player and _voice_player.playing:
			var rate := 13.5 if (_voice_emotion == "urgent" or _voice_emotion == "intense") else (11.2 if _voice_emotion == "hyped" else 9.4)
			var syll := 0.5 + 0.5 * sin(_voice_elapsed * rate)
			var mod := 0.55 + 0.45 * sin(_voice_elapsed * 4.3 + 0.7)
			peak_norm = clampf(0.22 + syll * mod * 0.68, 0.0, 1.0)
		_voice_activity_smooth = lerpf(_voice_activity_smooth, peak_norm, minf(1.0, delta * 22.0))
	else:
		_voice_activity_smooth = lerpf(_voice_activity_smooth, 0.0, minf(1.0, delta * 14.0))


func set_threat(level: float) -> void:
	_threat_target = clampf(level, 0.0, 1.0)


func _update_adaptive_mix(delta: float) -> void:
	_threat = move_toward(_threat, _threat_target, delta * (0.6 if _threat_target > _threat else 0.25))
	var hurt := GameState.phase == GameState.Phase.PLAYING and GameState.player_hp > 0.0 and GameState.player_hp < GameState.player_max_hp * LOW_HEALTH_RATIO
	var prev_duck := _low_health_duck
	_low_health_duck = move_toward(_low_health_duck, 1.0 if hurt else 0.0, delta * 2.5)
	if not is_equal_approx(prev_duck, _low_health_duck):
		apply_volume_settings()
	_heartbeat_t -= delta
	if hurt and _heartbeat_t <= 0.0:
		_heartbeat_t = 0.95
		play_sfx("heartbeat", -3.0, 0.0)

	for i in range(_threat_players.size()):
		var layer := _threat_players[i]
		if not _music_player.playing:
			layer.stop()
			continue
		if not layer.playing:
			layer.play(_music_player.get_playback_position())
		# The dread layer fades in first, the drums from half threat upwards.
		var gain := clampf(_threat * 2.0, 0.0, 1.0) if i == 0 else clampf(_threat * 2.0 - 1.0, 0.0, 1.0)
		layer.volume_db = _music_player.volume_db - 3.0 + linear_to_db(maxf(gain, 0.0001))


func _sync_mute_state() -> void:
	apply_volume_settings()
	if GameState.muted:
		if _music_player and _music_player.playing:
			_music_player.stop()
		if _heli_player and _heli_player.playing:
			_heli_player.stop()
		stop_voice(false)
		_stop_all_sfx()


func _stop_all_sfx() -> void:
	for p in _sfx_pool:
		if is_instance_valid(p) and p.playing:
			p.stop()


func _start_music_deferred() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if _audio_unlocked:
		_ensure_music_playing()


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.is_pressed():
			_unlock_audio()


func _unlock_audio() -> void:
	var was_unlocked := _audio_unlocked
	_audio_unlocked = true
	_ensure_music_playing()
	if not was_unlocked and _heli_active and _heli_player and not _heli_player.playing:
		if not GameState.muted and GameState.sfx_volume > 0.01:
			_heli_player.play()
	if _voice_active and _voice_pending_play and _voice_player and not _voice_player.playing:
		if not GameState.muted and GameState.sfx_volume > 0.01:
			_voice_pending_play = false
			_voice_player.play()


func _ensure_music_playing() -> void:
	if not _audio_unlocked:
		return
	if _music_player and _music_player.stream and not GameState.muted and GameState.music_volume > 0.01:
		if not _music_player.playing:
			_music_player.play()


func _on_music_finished() -> void:
	if _audio_unlocked and _music_player and not GameState.muted and GameState.music_volume > 0.01 and is_inside_tree():
		_music_player.play()


func _on_heli_finished() -> void:
	if _audio_unlocked and _heli_active and _heli_player and not GameState.muted and GameState.sfx_volume > 0.01 and is_inside_tree():
		_heli_player.play()


func apply_volume_settings() -> void:
	for bname in [MUSIC_BUS, SFX_BUS, VOICE_RADIO_BUS, VOICE_COMMANDER_BUS]:
		var bidx := AudioServer.get_bus_index(bname)
		if bidx != -1:
			AudioServer.set_bus_mute(bidx, GameState.muted)

	var sv := clampf(GameState.sfx_volume, 0.0, 1.0)
	if _music_player:
		var mv := clampf(GameState.music_volume, 0.0, 1.0)
		if mv <= 0.01 or GameState.muted:
			if _music_player.playing:
				_music_player.stop()
		else:
			_music_player.volume_db = BASE_MUSIC_DB - (_voice_duck_amount * 9.0) - (_low_health_duck * LOW_HEALTH_DUCK_DB) + linear_to_db(mv)
	if _heli_player and _heli_active:
		if sv <= 0.01 or GameState.muted:
			if _heli_player.playing:
				_heli_player.stop()
		else:
			_heli_player.volume_db = _heli_base_db - (_voice_duck_amount * 8.5) + linear_to_db(sv)
	if _voice_player and _voice_active:
		if sv <= 0.01 or GameState.muted:
			stop_voice(false)
		else:
			_voice_player.volume_db = _voice_base_db + linear_to_db(sv)
	if _radio_static_player and _radio_static_player.playing:
		if sv <= 0.01 or GameState.muted:
			_radio_static_player.stop()
		else:
			_radio_static_player.volume_db = -25.0 + linear_to_db(sv)


func set_music_volume(linear: float) -> void:
	GameState.music_volume = clampf(linear, 0.0, 1.0)
	apply_volume_settings()
	if not GameState.muted and GameState.music_volume > 0.01:
		_ensure_music_playing()
	GameState.save_records()


func set_sfx_volume(linear: float) -> void:
	GameState.sfx_volume = clampf(linear, 0.0, 1.0)
	apply_volume_settings()
	GameState.save_records()


func start_heli_loop(volume_db: float = -9.0) -> void:
	_heli_active = true
	_heli_base_db = volume_db
	if _heli_player == null or _heli_player.stream == null:
		return
	if GameState.muted or GameState.sfx_volume <= 0.01:
		return
	_heli_player.volume_db = _heli_base_db - (_voice_duck_amount * 8.5) + linear_to_db(clampf(GameState.sfx_volume, 0.01, 1.0))
	if not _heli_player.playing:
		_heli_player.play()


func set_heli_loop_volume(volume_db: float) -> void:
	_heli_base_db = volume_db
	if _heli_player and _heli_active and not GameState.muted and GameState.sfx_volume > 0.01:
		_heli_player.volume_db = _heli_base_db - (_voice_duck_amount * 8.5) + linear_to_db(clampf(GameState.sfx_volume, 0.01, 1.0))


func stop_heli_loop() -> void:
	_heli_active = false
	if _heli_player and _heli_player.playing:
		_heli_player.stop()


func set_muted(mute: bool) -> void:
	GameState.muted = mute
	apply_volume_settings()
	if _music_player:
		if mute:
			_music_player.stop()
			_stop_all_sfx()
			stop_voice(false)
			if _heli_player and _heli_player.playing:
				_heli_player.stop()
		else:
			if _audio_unlocked and GameState.music_volume > 0.01 and not _music_player.playing:
				_music_player.play()
			if _heli_active and _heli_player and GameState.sfx_volume > 0.01 and not _heli_player.playing:
				_heli_player.play()
	GameState.save_records()


func _load_voice_stream(voice_path: String) -> AudioStream:
	if voice_path == "":
		return null
	if _voice_cache.has(voice_path):
		return _voice_cache[voice_path]
	var stream := load(voice_path) as AudioStream
	if stream:
		_voice_cache[voice_path] = stream
	return stream


func get_voice_duration(voice_path: String, pitch_scale: float = 1.0) -> float:
	var stream := _load_voice_stream(voice_path)
	if stream == null:
		return 2.6
	return maxf(0.6, stream.get_length() / maxf(0.5, pitch_scale))


func play_voice_line(voice_path: String, profile: Dictionary = {}) -> float:
	var mode := String(profile.get("mode", "commander"))
	var emotion := String(profile.get("emotion", "tactical"))
	var base_db := float(profile.get("volume_db", 1.5 if mode == "radio" else 1.2))
	var pitch_scale := float(profile.get("pitch_scale", 1.0))
	var play_ptt := bool(profile.get("ptt", true))
	var play_squelch := bool(profile.get("squelch", true))

	# Subtle emotion-driven prosody modulation (cadence / pitch nuance)
	if not profile.has("pitch_scale"):
		match emotion:
			"urgent":
				pitch_scale = 1.04
			"intense":
				pitch_scale = 1.06
			"hyped":
				pitch_scale = 1.02
			"proud":
				pitch_scale = 0.99
			_:
				pitch_scale = 1.0

	var stream := _load_voice_stream(voice_path)
	var est_dur := (stream.get_length() / maxf(0.5, pitch_scale)) if stream else 2.8

	# Cleanly interrupt any previous transmission
	stop_voice(false)

	_voice_token += 1
	var my_token := _voice_token
	_voice_mode = mode
	_voice_emotion = emotion
	_voice_base_db = base_db
	_voice_elapsed = 0.0
	_voice_duration = est_dur
	_voice_play_squelch_on_end = play_squelch

	if GameState.muted or GameState.sfx_volume <= 0.01 or stream == null:
		voice_started.emit(est_dur, emotion)
		return est_dur

	# Play tactical radio PTT click-in (and urgent alert double-beep on urgent/intense lines)
	if play_ptt:
		if emotion == "urgent" or emotion == "intense":
			play_sfx("radio_urgent_beep", -9.0, 0.02)
		var ptt_pitch := 0.08 if (emotion == "urgent" or emotion == "intense") else (0.04 if emotion == "hyped" else -0.02)
		play_sfx("radio_ptt_in", -8.5 if mode == "radio" else -11.0, 0.03, 0, ptt_pitch)

	var sv := clampf(GameState.sfx_volume, 0.01, 1.0)
	_voice_player = _voice_radio_player if mode == "radio" else _voice_commander_player
	_voice_player.stream = stream
	_voice_player.pitch_scale = pitch_scale
	_voice_player.volume_db = base_db + linear_to_db(sv)
	_voice_active = true
	_voice_pending_play = true
	apply_volume_settings()

	if mode == "radio" and _radio_static_player and _radio_static_player.stream:
		_radio_static_player.volume_db = -25.0 + linear_to_db(sv)
		if not _radio_static_player.playing:
			_radio_static_player.play()

	# Tiny 55ms delay after PTT click so the mechanical switch precedes speech naturally
	var start_delay := 0.055 if play_ptt else 0.0
	if start_delay > 0.0 and is_inside_tree():
		get_tree().create_timer(start_delay, true, false, true).timeout.connect(func():
			if not is_inside_tree() or my_token != _voice_token or not _voice_active:
				return
			if GameState.muted or GameState.sfx_volume <= 0.01:
				stop_voice(false)
				return
			if _audio_unlocked:
				_voice_pending_play = false
				_voice_player.play()
		)
	else:
		if _audio_unlocked:
			_voice_pending_play = false
			_voice_player.play()

	voice_started.emit(est_dur + start_delay, emotion)
	return est_dur + start_delay


func stop_voice(play_squelch: bool = false) -> void:
	var was_active := _voice_active
	_voice_token += 1
	_voice_active = false
	_voice_pending_play = false
	_voice_play_squelch_on_end = false
	if _voice_radio_player and _voice_radio_player.playing:
		_voice_radio_player.stop()
	if _voice_commander_player and _voice_commander_player.playing:
		_voice_commander_player.stop()
	if _radio_static_player and _radio_static_player.playing:
		_radio_static_player.stop()
	if was_active:
		if play_squelch and not GameState.muted and GameState.sfx_volume > 0.01:
			play_sfx("radio_ptt_out", -9.5 if _voice_mode == "radio" else -12.5, 0.04)
		voice_finished.emit()


func _on_voice_finished(player_ref: AudioStreamPlayer = null) -> void:
	if not _voice_active:
		return
	if player_ref != null and player_ref != _voice_player:
		return
	var do_squelch := _voice_play_squelch_on_end
	var mode := _voice_mode
	_voice_active = false
	_voice_pending_play = false
	if _radio_static_player and _radio_static_player.playing:
		_radio_static_player.stop()
	if do_squelch and not GameState.muted and GameState.sfx_volume > 0.01:
		play_sfx("radio_ptt_out", -9.5 if mode == "radio" else -12.5, 0.04)
	voice_finished.emit()


func is_voice_playing() -> bool:
	return _voice_active


func get_voice_activity() -> float:
	return _voice_activity_smooth


func get_voice_emotion() -> String:
	return _voice_emotion


func _acquire_pool_player() -> AudioStreamPlayer:
	var n := _sfx_pool.size()
	for step in range(n):
		var idx := (_pool_index + step) % n
		var cand := _sfx_pool[idx]
		if not cand.playing:
			_pool_index = (idx + 1) % n
			return cand
	var stolen := _sfx_pool[_pool_index]
	_pool_index = (_pool_index + 1) % n
	return stolen


func play_sfx(sfx_name: String, volume_db: float = -4.0, pitch_jitter: float = 0.05, min_interval_ms: int = 0, pitch_offset: float = 0.0) -> void:
	if GameState.muted or GameState.sfx_volume <= 0.01:
		return

	if min_interval_ms > 0:
		var now := Time.get_ticks_msec()
		var last := int(_last_played_ms.get(sfx_name, 0))
		if now - last < min_interval_ms:
			return
		_last_played_ms[sfx_name] = now

	var resolved_name := sfx_name
	if SFX_VARIANTS.has(sfx_name):
		var variants: Array = SFX_VARIANTS[sfx_name]
		if not variants.is_empty():
			resolved_name = String(variants[_rng.randi_range(0, variants.size() - 1)])

	var stream: AudioStream = _sfx_streams.get(resolved_name, null)
	if stream == null:
		return

	var player: AudioStreamPlayer = _acquire_pool_player()
	player.stream = stream
	player.volume_db = volume_db + linear_to_db(clampf(GameState.sfx_volume, 0.01, 1.0))
	var base_pitch := maxf(0.4, 1.0 + pitch_offset)
	player.pitch_scale = base_pitch + (_rng.randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0)
	player.play()
