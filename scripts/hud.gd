extends Node

signal start_game_pressed
signal skip_intro_pressed
signal start_wave_now_pressed
signal upgrade_chosen(upgrade_id: String)
signal open_armory_pressed
signal restart_pressed
signal go_to_menu_pressed
signal toggle_pause_pressed
signal shop_primary_pressed
signal shop_secondary_pressed
signal shop_prep_pressed
signal shop_next_wave_pressed

const SHOP_PAD_HINT := "[D-Pad L/R]: Browse | [A]: Buy / Equip | [Y]: Upgrade | [X]: Ammo | [D-Pad Up]: Repair | [B]: Prep | [Back]: Start Wave"
const PAD_COMBAT_HINT := "L-Stick: Move (click: Run) | R-Stick: Aim | RT / A: Shoot | LB: Frag | RB: Slash | B: Jump | X: Reload | Y: Swap | Start: Pause"
const PAD_PREP_HINT := "PREP — [D-Pad L/R]: Pick Trap/Turret | [RT / A]: Place | [B]: Cancel | [D-Pad Up]: 3D Shop | [D-Pad Down]: Salvage | [Back]: Start Wave"
const STRAGGLER_MARKERS_SCRIPT := preload("res://scripts/straggler_markers.gd")
const FONT_BOLD := preload("res://assets/fonts/ui_bold.tres")
const FONT_REGULAR := preload("res://assets/fonts/ui_regular.tres")
const ONBOARDING_SCRIPT := preload("res://scripts/onboarding_screen.gd")

@onready var hud_layer: CanvasLayer = $HUDLayer
@onready var modal_layer: CanvasLayer = $ModalLayer

# HUD controls
@onready var hp_bar: ProgressBar = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/HpRow/HpBar
@onready var hp_value_label: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/HpRow/HpValue
@onready var scrap_label: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/ScrapRow/ScrapLabel
@onready var primary_slot_btn: Button = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/PrimarySlotBtn
@onready var primary_slot_tag: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/PrimarySlotBtn/HBox/SlotTag
@onready var primary_slot_icon: TextureRect = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/PrimarySlotBtn/HBox/WeaponIcon
@onready var primary_slot_label: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/PrimarySlotBtn/HBox/WeaponLabel
@onready var primary_slot_ammo: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/PrimarySlotBtn/HBox/AmmoLabel
@onready var secondary_slot_btn: Button = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/SecondarySlotBtn
@onready var secondary_slot_tag: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/SecondarySlotBtn/HBox/SlotTag
@onready var secondary_slot_icon: TextureRect = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/SecondarySlotBtn/HBox/WeaponIcon
@onready var secondary_slot_label: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/SecondarySlotBtn/HBox/WeaponLabel
@onready var secondary_slot_ammo: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/WeaponSlotsBox/SecondarySlotBtn/HBox/AmmoLabel
@onready var ammo_bar: ProgressBar = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/AmmoRow/AmmoBar
@onready var ammo_value_label: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/AmmoRow/AmmoValue
@onready var roll_bar: ProgressBar = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/RollRow/RollBar
@onready var roll_status_label: Label = $HUDLayer/SafeMargin/Root/TopRow/StatsPanel/StatsVBox/RollRow/RollStatus

@onready var wave_label: Label = $HUDLayer/SafeMargin/Root/TopRow/WavePanel/WaveVBox/WaveTitleRow/WaveLabel
@onready var wave_sub_label: Label = $HUDLayer/SafeMargin/Root/TopRow/WavePanel/WaveVBox/WaveSubLabel
@onready var prep_btns_row: HBoxContainer = $HUDLayer/SafeMargin/Root/TopRow/WavePanel/WaveVBox/PrepBtnsRow
@onready var start_wave_btn: Button = $HUDLayer/SafeMargin/Root/TopRow/WavePanel/WaveVBox/PrepBtnsRow/StartWaveBtn
@onready var prep_armory_btn: Button = $HUDLayer/SafeMargin/Root/TopRow/WavePanel/WaveVBox/PrepBtnsRow/PrepArmoryBtn

@onready var score_label: Label = $HUDLayer/SafeMargin/Root/TopRow/RightStatsBox/ScoreLabel
@onready var kills_label: Label = $HUDLayer/SafeMargin/Root/TopRow/RightStatsBox/KillsLabel
@onready var turret_cap_label: Label = $HUDLayer/SafeMargin/Root/TopRow/RightStatsBox/TurretCapLabel
@onready var defenses_label: Label = $HUDLayer/SafeMargin/Root/TopRow/RightStatsBox/DefensesLabel

@onready var boss_panel: PanelContainer = $HUDLayer/SafeMargin/Root/TopCenterStack/BossCenter/BossPanel
@onready var boss_name_label: Label = $HUDLayer/SafeMargin/Root/TopCenterStack/BossCenter/BossPanel/BossVBox/BossHeaderRow/BossNameLabel
@onready var boss_hp_label: Label = $HUDLayer/SafeMargin/Root/TopCenterStack/BossCenter/BossPanel/BossVBox/BossHeaderRow/BossHpLabel
@onready var boss_hp_bar: ProgressBar = $HUDLayer/SafeMargin/Root/TopCenterStack/BossCenter/BossPanel/BossVBox/BossHpBar
@onready var toast_label: Label = $HUDLayer/SafeMargin/Root/TopCenterStack/CenterBanner/ToastLabel

@onready var build_status_label: Label = $HUDLayer/SafeMargin/Root/BottomDock/BuildStatusLabel
@onready var build_hbox: HBoxContainer = $HUDLayer/SafeMargin/Root/BottomDock/BuildPanel/BuildHBox
@onready var hint_label: Label = $HUDLayer/SafeMargin/Root/BottomDock/HintLabel

# Modal panels
@onready var title_overlay: Control = $ModalLayer/ModalSafe/TitleOverlay
@onready var map_buttons_row: HBoxContainer = $ModalLayer/ModalSafe/TitleOverlay/TitleCard/TitleVBox/MapSelectBox/MapButtonsRow
@onready var map_desc_label: Label = $ModalLayer/ModalSafe/TitleOverlay/TitleCard/TitleVBox/MapSelectBox/MapDescLabel
@onready var character_buttons_row: HBoxContainer = $ModalLayer/ModalSafe/TitleOverlay/TitleCard/TitleVBox/SurvivorSelectBox/SurvivorRow/CharacterButtonsRow
@onready var skin_buttons_row: HBoxContainer = $ModalLayer/ModalSafe/TitleOverlay/TitleCard/TitleVBox/SurvivorSelectBox/SurvivorRow/SkinButtonsRow
@onready var survivor_desc_label: Label = $ModalLayer/ModalSafe/TitleOverlay/TitleCard/TitleVBox/SurvivorSelectBox/SurvivorDescLabel
@onready var title_best_label: Label = $ModalLayer/ModalSafe/TitleOverlay/TitleCard/TitleVBox/BestRecordLabel
@onready var deploy_btn: Button = $ModalLayer/ModalSafe/TitleOverlay/TitleCard/TitleVBox/DeployBtn

@onready var upgrade_overlay: Control = $ModalLayer/ModalSafe/UpgradeOverlay
@onready var upgrade_title: Label = $ModalLayer/ModalSafe/UpgradeOverlay/UpgradePanel/UpgradeVBox/HeaderRow/UpgradeTitle
@onready var modal_scrap_lbl: Label = $ModalLayer/ModalSafe/UpgradeOverlay/UpgradePanel/UpgradeVBox/HeaderRow/ModalScrapLbl
@onready var upgrade_subtitle: Label = $ModalLayer/ModalSafe/UpgradeOverlay/UpgradePanel/UpgradeVBox/PerkPanel/UpgradeSub
@onready var upgrade_cards_row: HBoxContainer = $ModalLayer/ModalSafe/UpgradeOverlay/UpgradePanel/UpgradeVBox/PerkPanel/CardsRow


# 3D Shop minimal HUD overlay
@onready var shop_overlay: Control = $ModalLayer/ModalSafe/ShopOverlay
@onready var shop_hp_label: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopTopVBox/ShopTopRow/ShopResPanel/ShopResRow/ShopHpLabel
@onready var shop_scrap_label: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopTopVBox/ShopTopRow/ShopResPanel/ShopResRow/ShopScrapLabel
@onready var shop_title_label: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopTopVBox/ShopTopRow/ShopHeaderBox/ShopTitleLabel
@onready var shop_feedback_label: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopTopVBox/ShopTopRow/ShopHeaderBox/ShopFeedbackLabel
@onready var shop_ammo_btn: Button = $ModalLayer/ModalSafe/ShopOverlay/ShopTopVBox/ShopTopRow/ShopUtilRow/ShopAmmoBtn
@onready var shop_repair_btn: Button = $ModalLayer/ModalSafe/ShopOverlay/ShopTopVBox/ShopTopRow/ShopUtilRow/ShopRepairBtn
@onready var soldier_comms_panel: PanelContainer = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/SoldierCommsRow/SoldierCommsPanel
@onready var comms_live_dot: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/SoldierCommsRow/SoldierCommsPanel/CommsHBox/CommsTextVBox/CommsHeaderRow/CommsLiveDot
@onready var comms_tag_lbl: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/SoldierCommsRow/SoldierCommsPanel/CommsHBox/CommsTextVBox/CommsHeaderRow/CommsTagLbl
@onready var comms_body_lbl: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/SoldierCommsRow/SoldierCommsPanel/CommsHBox/CommsTextVBox/CommsBodyLbl
@onready var shop_item_icon: TextureRect = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopItemIcon
@onready var shop_item_name: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopItemInfo/ShopItemTitleRow/ShopItemName
@onready var shop_item_tag: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopItemInfo/ShopItemTitleRow/ShopItemTag
@onready var shop_item_stats: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopItemInfo/ShopItemStats
@onready var shop_item_desc: Label = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopItemInfo/ShopItemDesc
@onready var shop_primary_btn: Button = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopActionsRow/ShopPrimaryBtn
@onready var shop_secondary_btn: Button = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopActionsRow/ShopSecondaryBtn
@onready var shop_prep_btn: Button = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopActionsRow/ShopPrepBtn
@onready var shop_next_wave_btn: Button = $ModalLayer/ModalSafe/ShopOverlay/ShopBottomDock/ShopBottomPanel/ShopBottomRow/ShopActionsRow/ShopNextWaveBtn

@onready var pause_overlay: Control = $ModalLayer/ModalSafe/PauseOverlay
@onready var audio_toggle_btn: Button = $ModalLayer/ModalSafe/PauseOverlay/PauseCard/PauseVBox/SettingsPanel/SettingsVBox/AudioRow/AudioToggleBtn
@onready var shake_toggle_btn: Button = $ModalLayer/ModalSafe/PauseOverlay/PauseCard/PauseVBox/SettingsPanel/SettingsVBox/ShakeRow/ShakeToggleBtn
@onready var noir_toggle_btn: Button = $ModalLayer/ModalSafe/PauseOverlay/PauseCard/PauseVBox/SettingsPanel/SettingsVBox/NoirRow/NoirToggleBtn
@onready var resume_btn: Button = $ModalLayer/ModalSafe/PauseOverlay/PauseCard/PauseVBox/ResumeBtn
@onready var pause_restart_btn: Button = $ModalLayer/ModalSafe/PauseOverlay/PauseCard/PauseVBox/PauseRestartBtn
@onready var pause_menu_btn: Button = $ModalLayer/ModalSafe/PauseOverlay/PauseCard/PauseVBox/PauseMenuBtn
@onready var offload_btn: Button = $ModalLayer/ModalSafe/PauseOverlay/PauseCard/PauseVBox/OffloadBtn

@onready var gameover_overlay: Control = $ModalLayer/ModalSafe/GameOverOverlay
@onready var gameover_stats_label: Label = $ModalLayer/ModalSafe/GameOverOverlay/OverCard/OverVBox/OverStatsLabel
@onready var gameover_record_label: Label = $ModalLayer/ModalSafe/GameOverOverlay/OverCard/OverVBox/OverRecordLabel
@onready var redeploy_btn: Button = $ModalLayer/ModalSafe/GameOverOverlay/OverCard/OverVBox/RedeployBtn

var _onboarding_screen: Control = null
var _intro_overlay: Control = null
var _intro_zone_lbl: Label = null
var _intro_speaker_lbl: Label = null
var _intro_live_dot: Label = null
var _intro_text_lbl: Label = null
var _intro_eq_bars: Array[ColorRect] = []
var _intro_voice_emotion: String = "tactical"
var _intro_type_elapsed: float = 0.0
var _intro_type_duration: float = 0.0

var _comms_eq_bars: Array[ColorRect] = []
var _comms_voice_emotion: String = "tactical"
var _comms_voice_accent: Color = Color(0.45, 0.94, 0.56)
var _comms_type_elapsed: float = 0.0
var _comms_type_duration: float = 0.0
var _voice_viz_time: float = 0.0

var _toast_timer: float = 0.0
var _shop_feedback_timer: float = 0.0
var _comms_panel_style: StyleBoxFlat = null
var _comms_pop_tween: Tween = null
var _player_ref: Node = null
var _shop_ref: Node = null
var _hotbar_slots: Dictionary = {} # gear_id -> {btn, title, sub, icon}
var _map_cards: Dictionary = {} # map_id -> {btn, title, tag, badge}
var _character_cards: Dictionary = {} # char_id -> {btn, title, tag, badge}
var _skin_cards: Dictionary = {} # skin_id -> {btn, name}
var _salvage_btn: Button = null
var _perk_input_lock: float = 0.0
var _perk_choice_ids: Array[String] = []
var _ammo_fill_style: StyleBoxFlat = null
var _roll_fill_style: StyleBoxFlat = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud_layer.process_mode = Node.PROCESS_MODE_PAUSABLE
	modal_layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var af := ammo_bar.get_theme_stylebox("fill")
	if af:
		_ammo_fill_style = af.duplicate() as StyleBoxFlat
		ammo_bar.add_theme_stylebox_override("fill", _ammo_fill_style)
	var rf := roll_bar.get_theme_stylebox("fill")
	if rf:
		_roll_fill_style = rf.duplicate() as StyleBoxFlat
		roll_bar.add_theme_stylebox_override("fill", _roll_fill_style)
	if is_instance_valid(soldier_comms_panel):
		var scp := soldier_comms_panel.get_theme_stylebox("panel")
		if scp:
			_comms_panel_style = scp.duplicate() as StyleBoxFlat
			soldier_comms_panel.add_theme_stylebox_override("panel", _comms_panel_style)

	_build_hotbar()
	_build_map_selector()
	_build_character_selector()
	_build_skin_selector()
	_build_onboarding_and_intro_overlays()
	var markers: Control = STRAGGLER_MARKERS_SCRIPT.new()
	markers.name = "StragglerMarkers"
	hud_layer.add_child(markers)

	for btn in [primary_slot_btn, secondary_slot_btn, start_wave_btn, prep_armory_btn, audio_toggle_btn, shake_toggle_btn, noir_toggle_btn, shop_ammo_btn, shop_repair_btn, shop_primary_btn, shop_secondary_btn, shop_prep_btn, shop_next_wave_btn]:
		btn.focus_mode = Control.FOCUS_NONE

	primary_slot_btn.pressed.connect(func(): _on_weapon_slot_clicked("primary"))
	secondary_slot_btn.pressed.connect(func(): _on_weapon_slot_clicked("secondary"))

	deploy_btn.pressed.connect(func():
		deploy_btn.release_focus()
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		start_game_pressed.emit()
	)
	start_wave_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		start_wave_now_pressed.emit()
	)
	prep_armory_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		open_armory_pressed.emit()
	)
	audio_toggle_btn.pressed.connect(_on_mute_pressed)
	shake_toggle_btn.pressed.connect(_on_shake_toggle_pressed)
	noir_toggle_btn.pressed.connect(_on_noir_toggle_pressed)
	PulpNoirTheme.noir_filter_changed.connect(func(_enabled: bool): refresh_hud())
	resume_btn.pressed.connect(func():
		resume_btn.release_focus()
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		toggle_pause_pressed.emit()
	)
	pause_restart_btn.pressed.connect(func():
		pause_restart_btn.release_focus()
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		restart_pressed.emit()
	)
	pause_menu_btn.pressed.connect(func():
		pause_menu_btn.release_focus()
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		go_to_menu_pressed.emit()
	)
	offload_btn.pressed.connect(func():
		offload_btn.release_focus()
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		PulpNoirTheme.enter_offload()
	)
	redeploy_btn.pressed.connect(func():
		redeploy_btn.release_focus()
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		restart_pressed.emit()
	)


	shop_ammo_btn.pressed.connect(restock_ammo)
	shop_repair_btn.pressed.connect(repair_defenses)
	shop_primary_btn.pressed.connect(func(): shop_primary_pressed.emit())
	shop_secondary_btn.pressed.connect(func(): shop_secondary_pressed.emit())
	shop_prep_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		shop_prep_pressed.emit()
	)
	shop_next_wave_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -2.5, 0.02)
		shop_next_wave_pressed.emit()
	)
	_style_weapon_btn(start_wave_btn, Color(0.16, 0.34, 0.18, 0.98), Color(0.45, 0.96, 0.56, 0.98))
	_style_weapon_btn(prep_armory_btn, Color(0.16, 0.24, 0.30, 0.96), Color(0.42, 0.88, 0.98, 0.95))
	_style_weapon_btn(shop_prep_btn, Color(0.22, 0.20, 0.14, 0.96), Color(0.95, 0.72, 0.30, 0.92))
	_style_weapon_btn(shop_next_wave_btn, Color(0.16, 0.32, 0.18, 0.98), Color(0.45, 0.96, 0.56, 0.98))

	GameState.stats_changed.connect(refresh_hud)
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.build_mode_changed.connect(_on_build_mode_changed)
	GameState.selected_map_changed.connect(_on_selected_map_changed)
	GameState.character_appearance_changed.connect(_on_character_appearance_changed)
	GameState.weapon_changed.connect(func(_wid: String, _lv: int): refresh_hud())
	GameState.weapon_slots_changed.connect(refresh_hud)
	GameState.armor_changed.connect(func(_aid: String, _lv: int): refresh_hud())
	GameState.toast_requested.connect(show_toast)

	toast_label.visible = false
	_on_phase_changed(GameState.phase)
	_refresh_map_selector()
	_refresh_character_and_skin_selector()
	refresh_hud()


func _on_weapon_slot_clicked(slot: String) -> void:
	if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
		return
	if GameState.get_weapon_in_slot(slot) == "":
		AudioManager.play_sfx("empty", -5.0, 0.04)
		show_toast("No Primary equipped yet — buy SMG, AR, LMG, or Launcher in Shop!", Color(0.95, 0.68, 0.28))
		return
	if GameState.active_weapon_slot == slot:
		return
	if GameState.switch_weapon_slot(slot):
		if is_instance_valid(_player_ref) and _player_ref.has_method("play_swap_anim"):
			_player_ref.play_swap_anim()


func _build_hotbar() -> void:
	for c in build_hbox.get_children():
		c.queue_free()
	_hotbar_slots.clear()
	_salvage_btn = null

	for gid in GameState.GEAR_ORDER:
		var info: Dictionary = GameState.GEAR_CATALOG[gid]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(74, 62)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 3)
		margin.add_theme_constant_override("margin_right", 3)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_bottom", 5)
		btn.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 1)
		margin.add_child(vbox)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.alignment = BoxContainer.ALIGNMENT_CENTER
		top.add_theme_constant_override("separation", 3)
		vbox.add_child(top)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(18, 18)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = load(String(info["icon"]))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top.add_child(icon)

		var title_lbl := Label.new()
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.add_theme_font_override("font", FONT_BOLD)
		title_lbl.add_theme_font_size_override("font_size", 10)
		title_lbl.text = "[%s]" % String(info["hotkey"])
		top.add_child(title_lbl)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_override("font", FONT_BOLD)
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.text = String(info["short"])
		vbox.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.add_theme_font_override("font", FONT_REGULAR)
		sub_lbl.add_theme_font_size_override("font_size", 9)
		sub_lbl.text = "BUY [B]"
		vbox.add_child(sub_lbl)

		var mode: GameState.BuildMode = info["build_mode"]
		var captured_gid: String = gid
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -4.0, 0.02)
			if captured_gid == "grenade":
				if is_instance_valid(_player_ref) and _player_ref.has_method("try_throw_grenade"):
					_player_ref.try_throw_grenade()
			else:
				_toggle_build(mode, captured_gid)
		)

		build_hbox.add_child(btn)
		_hotbar_slots[gid] = {
			"btn": btn,
			"icon": icon,
			"title": title_lbl,
			"name": name_lbl,
			"sub": sub_lbl,
		}

	# Add Salvage [X] slot to hotbar
	var s_btn := Button.new()
	s_btn.custom_minimum_size = Vector2(72, 62)
	s_btn.focus_mode = Control.FOCUS_NONE
	s_btn.text = ""
	s_btn.tooltip_text = "Salvage Defense [X]: Dismantle any placed turret, barricade, or trap for a 50% Scrap refund."

	var s_margin := MarginContainer.new()
	s_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_margin.add_theme_constant_override("margin_left", 3)
	s_margin.add_theme_constant_override("margin_right", 3)
	s_margin.add_theme_constant_override("margin_top", 4)
	s_margin.add_theme_constant_override("margin_bottom", 5)
	s_btn.add_child(s_margin)

	var s_vbox := VBoxContainer.new()
	s_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	s_vbox.add_theme_constant_override("separation", 1)
	s_margin.add_child(s_vbox)

	var s_top := HBoxContainer.new()
	s_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_top.alignment = BoxContainer.ALIGNMENT_CENTER
	s_top.add_theme_constant_override("separation", 3)
	s_vbox.add_child(s_top)

	var s_icon := TextureRect.new()
	s_icon.custom_minimum_size = Vector2(18, 18)
	s_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_icon.texture = load("res://assets/icons/icon_scrap.png")
	s_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s_top.add_child(s_icon)

	var s_key := Label.new()
	s_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_key.add_theme_font_override("font", FONT_BOLD)
	s_key.add_theme_font_size_override("font_size", 10)
	s_key.text = "[X]"
	s_top.add_child(s_key)

	var s_name := Label.new()
	s_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_name.add_theme_font_override("font", FONT_BOLD)
	s_name.add_theme_font_size_override("font_size", 10)
	s_name.text = "SALVAGE"
	s_vbox.add_child(s_name)

	var s_sub := Label.new()
	s_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_sub.add_theme_font_override("font", FONT_REGULAR)
	s_sub.add_theme_font_size_override("font_size", 9)
	s_sub.add_theme_color_override("font_color", Color(0.95, 0.72, 0.30))
	s_sub.text = "50% REF"
	s_vbox.add_child(s_sub)

	s_btn.pressed.connect(func():
		if GameState.phase != GameState.Phase.PLAYING and GameState.phase != GameState.Phase.PREP:
			return
		AudioManager.play_sfx("ui_click", -4.0, 0.02)
		if GameState.build_mode == GameState.BuildMode.SALVAGE:
			GameState.set_build_mode(GameState.BuildMode.NONE)
		else:
			GameState.set_build_mode(GameState.BuildMode.SALVAGE)
	)
	build_hbox.add_child(s_btn)
	_salvage_btn = s_btn


func _build_map_selector() -> void:
	for c in map_buttons_row.get_children():
		c.queue_free()
	_map_cards.clear()

	for map_id in GameState.MAP_ORDER:
		var info: Dictionary = GameState.MAP_CATALOG[map_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 54)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 5)
		margin.add_theme_constant_override("margin_bottom", 5)
		btn.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 1)
		margin.add_child(vbox)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_theme_constant_override("separation", 6)
		vbox.add_child(top_row)

		var title_lbl := Label.new()
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_override("font", FONT_BOLD)
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_lbl.text = String(info["short"])
		top_row.add_child(title_lbl)

		var badge_lbl := Label.new()
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_lbl.add_theme_font_override("font", FONT_BOLD)
		badge_lbl.add_theme_font_size_override("font_size", 11)
		badge_lbl.text = "ACTIVE"
		top_row.add_child(badge_lbl)

		var tag_lbl := Label.new()
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_lbl.add_theme_font_override("font", FONT_REGULAR)
		tag_lbl.add_theme_font_size_override("font_size", 11)
		tag_lbl.text = String(info["tag"])
		vbox.add_child(tag_lbl)

		var captured_id: String = map_id
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			GameState.set_selected_map(captured_id)
		)
		map_buttons_row.add_child(btn)
		_map_cards[map_id] = {
			"btn": btn,
			"title": title_lbl,
			"tag": tag_lbl,
			"badge": badge_lbl,
		}


func _on_selected_map_changed(_map_id: String) -> void:
	_refresh_map_selector()


func _refresh_map_selector() -> void:
	var sel_id := GameState.selected_map_id
	for map_id in GameState.MAP_ORDER:
		var card: Dictionary = _map_cards.get(map_id, {})
		if card.is_empty():
			continue
		var info: Dictionary = GameState.MAP_CATALOG[map_id]
		var is_sel: bool = (map_id == sel_id)
		var accent: Color = info.get("accent", Color(0.95, 0.63, 0.25))
		var btn: Button = card["btn"]
		var title_lbl: Label = card["title"]
		var tag_lbl: Label = card["tag"]
		var badge_lbl: Label = card["badge"]

		var sb := StyleBoxFlat.new()
		sb.corner_radius_top_left = 5
		sb.corner_radius_top_right = 5
		sb.corner_radius_bottom_right = 5
		sb.corner_radius_bottom_left = 5
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		if is_sel:
			sb.bg_color = Color(0.14, 0.18, 0.22, 0.98) if map_id == "frostbite_plaza" else Color(0.22, 0.17, 0.13, 0.98)
			sb.border_color = accent
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb)
			btn.add_theme_stylebox_override("pressed", sb)
			title_lbl.add_theme_color_override("font_color", accent)
			tag_lbl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.94))
			badge_lbl.text = "[SELECTED]"
			badge_lbl.add_theme_color_override("font_color", accent)
		else:
			sb.bg_color = Color(0.11, 0.12, 0.14, 0.88)
			sb.border_color = Color(0.32, 0.34, 0.36, 0.75)
			var sb_hover := sb.duplicate() as StyleBoxFlat
			sb_hover.bg_color = Color(0.17, 0.19, 0.21, 0.95)
			sb_hover.border_color = Color(0.55, 0.58, 0.62, 0.9)
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb_hover)
			btn.add_theme_stylebox_override("pressed", sb_hover)
			title_lbl.add_theme_color_override("font_color", Color(0.76, 0.76, 0.74))
			tag_lbl.add_theme_color_override("font_color", Color(0.58, 0.60, 0.62))
			badge_lbl.text = "SELECT"
			badge_lbl.add_theme_color_override("font_color", Color(0.56, 0.58, 0.60))

	var sel_info := GameState.get_selected_map_info()
	map_desc_label.text = String(sel_info.get("desc", ""))


func _build_character_selector() -> void:
	for c in character_buttons_row.get_children():
		c.queue_free()
	_character_cards.clear()

	for char_id in GameState.CHARACTER_ORDER:
		var info: Dictionary = GameState.CHARACTER_CATALOG[char_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 50)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_top", 5)
		margin.add_theme_constant_override("margin_bottom", 5)
		btn.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 1)
		margin.add_child(vbox)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_theme_constant_override("separation", 4)
		vbox.add_child(top_row)

		var title_lbl := Label.new()
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_override("font", FONT_BOLD)
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_lbl.text = String(info["short"])
		top_row.add_child(title_lbl)

		var badge_lbl := Label.new()
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_lbl.add_theme_font_override("font", FONT_BOLD)
		badge_lbl.add_theme_font_size_override("font_size", 10)
		badge_lbl.text = "ACTIVE"
		top_row.add_child(badge_lbl)

		var tag_lbl := Label.new()
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_lbl.add_theme_font_override("font", FONT_REGULAR)
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.text = String(info["tag"])
		vbox.add_child(tag_lbl)

		var captured_id: String = char_id
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			GameState.set_selected_character(captured_id)
		)
		character_buttons_row.add_child(btn)
		_character_cards[char_id] = {
			"btn": btn,
			"title": title_lbl,
			"tag": tag_lbl,
			"badge": badge_lbl,
		}


func _build_skin_selector() -> void:
	for c in skin_buttons_row.get_children():
		c.queue_free()
	_skin_cards.clear()

	for skin_id in GameState.SKIN_ORDER:
		var info: Dictionary = GameState.SKIN_CATALOG[skin_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 50)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""
		btn.tooltip_text = "%s (%s)" % [String(info["name"]), String(info["tag"])]

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 6)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_bottom", 5)
		btn.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 4)
		margin.add_child(vbox)

		var swatch_row := HBoxContainer.new()
		swatch_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch_row.custom_minimum_size = Vector2(0, 10)
		swatch_row.add_theme_constant_override("separation", 2)
		vbox.add_child(swatch_row)

		var sw_primary := ColorRect.new()
		sw_primary.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw_primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sw_primary.size_flags_stretch_ratio = 2.0
		sw_primary.color = info.get("ui_primary", Color(0.3, 0.35, 0.25))
		swatch_row.add_child(sw_primary)

		var sw_accent := ColorRect.new()
		sw_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw_accent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sw_accent.size_flags_stretch_ratio = 1.0
		sw_accent.color = info.get("ui_accent", Color(0.85, 0.60, 0.25))
		swatch_row.add_child(sw_accent)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_override("font", FONT_BOLD)
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.text = String(info["short"])
		vbox.add_child(name_lbl)

		var captured_id: String = skin_id
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			GameState.set_selected_skin(captured_id)
		)
		skin_buttons_row.add_child(btn)
		_skin_cards[skin_id] = {
			"btn": btn,
			"name": name_lbl,
		}


func _on_character_appearance_changed(_character_id: String, _skin_id: String) -> void:
	_refresh_character_and_skin_selector()


func _refresh_character_and_skin_selector() -> void:
	var sel_char := GameState.selected_character_id
	var sel_skin := GameState.selected_skin_id
	var char_accent := Color(0.95, 0.65, 0.25)

	for char_id in GameState.CHARACTER_ORDER:
		var card: Dictionary = _character_cards.get(char_id, {})
		if card.is_empty():
			continue
		var is_sel: bool = (String(char_id) == sel_char)
		var btn: Button = card["btn"]
		var title_lbl: Label = card["title"]
		var tag_lbl: Label = card["tag"]
		var badge_lbl: Label = card["badge"]

		var sb := StyleBoxFlat.new()
		sb.corner_radius_top_left = 5
		sb.corner_radius_top_right = 5
		sb.corner_radius_bottom_right = 5
		sb.corner_radius_bottom_left = 5
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		if is_sel:
			sb.bg_color = Color(0.22, 0.17, 0.13, 0.98)
			sb.border_color = char_accent
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb)
			btn.add_theme_stylebox_override("pressed", sb)
			title_lbl.add_theme_color_override("font_color", char_accent)
			tag_lbl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.94))
			badge_lbl.text = "ACTIVE"
			badge_lbl.add_theme_color_override("font_color", char_accent)
		else:
			sb.bg_color = Color(0.11, 0.12, 0.14, 0.88)
			sb.border_color = Color(0.32, 0.34, 0.36, 0.75)
			var sb_hover := sb.duplicate() as StyleBoxFlat
			sb_hover.bg_color = Color(0.17, 0.19, 0.21, 0.95)
			sb_hover.border_color = Color(0.55, 0.58, 0.62, 0.9)
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb_hover)
			btn.add_theme_stylebox_override("pressed", sb_hover)
			title_lbl.add_theme_color_override("font_color", Color(0.76, 0.76, 0.74))
			tag_lbl.add_theme_color_override("font_color", Color(0.58, 0.60, 0.62))
			badge_lbl.text = "SELECT"
			badge_lbl.add_theme_color_override("font_color", Color(0.56, 0.58, 0.60))

	for skin_id in GameState.SKIN_ORDER:
		var card: Dictionary = _skin_cards.get(skin_id, {})
		if card.is_empty():
			continue
		var info: Dictionary = GameState.SKIN_CATALOG[skin_id]
		var is_sel: bool = (String(skin_id) == sel_skin)
		var accent: Color = info.get("ui_accent", Color(0.95, 0.65, 0.25))
		var btn: Button = card["btn"]
		var name_lbl: Label = card["name"]

		var sb := StyleBoxFlat.new()
		sb.corner_radius_top_left = 5
		sb.corner_radius_top_right = 5
		sb.corner_radius_bottom_right = 5
		sb.corner_radius_bottom_left = 5
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		if is_sel:
			sb.bg_color = Color(0.17, 0.19, 0.21, 0.98)
			sb.border_color = accent
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb)
			btn.add_theme_stylebox_override("pressed", sb)
			name_lbl.add_theme_color_override("font_color", accent)
		else:
			sb.bg_color = Color(0.11, 0.12, 0.14, 0.88)
			sb.border_color = Color(0.32, 0.34, 0.36, 0.75)
			var sb_hover := sb.duplicate() as StyleBoxFlat
			sb_hover.bg_color = Color(0.17, 0.19, 0.21, 0.95)
			sb_hover.border_color = Color(0.55, 0.58, 0.62, 0.9)
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb_hover)
			btn.add_theme_stylebox_override("pressed", sb_hover)
			name_lbl.add_theme_color_override("font_color", Color(0.76, 0.76, 0.74))

	var c_info := GameState.get_selected_character_info()
	var s_info := GameState.get_selected_skin_info()
	survivor_desc_label.text = "LOADOUT: %s  —  %s (%s)" % [
		String(c_info.get("name", "Male Survivor")),
		String(s_info.get("name", "Urban Scavenger")),
		String(s_info.get("tag", "")),
	]


func _build_onboarding_and_intro_overlays() -> void:
	# Replace pop-up title overlay with full-page onboarding lobby
	title_overlay.visible = false
	_onboarding_screen = Control.new()
	_onboarding_screen.name = "OnboardingScreen"
	_onboarding_screen.set_script(ONBOARDING_SCRIPT)
	_onboarding_screen.start_pressed.connect(func():
		start_game_pressed.emit()
	)
	modal_layer.add_child(_onboarding_screen)

	# Build cinematic helicopter drop-in radio overlay
	_intro_overlay = Control.new()
	_intro_overlay.name = "IntroRadioOverlay"
	_intro_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_overlay.visible = false
	modal_layer.add_child(_intro_overlay)

	# Top cinematic letterbox bar
	var top_bar := ColorRect.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 44.0
	top_bar.color = Color(0.02, 0.025, 0.03, 0.88)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_overlay.add_child(top_bar)

	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_theme_constant_override("margin_left", 24)
	top_margin.add_theme_constant_override("margin_right", 24)
	top_bar.add_child(top_margin)

	var top_hbox := HBoxContainer.new()
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_hbox)

	_intro_zone_lbl = Label.new()
	_intro_zone_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_intro_zone_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_intro_zone_lbl.add_theme_font_override("font", FONT_BOLD)
	_intro_zone_lbl.add_theme_font_size_override("font_size", 14)
	_intro_zone_lbl.add_theme_color_override("font_color", Color(0.95, 0.65, 0.28))
	_intro_zone_lbl.text = "INSERTION // RUINED INTERSECTION"
	top_hbox.add_child(_intro_zone_lbl)

	var skip_btn := Button.new()
	skip_btn.custom_minimum_size = Vector2(126, 30)
	skip_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.add_theme_font_override("font", FONT_BOLD)
	skip_btn.add_theme_font_size_override("font_size", 12)
	skip_btn.text = "SKIP [SPACE]"
	skip_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -3.0, 0.02)
		skip_intro_pressed.emit()
	)
	top_hbox.add_child(skip_btn)

	# Bottom cinematic letterbox + radio comms box
	var bot_bar := ColorRect.new()
	bot_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -104.0
	bot_bar.color = Color(0.02, 0.025, 0.03, 0.90)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_overlay.add_child(bot_bar)

	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_margin.add_theme_constant_override("margin_left", 28)
	bot_margin.add_theme_constant_override("margin_right", 28)
	bot_margin.add_theme_constant_override("margin_top", 12)
	bot_margin.add_theme_constant_override("margin_bottom", 12)
	bot_bar.add_child(bot_margin)

	var radio_panel := PanelContainer.new()
	radio_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radio_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.06, 0.08, 0.10, 0.96)
	rsb.border_color = Color(0.95, 0.62, 0.24, 0.92)
	rsb.border_width_left = 4
	rsb.border_width_top = 1
	rsb.border_width_right = 1
	rsb.border_width_bottom = 1
	rsb.corner_radius_top_left = 4
	rsb.corner_radius_top_right = 4
	rsb.corner_radius_bottom_right = 4
	rsb.corner_radius_bottom_left = 4
	rsb.content_margin_left = 16
	rsb.content_margin_right = 16
	rsb.content_margin_top = 8
	rsb.content_margin_bottom = 8
	radio_panel.add_theme_stylebox_override("panel", rsb)
	bot_margin.add_child(radio_panel)

	var rv := VBoxContainer.new()
	rv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv.add_theme_constant_override("separation", 4)
	radio_panel.add_child(rv)

	var sp_row := HBoxContainer.new()
	sp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_row.add_theme_constant_override("separation", 10)
	rv.add_child(sp_row)

	_intro_live_dot = Label.new()
	_intro_live_dot.add_theme_font_override("font", FONT_BOLD)
	_intro_live_dot.add_theme_font_size_override("font_size", 12)
	_intro_live_dot.add_theme_color_override("font_color", Color(0.38, 0.96, 0.48))
	_intro_live_dot.text = "● TACTICAL COMMS"
	sp_row.add_child(_intro_live_dot)

	_intro_speaker_lbl = Label.new()
	_intro_speaker_lbl.add_theme_font_override("font", FONT_BOLD)
	_intro_speaker_lbl.add_theme_font_size_override("font_size", 13)
	_intro_speaker_lbl.add_theme_color_override("font_color", Color(0.96, 0.72, 0.30))
	_intro_speaker_lbl.text = "PILOT // EAGLE-2"
	sp_row.add_child(_intro_speaker_lbl)

	var intro_eq_spacer := Control.new()
	intro_eq_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro_eq_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_row.add_child(intro_eq_spacer)
	_build_voice_eq(sp_row, _intro_eq_bars)

	_intro_text_lbl = Label.new()
	_intro_text_lbl.add_theme_font_override("font", FONT_REGULAR)
	_intro_text_lbl.add_theme_font_size_override("font_size", 16)
	_intro_text_lbl.add_theme_color_override("font_color", Color(0.94, 0.94, 0.92))
	_intro_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_text_lbl.text = "Approaching drop zone..."
	rv.add_child(_intro_text_lbl)

	# Add live voice equalizer bars to Sgt. Vance's 3D Shop Comms Header
	if is_instance_valid(comms_live_dot) and is_instance_valid(comms_live_dot.get_parent()):
		var header_row := comms_live_dot.get_parent()
		_build_voice_eq(header_row, _comms_eq_bars)
		header_row.move_child(header_row.get_child(header_row.get_child_count() - 1), 1)


func _build_voice_eq(parent: Node, target_bars: Array[ColorRect]) -> void:
	target_bars.clear()
	var box := HBoxContainer.new()
	box.name = "VoiceEqBars"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(34, 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 3)
	parent.add_child(box)

	for i in range(5):
		var slot := Control.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.custom_minimum_size = Vector2(4, 14)
		slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(slot)

		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.color = Color(0.45, 0.94, 0.56, 0.85)
		bar.position = Vector2(0, 10)
		bar.size = Vector2(4, 4)
		slot.add_child(bar)
		target_bars.append(bar)


func show_intro_radio_line(speaker: String, text: String, emotion: String = "tactical", duration: float = 2.8) -> void:
	_intro_voice_emotion = emotion
	_intro_type_elapsed = 0.0
	_intro_type_duration = maxf(0.8, duration * 0.88)
	if is_instance_valid(_intro_speaker_lbl):
		_intro_speaker_lbl.text = speaker
	if is_instance_valid(_intro_text_lbl):
		_intro_text_lbl.text = "\"%s\"" % text
		_intro_text_lbl.visible_ratio = 0.06 if not GameState.muted else 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if GameState.phase == GameState.Phase.PAUSED:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pad_pause"):
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			toggle_pause_pressed.emit()
	elif GameState.phase == GameState.Phase.PERK:
		if event is InputEventKey and event.keycode >= KEY_1 and event.keycode <= KEY_3:
			var idx: int = event.keycode - KEY_1
			if idx < _perk_choice_ids.size():
				get_viewport().set_input_as_handled()
				_choose_perk(_perk_choice_ids[idx])
	elif GameState.phase == GameState.Phase.INTRO:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx("ui_click", -3.0, 0.02)
			skip_intro_pressed.emit()
	elif GameState.phase == GameState.Phase.TITLE:
		_handle_title_input(event)


func _handle_title_input(event: InputEvent) -> void:
	var is_wasd_left: bool = event is InputEventKey and event.keycode == KEY_A
	var is_wasd_right: bool = event is InputEventKey and event.keycode == KEY_D
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or is_wasd_left or is_wasd_right:
		var step := -1 if (event.is_action_pressed("ui_left") or is_wasd_left) else 1
		GameState.set_selected_map(_cycle_id(GameState.MAP_ORDER, GameState.selected_map_id, step))
	elif event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		var step := -1 if event.button_index == JOY_BUTTON_DPAD_UP else 1
		GameState.set_selected_skin(_cycle_id(GameState.SKIN_ORDER, GameState.selected_skin_id, step))
	elif event is InputEventJoypadButton and event.button_index == JOY_BUTTON_Y:
		GameState.set_selected_character(_cycle_id(GameState.CHARACTER_ORDER, GameState.selected_character_id, 1))
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("pad_pause"):
		start_game_pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()
	AudioManager.play_sfx("ui_click", -3.0, 0.02)


func _cycle_id(order: Array, current: String, step: int) -> String:
	return String(order[posmod(order.find(current) + step, order.size())])


func _is_using_gamepad() -> bool:
	return is_instance_valid(_player_ref) and bool(_player_ref.get("is_using_gamepad"))


func set_player_ref(p: Node) -> void:
	_player_ref = p


func set_shop_ref(shop: Node) -> void:
	_shop_ref = shop


func show_shop_feedback(msg: String, color: Color = Color(0.86, 0.94, 0.98)) -> void:
	if not is_instance_valid(shop_feedback_label):
		return
	shop_feedback_label.text = msg
	shop_feedback_label.add_theme_color_override("font_color", color)
	_shop_feedback_timer = 3.6


func show_soldier_comms(tag: String, line: String, accent: Color = Color(0.45, 0.94, 0.56), emotion: String = "tactical", duration: float = 2.8) -> void:
	if GameState.phase != GameState.Phase.UPGRADE:
		return
	_comms_voice_emotion = emotion
	_comms_voice_accent = accent
	_comms_type_elapsed = 0.0
	_comms_type_duration = maxf(0.8, duration * 0.88)
	if is_instance_valid(comms_tag_lbl):
		comms_tag_lbl.text = "[%s]" % tag
		comms_tag_lbl.add_theme_color_override("font_color", accent)
	if is_instance_valid(comms_body_lbl):
		comms_body_lbl.text = "\"%s\"" % line
		comms_body_lbl.visible_ratio = 0.06 if not GameState.muted else 1.0
	if _comms_panel_style:
		_comms_panel_style.border_color = accent
	if is_instance_valid(soldier_comms_panel):
		soldier_comms_panel.pivot_offset = soldier_comms_panel.size * 0.5
		if _comms_pop_tween and _comms_pop_tween.is_valid():
			_comms_pop_tween.kill()
		soldier_comms_panel.scale = Vector2(1.03, 1.03)
		_comms_pop_tween = create_tween()
		_comms_pop_tween.tween_property(soldier_comms_panel, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _update_voice_visualizers(delta: float) -> void:
	_voice_viz_time += delta
	var speaking := AudioManager.is_voice_playing()
	var act := AudioManager.get_voice_activity() if speaking else 0.0

	# Helicopter Intro Radio Visualizer & Cadence Typewriter
	if GameState.phase == GameState.Phase.INTRO:
		if is_instance_valid(_intro_text_lbl) and _intro_text_lbl.visible_ratio < 1.0:
			_intro_type_elapsed += delta
			var ratio := clampf(_intro_type_elapsed / maxf(0.2, _intro_type_duration), 0.0, 1.0)
			if not speaking and _intro_type_elapsed > 0.35:
				ratio = 1.0
			_intro_text_lbl.visible_ratio = ratio
		var intro_col := Color(1.0, 0.54, 0.34) if (_intro_voice_emotion == "urgent" or _intro_voice_emotion == "intense") else (Color(0.98, 0.82, 0.34) if _intro_voice_emotion == "hyped" else Color(0.42, 0.96, 0.56))
		if is_instance_valid(_intro_live_dot):
			var pulse := 0.78 + 0.22 * sin(_voice_viz_time * (12.0 if speaking else 4.0))
			_intro_live_dot.text = "● RADIO TX" if speaking else "● TACTICAL COMMS"
			_intro_live_dot.add_theme_color_override("font_color", Color(intro_col.r, intro_col.g, intro_col.b, pulse))
		_animate_eq_bars(_intro_eq_bars, act, speaking, intro_col)

	# Sgt. Vance 3D Shop Comms Visualizer & Cadence Typewriter
	if GameState.phase == GameState.Phase.UPGRADE:
		if is_instance_valid(comms_body_lbl) and comms_body_lbl.visible_ratio < 1.0:
			_comms_type_elapsed += delta
			var ratio := clampf(_comms_type_elapsed / maxf(0.2, _comms_type_duration), 0.0, 1.0)
			if not speaking and _comms_type_elapsed > 0.35:
				ratio = 1.0
			comms_body_lbl.visible_ratio = ratio
		var v_col := _comms_voice_accent
		if _comms_voice_emotion == "urgent" or _comms_voice_emotion == "intense":
			v_col = Color(1.0, 0.50, 0.34)
		if is_instance_valid(comms_live_dot):
			var c_alpha := 0.78 + 0.22 * sin(_voice_viz_time * (14.0 if speaking else 5.0))
			comms_live_dot.text = "● VOICE LIVE" if speaking else "● COMMS"
			comms_live_dot.add_theme_color_override("font_color", Color(v_col.r, v_col.g, v_col.b, c_alpha))
		_animate_eq_bars(_comms_eq_bars, act, speaking, v_col)


func _animate_eq_bars(bars: Array[ColorRect], activity: float, speaking: bool, tint: Color) -> void:
	var weights := [0.62, 0.92, 1.0, 0.85, 0.58]
	for i in range(bars.size()):
		var bar := bars[i]
		if not is_instance_valid(bar):
			continue
		var h := 3.0
		if speaking:
			var wave := 0.5 + 0.5 * sin(_voice_viz_time * (16.0 + float(i) * 3.7) + float(i) * 1.15)
			var level := clampf(activity * (0.55 + 0.65 * wave) * weights[i], 0.14, 1.0)
			h = lerpf(3.0, 14.0, level)
			bar.color = Color(tint.r, tint.g, tint.b, 0.92)
		else:
			bar.color = Color(tint.r, tint.g, tint.b, 0.32)
		bar.size = Vector2(4.0, h)
		bar.position = Vector2(0.0, 14.0 - h)


func _process(delta: float) -> void:
	if get_tree().paused:
		return

	_update_voice_visualizers(delta)

	if _perk_input_lock > 0.0:
		_perk_input_lock -= delta

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_label.visible = false

	if _shop_feedback_timer > 0.0:
		_shop_feedback_timer -= delta
		if _shop_feedback_timer <= 0.0 and is_instance_valid(shop_feedback_label):
			shop_feedback_label.text = SHOP_PAD_HINT if _is_using_gamepad() else "Hover or click any 3D item to inspect & buy with Scrap!"
			shop_feedback_label.add_theme_color_override("font_color", Color(0.86, 0.94, 0.98))

	if is_instance_valid(_player_ref) and _player_ref.has_method("get_jump_ready_ratio"):
		var ratio: float = _player_ref.get_jump_ready_ratio()
		roll_bar.value = ratio * 100.0
		if ratio >= 0.99:
			roll_status_label.text = "READY"
			roll_status_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.52))
			if _roll_fill_style:
				_roll_fill_style.bg_color = Color(0.38, 0.82, 0.44, 1)
		else:
			var rem_cd := (1.0 - ratio) * float(_player_ref.JUMP_COOLDOWN) * GameState.jump_cooldown_mult
			roll_status_label.text = "%.1fs" % rem_cd
			roll_status_label.add_theme_color_override("font_color", Color(0.96, 0.58, 0.24))
			if _roll_fill_style:
				_roll_fill_style.bg_color = Color(0.72, 0.36, 0.16, 1)

	if GameState.player_reloading:
		ammo_bar.max_value = 100.0
		ammo_bar.value = GameState.player_reload_progress * 100.0
		ammo_value_label.text = "RELOAD %.1fs" % GameState.player_reload_time_left
		ammo_value_label.add_theme_color_override("font_color", Color(0.42, 0.88, 0.98))
		if _ammo_fill_style:
			_ammo_fill_style.bg_color = Color(0.36, 0.82, 0.96, 1)

	_update_boss_bar()


func _update_boss_bar() -> void:
	if GameState.phase != GameState.Phase.PLAYING:
		boss_panel.visible = false
		return

	var active_boss: Node = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_method("is_boss") and enemy.is_boss():
			var e_hp := float(enemy.get("hp"))
			if e_hp > 0.0:
				active_boss = enemy
				break

	if active_boss == null:
		boss_panel.visible = false
		return

	boss_panel.visible = true
	var cur_hp := maxf(0.0, float(active_boss.get("hp")))
	var m_hp := maxf(1.0, float(active_boss.get("max_hp")))
	boss_name_label.text = "%s  [BOSS]" % String(active_boss.get_boss_display_name())
	boss_hp_bar.max_value = m_hp
	boss_hp_bar.value = cur_hp
	boss_hp_label.text = "%d / %d" % [int(ceil(cur_hp)), int(ceil(m_hp))]


func _toggle_build(mode: GameState.BuildMode, gid: String) -> void:
	if GameState.phase != GameState.Phase.PREP:
		return
	if GameState.build_mode == mode:
		GameState.set_build_mode(GameState.BuildMode.NONE)
		return
	if GameState.get_gear_stock(gid) <= 0:
		AudioManager.play_sfx("empty", -3.0)
		show_toast("No %s Ready — Buy in 3D Shop [B]!" % String(GameState.GEAR_CATALOG[gid]["name"]), Color(0.95, 0.55, 0.25))
		return
	if GameState.is_mode_cap_reached(mode):
		AudioManager.play_sfx("empty", -3.0)
		show_toast(GameState.get_cap_reached_message(gid), Color(0.95, 0.35, 0.28))
		return
	GameState.set_build_mode(mode)


func _on_mute_pressed() -> void:
	AudioManager.set_muted(not GameState.muted)
	if not GameState.muted:
		AudioManager.play_sfx("ui_click", -3.0)
	refresh_hud()


func _on_shake_toggle_pressed() -> void:
	GameState.screen_shake_enabled = not GameState.screen_shake_enabled
	GameState.save_records()
	AudioManager.play_sfx("ui_click", -3.0)
	refresh_hud()


func _on_noir_toggle_pressed() -> void:
	PulpNoirTheme.toggle_noir_filter()
	AudioManager.play_sfx("ui_click", -3.0)
	refresh_hud()


func _update_weapon_slot_ui(slot_name: String, btn: Button, tag_lbl: Label, icon_rect: TextureRect, name_lbl: Label, ammo_lbl: Label) -> void:
	var wid := GameState.get_weapon_in_slot(slot_name)
	var is_active := (GameState.active_weapon_slot == slot_name and wid != "")
	var prefix := "PRI" if slot_name == "primary" else "SEC"

	var sb := StyleBoxFlat.new()
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_right = 4
	sb.corner_radius_bottom_left = 4
	sb.border_width_left = 3 if is_active else 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1

	if wid == "":
		sb.bg_color = Color(0.04, 0.05, 0.06, 0.34)
		sb.border_color = Color(0.28, 0.30, 0.34, 0.45)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		tag_lbl.text = prefix
		tag_lbl.add_theme_color_override("font_color", Color(0.56, 0.58, 0.62))
		icon_rect.visible = false
		name_lbl.text = "EMPTY PRIMARY"
		name_lbl.add_theme_color_override("font_color", Color(0.56, 0.58, 0.62))
		ammo_lbl.text = "-- / --"
		ammo_lbl.add_theme_color_override("font_color", Color(0.52, 0.54, 0.58))
		btn.tooltip_text = "Primary Weapon Slot (Empty) — Buy SMG, AR, LMG, or Launcher in the 3D Shop!"
		return

	var w_stats := GameState.get_weapon_stats(wid)
	var active_col := Color(0.52, 0.96, 0.56)
	var icon_path := String(GameState.WEAPON_CATALOG.get(wid, {}).get("icon", "res://assets/icons/icon_weapon_pistol.png"))
	var pair := GameState.get_weapon_ammo_pair(wid)

	icon_rect.visible = true
	icon_rect.texture = load(icon_path)

	if is_active:
		sb.bg_color = Color(0.07, 0.11, 0.13, 0.72)
		sb.border_color = active_col
		var sb_hover := sb.duplicate() as StyleBoxFlat
		sb_hover.bg_color = Color(0.10, 0.15, 0.18, 0.80)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb_hover)
		btn.add_theme_stylebox_override("pressed", sb_hover)
		tag_lbl.text = "▸ %s" % prefix
		tag_lbl.add_theme_color_override("font_color", active_col)
		name_lbl.text = String(w_stats.get("short", "WEAPON"))
		name_lbl.add_theme_color_override("font_color", active_col)
		icon_rect.modulate = Color.WHITE
		ammo_lbl.text = "%d/%d" % [pair.x, pair.y]
		ammo_lbl.add_theme_color_override("font_color", Color(0.96, 0.36, 0.30) if (pair.x <= 0 and pair.y <= 0) else Color(0.96, 0.86, 0.48))
	else:
		sb.bg_color = Color(0.04, 0.05, 0.06, 0.46)
		sb.border_color = Color(0.36, 0.40, 0.45, 0.62)
		var sb_hover := sb.duplicate() as StyleBoxFlat
		sb_hover.bg_color = Color(0.08, 0.10, 0.12, 0.64)
		sb_hover.border_color = Color(0.68, 0.74, 0.80, 0.82)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb_hover)
		btn.add_theme_stylebox_override("pressed", sb_hover)
		tag_lbl.text = prefix
		tag_lbl.add_theme_color_override("font_color", Color(0.68, 0.72, 0.76))
		name_lbl.text = String(w_stats.get("short", "WEAPON"))
		name_lbl.add_theme_color_override("font_color", Color(0.76, 0.78, 0.80))
		icon_rect.modulate = Color(0.75, 0.78, 0.80)
		ammo_lbl.text = "%d/%d" % [pair.x, pair.y]
		ammo_lbl.add_theme_color_override("font_color", Color(0.92, 0.42, 0.34) if (pair.x <= 0 and pair.y <= 0) else Color(0.72, 0.76, 0.78))

	btn.tooltip_text = "%s (%s Slot)\nClick or press [Q] / Mouse Wheel to swap" % [String(w_stats.get("name", wid)), prefix]


func refresh_hud() -> void:
	hp_bar.max_value = GameState.player_max_hp
	hp_bar.value = GameState.player_hp
	var armor_suffix := ""
	if GameState.equipped_armor_id != "":
		var ast := GameState.get_armor_stats(GameState.equipped_armor_id)
		armor_suffix = " [%s]" % String(ast.get("short", "ARM"))
	hp_value_label.text = "%d/%d%s" % [int(ceil(GameState.player_hp)), int(ceil(GameState.player_max_hp)), armor_suffix]
	scrap_label.text = "%d SCRAP" % GameState.scrap

	_update_weapon_slot_ui("primary", primary_slot_btn, primary_slot_tag, primary_slot_icon, primary_slot_label, primary_slot_ammo)
	_update_weapon_slot_ui("secondary", secondary_slot_btn, secondary_slot_tag, secondary_slot_icon, secondary_slot_label, secondary_slot_ammo)

	if not GameState.player_reloading:
		ammo_bar.max_value = maxf(1.0, float(GameState.player_mag_size))
		ammo_bar.value = float(GameState.player_mag_ammo)
		var low_thresh := maxi(1, int(floor(float(GameState.player_mag_size) * 0.25)))
		if GameState.player_mag_ammo <= 0 and GameState.player_reserve_ammo <= 0:
			ammo_value_label.text = "0 / 0  OUT!"
			ammo_value_label.add_theme_color_override("font_color", Color(0.96, 0.30, 0.26))
			if _ammo_fill_style:
				_ammo_fill_style.bg_color = Color(0.85, 0.22, 0.20, 1)
		elif GameState.player_mag_ammo <= low_thresh and GameState.player_reserve_ammo > 0:
			ammo_value_label.text = "%d/%d [R]" % [GameState.player_mag_ammo, GameState.player_reserve_ammo]
			ammo_value_label.add_theme_color_override("font_color", Color(0.98, 0.62, 0.24))
			if _ammo_fill_style:
				_ammo_fill_style.bg_color = Color(0.96, 0.56, 0.18, 1)
		else:
			ammo_value_label.text = "%d / %d" % [GameState.player_mag_ammo, GameState.player_reserve_ammo]
			ammo_value_label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.44))
			if _ammo_fill_style:
				_ammo_fill_style.bg_color = Color(0.88, 0.72, 0.24, 1)

	var s_cnt := GameState.get_active_turret_count_for_id("sentry")
	var g_cnt := GameState.get_active_turret_count_for_id("gatling")
	var r_cnt := GameState.get_active_turret_count_for_id("rocket")
	var l_cnt := GameState.get_active_turret_count_for_id("laser")
	var b_cnt := GameState.get_active_barricade_count()
	var w_cnt := GameState.get_active_wire_count()

	var all_turrets_capped := (s_cnt >= GameState.MAX_SENTRY_TURRETS and g_cnt >= GameState.MAX_GATLING_TURRETS and r_cnt >= GameState.MAX_ROCKET_TURRETS and l_cnt >= GameState.MAX_LASER_TURRETS)
	var any_turret_capped := (s_cnt >= GameState.MAX_SENTRY_TURRETS or g_cnt >= GameState.MAX_GATLING_TURRETS or r_cnt >= GameState.MAX_ROCKET_TURRETS or l_cnt >= GameState.MAX_LASER_TURRETS)

	wave_label.text = "WAVE %d" % GameState.wave
	score_label.text = "SCORE %d" % GameState.score
	kills_label.text = "KILLS %d" % GameState.kills
	turret_cap_label.text = "TUR %d/%d | GAT %d/%d | RKT %d/%d | LSR %d/%d" % [
		s_cnt, GameState.MAX_SENTRY_TURRETS,
		g_cnt, GameState.MAX_GATLING_TURRETS,
		r_cnt, GameState.MAX_ROCKET_TURRETS,
		l_cnt, GameState.MAX_LASER_TURRETS,
	]
	if all_turrets_capped:
		turret_cap_label.add_theme_color_override("font_color", Color(0.96, 0.38, 0.30))
	elif any_turret_capped:
		turret_cap_label.add_theme_color_override("font_color", Color(0.96, 0.76, 0.32))
	else:
		turret_cap_label.add_theme_color_override("font_color", Color(0.55, 0.88, 0.98))

	defenses_label.text = "WALLS %d/%d | WIRES %d/%d" % [b_cnt, GameState.MAX_BARRICADES, w_cnt, GameState.MAX_WIRES]
	if b_cnt >= GameState.MAX_BARRICADES and w_cnt >= GameState.MAX_WIRES:
		defenses_label.add_theme_color_override("font_color", Color(0.96, 0.45, 0.34))
	elif b_cnt >= GameState.MAX_BARRICADES or w_cnt >= GameState.MAX_WIRES:
		defenses_label.add_theme_color_override("font_color", Color(0.96, 0.76, 0.32))
	else:
		defenses_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.86))

	if GameState.phase == GameState.Phase.PLAYING:
		wave_sub_label.text = "INFECTED LEFT: %d" % GameState.enemies_remaining
	elif GameState.phase == GameState.Phase.PREP:
		wave_sub_label.text = "PREP PHASE — PLACE DEFENSES"

	prep_btns_row.visible = (GameState.phase == GameState.Phase.PREP)
	start_wave_btn.text = "START WAVE %d" % GameState.wave
	prep_armory_btn.text = "3D SHOP [B]"

	audio_toggle_btn.text = "OFF" if GameState.muted else "ON"
	audio_toggle_btn.modulate = Color(0.96, 0.52, 0.45) if GameState.muted else Color(0.62, 0.96, 0.68)
	shake_toggle_btn.text = "ON" if GameState.screen_shake_enabled else "OFF"
	shake_toggle_btn.modulate = Color(0.62, 0.96, 0.68) if GameState.screen_shake_enabled else Color(0.75, 0.76, 0.80)
	noir_toggle_btn.text = "ON" if PulpNoirTheme.noir_filter_enabled else "OFF"
	noir_toggle_btn.modulate = Color(0.95, 0.72, 0.02) if PulpNoirTheme.noir_filter_enabled else Color(0.75, 0.76, 0.80)

	var is_prep := (GameState.phase == GameState.Phase.PREP)
	var is_playing := (GameState.phase == GameState.Phase.PLAYING)

	for gid in GameState.GEAR_ORDER:
		var slot: Dictionary = _hotbar_slots.get(gid, {})
		if slot.is_empty():
			continue
		var info: Dictionary = GameState.GEAR_CATALOG[gid]
		var stock := GameState.get_gear_stock(gid)
		var title_lbl: Label = slot["title"]
		var sub_lbl: Label = slot["sub"]
		var btn: Button = slot["btn"]
		var icon: TextureRect = slot["icon"]

		# Hide base placement items during active waves; keep only Frag Grenade (RMB / G)
		if is_playing and gid != "grenade":
			btn.visible = false
			continue
		btn.visible = true

		var lim := GameState.get_gear_limit(gid)
		var cur := GameState.get_active_count_for_gear(gid)
		var at_cap := GameState.is_gear_cap_reached(gid)

		if gid == "grenade":
			title_lbl.text = "[RMB/G]"
			title_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.34))
		elif lim > 0:
			title_lbl.text = "[%s] %d/%d" % [String(info["hotkey"]), cur, lim]
			if at_cap:
				title_lbl.add_theme_color_override("font_color", Color(0.98, 0.44, 0.34))
			elif cur == lim - 1:
				title_lbl.add_theme_color_override("font_color", Color(0.98, 0.80, 0.36))
			else:
				title_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.90))
		else:
			title_lbl.text = "[%s]" % String(info["hotkey"])
			title_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.90))

		if gid == "grenade":
			sub_lbl.text = "%d / %d" % [GameState.grenade_ammo, GameState.get_grenade_max_ammo()]
			sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.72, 0.30) if GameState.grenade_ammo > 0 else Color(0.65, 0.35, 0.32))
			icon.modulate = Color.WHITE if GameState.grenade_ammo > 0 else Color(0.55, 0.55, 0.55)
			btn.tooltip_text = "%s\n%s" % [String(info["name"]), String(info["desc"])]
		elif stock > 0:
			sub_lbl.text = "x%d FREE" % stock
			sub_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.56))
			icon.modulate = Color.WHITE
			if lim > 0:
				btn.tooltip_text = "%s — %d Ready (FREE Deploy)\nActive: %d/%d | %s" % [
					String(info["name"]), stock, cur, lim, String(info["desc"])
				]
			else:
				btn.tooltip_text = "%s — %d Ready (FREE Deploy)\n%s" % [
					String(info["name"]), stock, String(info["desc"])
				]
		elif at_cap:
			sub_lbl.text = "MAX %d/%d" % [cur, lim]
			sub_lbl.add_theme_color_override("font_color", Color(0.96, 0.38, 0.30))
			icon.modulate = Color(0.72, 0.52, 0.52)
			btn.tooltip_text = "%s — Cap Reached (%d/%d). Salvage [X] one to make room." % [String(info["name"]), cur, lim]
		else:
			var buy_cost := GameState.get_gear_buy_cost(gid)
			sub_lbl.text = "BUY [B]"
			sub_lbl.add_theme_color_override("font_color", Color(0.62, 0.66, 0.70))
			icon.modulate = Color(0.55, 0.56, 0.58, 0.90)
			btn.tooltip_text = "%s — 0 Ready. Press [B] to open 3D Shop & buy (%d Scrap each)." % [String(info["name"]), buy_cost]

	if is_instance_valid(_salvage_btn):
		_salvage_btn.visible = is_prep
	if is_instance_valid(build_status_label):
		build_status_label.visible = is_prep
	if is_instance_valid(hint_label):
		if is_playing:
			hint_label.text = PAD_COMBAT_HINT if _is_using_gamepad() else "WASD: Walk | SHIFT: Run | LMB: Shoot | RMB / G: Frag Grenade | F: Slash | SPACE: Jump | R: Reload | ESC: Pause"
		else:
			hint_label.text = PAD_PREP_HINT if _is_using_gamepad() else "PREP PHASE — [1-8]: Place Defenses | [B]: 3D Shop | [X]: Salvage | [RMB / G]: Frag | Start Wave when ready"

	if GameState.best_wave > 0 or GameState.high_score > 0:
		title_best_label.text = "BEST WAVE REACHED: %d   |   HIGH SCORE: %d" % [GameState.best_wave, GameState.high_score]
		title_best_label.visible = true
	else:
		title_best_label.visible = false

	_on_build_mode_changed(GameState.build_mode)
	if shop_overlay.visible:
		refresh_shop_bar()


func _on_build_mode_changed(mode: GameState.BuildMode) -> void:
	var s_cnt := GameState.get_active_turret_count_for_id("sentry")
	var g_cnt := GameState.get_active_turret_count_for_id("gatling")
	var r_cnt := GameState.get_active_turret_count_for_id("rocket")
	var l_cnt := GameState.get_active_turret_count_for_id("laser")
	var b_cnt := GameState.get_active_barricade_count()
	var w_cnt := GameState.get_active_wire_count()

	for gid in GameState.GEAR_ORDER:
		var slot: Dictionary = _hotbar_slots.get(gid, {})
		if slot.is_empty():
			continue
		var btn: Button = slot["btn"]
		var slot_mode: GameState.BuildMode = GameState.GEAR_CATALOG[gid]["build_mode"]
		var stock := GameState.get_gear_stock(gid)
		var at_cap := GameState.is_gear_cap_reached(gid)
		if gid == "grenade":
			btn.modulate = Color.WHITE if GameState.grenade_ammo > 0 else Color(0.62, 0.62, 0.64)
		elif slot_mode == mode and mode != GameState.BuildMode.NONE:
			btn.modulate = Color(1.22, 0.96, 0.58)
		elif at_cap:
			btn.modulate = Color(0.75, 0.62, 0.62)
		elif stock <= 0:
			btn.modulate = Color(0.72, 0.72, 0.74)
		else:
			btn.modulate = Color.WHITE

	if is_instance_valid(_salvage_btn):
		_salvage_btn.modulate = Color(1.25, 0.88, 0.42) if mode == GameState.BuildMode.SALVAGE else Color.WHITE

	if mode == GameState.BuildMode.NONE:
		var is_playing := (GameState.phase == GameState.Phase.PLAYING)
		if is_playing:
			build_status_label.visible = false
			hint_label.text = PAD_COMBAT_HINT if _is_using_gamepad() else "WASD: Walk | SHIFT: Run | LMB: Shoot | RMB / G: Frag Grenade | F: Slash | SPACE: Jump | R: Reload | ESC: Pause"
		else:
			build_status_label.visible = true
			build_status_label.text = "SENTRY %d/%d | GATLING %d/%d | ROCKET %d/%d | LASER %d/%d | WALLS %d/%d | WIRES %d/%d  |  [B] 3D Shop | [X] Salvage" % [
				s_cnt, GameState.MAX_SENTRY_TURRETS,
				g_cnt, GameState.MAX_GATLING_TURRETS,
				r_cnt, GameState.MAX_ROCKET_TURRETS,
				l_cnt, GameState.MAX_LASER_TURRETS,
				b_cnt, GameState.MAX_BARRICADES,
				w_cnt, GameState.MAX_WIRES,
			]
			build_status_label.add_theme_color_override("font_color", Color(0.95, 0.80, 0.42))
			hint_label.text = PAD_PREP_HINT if _is_using_gamepad() else "PREP PHASE — [1-8]: Place Defenses | [B]: 3D Shop | [X]: Salvage | [RMB / G]: Frag | Start Wave when ready"
	elif mode == GameState.BuildMode.SALVAGE:
		build_status_label.text = "SALVAGE MODE — Hover a placed turret, barricade, or trap and Left-Click to reclaim 50% Scrap"
		build_status_label.add_theme_color_override("font_color", Color(0.98, 0.72, 0.25))
		hint_label.text = "SALVAGE DEFENSE: Left-Click highlighted structure to dismantle | Right-Click or ESC to cancel"
	else:
		var gid := GameState.get_gear_id_for_mode(mode)
		var info: Dictionary = GameState.GEAR_CATALOG.get(gid, {})
		var gname := String(info.get("name", "Defense"))
		var stock := GameState.get_gear_stock(gid)
		var lim := GameState.get_gear_limit(gid)
		var cur := GameState.get_active_count_for_gear(gid)
		if lim > 0:
			build_status_label.text = "DEPLOY %s — FREE (%d Ready) | Field: %d/%d | %s" % [gname.to_upper(), stock, cur, lim, String(info.get("desc", ""))]
		else:
			build_status_label.text = "DEPLOY %s — FREE (%d Ready) | %s" % [gname.to_upper(), stock, String(info.get("desc", ""))]
		build_status_label.add_theme_color_override("font_color", Color(0.45, 0.94, 0.56))
		hint_label.text = "DEPLOY %s (FREE • %d Ready): Left-Click in arena to place | Right-Click or ESC to cancel" % [gname.to_upper(), stock]


func _on_phase_changed(new_phase: GameState.Phase) -> void:
	hud_layer.visible = (new_phase == GameState.Phase.PLAYING or new_phase == GameState.Phase.PREP or new_phase == GameState.Phase.PAUSED)
	title_overlay.visible = false
	if is_instance_valid(_onboarding_screen):
		_onboarding_screen.visible = (new_phase == GameState.Phase.TITLE)
		if new_phase == GameState.Phase.TITLE and _onboarding_screen.has_method("refresh_all"):
			_onboarding_screen.refresh_all()
	if is_instance_valid(_intro_overlay):
		_intro_overlay.visible = (new_phase == GameState.Phase.INTRO)
	upgrade_overlay.visible = (new_phase == GameState.Phase.PERK)
	shop_overlay.visible = (new_phase == GameState.Phase.UPGRADE)
	pause_overlay.visible = (new_phase == GameState.Phase.PAUSED)
	gameover_overlay.visible = (new_phase == GameState.Phase.GAMEOVER)

	if new_phase == GameState.Phase.TITLE:
		toast_label.visible = false
		_toast_timer = 0.0
	elif new_phase == GameState.Phase.INTRO:
		toast_label.visible = false
		_toast_timer = 0.0
		var map_info := GameState.get_selected_map_info()
		if is_instance_valid(_intro_zone_lbl):
			_intro_zone_lbl.text = "HELICOPTER INSERTION  //  %s" % String(map_info.get("short", "RUINED INTERSECTION"))
			_intro_zone_lbl.add_theme_color_override("font_color", map_info.get("accent", Color(0.95, 0.65, 0.28)))
	elif new_phase == GameState.Phase.PERK:
		toast_label.visible = false
		_toast_timer = 0.0
		_populate_upgrade_cards()
	elif new_phase == GameState.Phase.UPGRADE:
		toast_label.visible = false
		_toast_timer = 0.0
		var cleared_w := maxi(1, GameState.wave - 1)
		if GameState.last_wave_scrap_bonus > 0:
			shop_title_label.text = "3D SUPPLY ARMORY — WAVE %d CLEARED (+%d SCRAP)" % [cleared_w, GameState.last_wave_scrap_bonus]
		else:
			shop_title_label.text = "3D SUPPLY ARMORY — WAVE %d" % GameState.wave
		shop_feedback_label.text = SHOP_PAD_HINT if _is_using_gamepad() else "Click any 3D item to inspect & buy with Scrap — Defenses deploy FREE!"
		refresh_shop_bar()
	elif new_phase == GameState.Phase.GAMEOVER:
		toast_label.visible = false
		_toast_timer = 0.0
		gameover_stats_label.text = "WAVES CLEARED: %d   |   INFECTED SLAIN: %d\nDEFENSES BUILT: %d   |   FINAL SCORE: %d" % [
			GameState.wave - 1,
			GameState.kills,
			GameState.defenses_built,
			GameState.score,
		]
		if GameState.is_new_record:
			gameover_record_label.text = "NEW SURVIVAL RECORD! (BEST: %d)" % GameState.high_score
		else:
			gameover_record_label.text = "BEST WAVE REACHED: %d   |   HIGH SCORE: %d" % [GameState.best_wave, GameState.high_score]

	if _is_using_gamepad():
		if new_phase == GameState.Phase.PAUSED:
			resume_btn.grab_focus()
		elif new_phase == GameState.Phase.GAMEOVER:
			redeploy_btn.grab_focus()

	refresh_hud()


func refresh_shop_bar() -> void:
	if not is_instance_valid(shop_overlay):
		return
	shop_hp_label.text = "%d/%d" % [int(ceil(GameState.player_hp)), int(ceil(GameState.player_max_hp))]
	shop_scrap_label.text = "%d SCRAP" % GameState.scrap

	var inspect_id := GameState.equipped_weapon_id
	if is_instance_valid(_shop_ref):
		var cand := String(_shop_ref.call("get_active_inspect_id"))
		if cand != "":
			inspect_id = cand

	var ammo_full := not GameState.is_any_carried_weapon_needing_ammo()
	shop_ammo_btn.text = "AMMO FULL" if ammo_full else ("RESTOCK AMMO (%d)" % GameState.AMMO_RESTOCK_COST)
	shop_ammo_btn.disabled = ammo_full or GameState.scrap < GameState.AMMO_RESTOCK_COST

	var maint := GameState.get_maintenance_summary()
	var tot_dmg := int(maint["total_damaged"])
	var tot_cost := int(maint["total_repair_cost"])
	if tot_dmg > 0:
		shop_repair_btn.text = "REPAIR %d (%d)" % [tot_dmg, tot_cost]
		shop_repair_btn.disabled = GameState.scrap < tot_cost
		shop_repair_btn.visible = true
	else:
		shop_repair_btn.text = "ALL OK"
		shop_repair_btn.disabled = true
		shop_repair_btn.visible = false

	shop_prep_btn.disabled = false
	shop_prep_btn.text = "RESUME WAVE" if GameState.enemies_remaining > 0 else "BUILD / PREP"
	shop_next_wave_btn.visible = (GameState.enemies_remaining <= 0)
	shop_next_wave_btn.disabled = false
	shop_next_wave_btn.text = "START WAVE %d" % GameState.wave

	var info := GameState.get_shop_item_info(inspect_id)
	if info.is_empty():
		return

	var accent: Color = info.get("accent_color", Color(0.95, 0.72, 0.30))
	shop_item_icon.texture = load(String(info.get("icon", "res://assets/icons/icon_weapon_pistol.png")))
	shop_item_name.text = String(info.get("name", "")).to_upper()
	shop_item_tag.text = String(info.get("status_tag", ""))
	shop_item_tag.add_theme_color_override("font_color", accent)
	shop_item_stats.text = String(info.get("stats_line", ""))
	shop_item_desc.text = String(info.get("desc", ""))

	var p_label := String(info.get("primary_label", ""))
	shop_primary_btn.visible = (p_label != "")
	shop_primary_btn.text = p_label
	shop_primary_btn.disabled = not bool(info.get("can_primary", false))
	if bool(info.get("equipped", false)):
		_style_weapon_btn(shop_primary_btn, Color(0.14, 0.28, 0.16, 0.96), Color(0.42, 0.92, 0.52, 0.95))
	elif bool(info.get("can_primary", false)):
		_style_weapon_btn(shop_primary_btn, Color(0.28, 0.20, 0.10, 0.96), Color(0.96, 0.68, 0.24, 0.95))
	else:
		_style_weapon_btn(shop_primary_btn, Color(0.13, 0.14, 0.16, 0.85), Color(0.32, 0.34, 0.38, 0.75))

	var s_label := String(info.get("secondary_label", ""))
	shop_secondary_btn.visible = (s_label != "")
	shop_secondary_btn.text = s_label
	shop_secondary_btn.disabled = not bool(info.get("can_secondary", false))
	_style_weapon_btn(shop_secondary_btn, Color(0.12, 0.24, 0.30, 0.96), Color(0.42, 0.88, 0.98, 0.95))


func restock_ammo() -> void:
	if GameState.purchase_ammo_restock():
		AudioManager.play_sfx("reload_done", -3.0, 0.04)
		show_shop_feedback("Ammo Restocked!", Color(0.45, 0.94, 0.56))
		if shop_overlay.visible:
			refresh_shop_bar()
			if is_instance_valid(_shop_ref) and _shop_ref.has_method("notify_supply_purchase"):
				_shop_ref.notify_supply_purchase("ammo")
	else:
		AudioManager.play_sfx("empty", -3.0)
		show_shop_feedback("Need %d Scrap or Ammo already full!" % GameState.AMMO_RESTOCK_COST, Color(0.96, 0.45, 0.32))


func repair_defenses() -> void:
	if not shop_repair_btn.visible:
		return
	var res := GameState.purchase_repair_all()
	if res > 0:
		AudioManager.play_sfx("place", -2.5, 0.04)
		show_shop_feedback("Repaired %d damaged defense(s)!" % res, Color(0.45, 0.94, 0.56))
		if shop_overlay.visible:
			refresh_shop_bar()
			if is_instance_valid(_shop_ref) and _shop_ref.has_method("notify_supply_purchase"):
				_shop_ref.notify_supply_purchase("repair")
	else:
		AudioManager.play_sfx("empty", -3.0)
		show_shop_feedback("Not enough Scrap to repair!", Color(0.96, 0.45, 0.32))


func _style_weapon_btn(btn: Button, bg: Color, border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = border
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_right = 4
	sb.corner_radius_bottom_left = 4
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = bg.lightened(0.12)
	sb_hover.border_color = border.lightened(0.20)
	var sb_dis := sb.duplicate() as StyleBoxFlat
	sb_dis.bg_color = Color(0.10, 0.11, 0.12, 0.72)
	sb_dis.border_color = Color(0.24, 0.25, 0.27, 0.65)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_hover)
	btn.add_theme_stylebox_override("disabled", sb_dis)


func _populate_upgrade_cards() -> void:
	for child in upgrade_cards_row.get_children():
		upgrade_cards_row.remove_child(child)
		child.queue_free()
	# Jump and confirm share a button, so ignore input briefly after the wave ends.
	_perk_input_lock = 0.45

	var bonus_txt := (" (+%d SCRAP)" % GameState.last_wave_scrap_bonus) if GameState.last_wave_scrap_bonus > 0 else ""
	upgrade_subtitle.text = "WAVE %d CLEARED%s — CHOOSE ONE PERK FOR WAVE %d" % [GameState.wave - 1, bonus_txt, GameState.wave]
	upgrade_title.text = "FIELD PERK"
	modal_scrap_lbl.text = "%d SCRAP" % GameState.scrap
	var choices := GameState.pick_random_upgrades(3)

	var pick_btns: Array[Button] = []
	_perk_choice_ids.clear()
	for i in range(choices.size()):
		var upg: Dictionary = choices[i]
		var upg_id := String(upg["id"])
		var rank := GameState.get_perk_rank(upg_id)
		var is_capstone := not GameState.is_perk_repeatable(upg_id) and rank + 1 == GameState.MAX_PERK_RANK
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(240, 190)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		card.add_child(vbox)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		vbox.add_child(top)

		var icon_tex := TextureRect.new()
		icon_tex.texture = load(String(upg["icon"]))
		icon_tex.custom_minimum_size = Vector2(36, 36)
		icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top.add_child(icon_tex)

		var title_box := VBoxContainer.new()
		title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_box.add_theme_constant_override("separation", 0)
		top.add_child(title_box)

		var tag_lbl := Label.new()
		tag_lbl.text = String(upg["tag"])
		if not GameState.is_perk_repeatable(upg_id):
			tag_lbl.text += "  •  RANK %d/%d" % [rank + 1, GameState.MAX_PERK_RANK]
		tag_lbl.add_theme_font_override("font", FONT_BOLD)
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.add_theme_color_override("font_color", Color(0.92, 0.56, 0.22))
		title_box.add_child(tag_lbl)

		var title_lbl := Label.new()
		title_lbl.text = String(upg["title"])
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_font_override("font", FONT_BOLD)
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_box.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(upg["desc"])
		if is_capstone:
			desc_lbl.text += "\n%s — %s" % [String(upg["capstone"]).to_upper(), String(upg["capstone_desc"])]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_lbl.add_theme_font_override("font", FONT_REGULAR)
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.83, 0.80))
		vbox.add_child(desc_lbl)

		var pick_btn := Button.new()
		pick_btn.text = "SELECT [%d]" % (i + 1)
		pick_btn.add_theme_font_size_override("font_size", 12)
		_style_weapon_btn(pick_btn, Color(0.20, 0.22, 0.24, 0.96), Color(0.76, 0.46, 0.22, 0.95))
		pick_btn.pressed.connect(_choose_perk.bind(upg_id))
		vbox.add_child(pick_btn)

		upgrade_cards_row.add_child(card)
		pick_btns.append(pick_btn)
		_perk_choice_ids.append(upg_id)

	for i in range(pick_btns.size()):
		pick_btns[i].focus_neighbor_left = pick_btns[i].get_path_to(pick_btns[posmod(i - 1, pick_btns.size())])
		pick_btns[i].focus_neighbor_right = pick_btns[i].get_path_to(pick_btns[(i + 1) % pick_btns.size()])
	if not pick_btns.is_empty():
		pick_btns[0].grab_focus()


func _choose_perk(perk_id: String) -> void:
	if GameState.phase != GameState.Phase.PERK or _perk_input_lock > 0.0:
		return
	AudioManager.play_sfx("ui_click", -2.5, 0.02)
	upgrade_chosen.emit(perk_id)


func show_toast(msg: String, color: Color = Color(0.95, 0.72, 0.30)) -> void:
	toast_label.text = msg
	toast_label.add_theme_color_override("font_color", color)
	toast_label.visible = true
	_toast_timer = 2.4
