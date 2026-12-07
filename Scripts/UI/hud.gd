extends CanvasLayer

const HighScores := preload("res://Scripts/Systems/high_scores.gd")
const WeaponTypes := preload("res://Scripts/Weapons/weapon_types.gd")
const MAIN_MENU_PATH: String = "res://Scenes/main_menu.tscn"

@onready var health_bar: ProgressBar = $MarginContainer/TopRow/LeftColumn/HealthBar
@onready var health_label: Label = $MarginContainer/TopRow/LeftColumn/HealthBar/HealthLabel
@onready var xp_bar: ProgressBar = $MarginContainer/TopRow/LeftColumn/XpBar
@onready var xp_label: Label = $MarginContainer/TopRow/LeftColumn/XpBar/XpLabel
@onready var slots_container: HBoxContainer = $MarginContainer/TopRow/LeftColumn/WeaponSlots
@onready var stats_label: Label = $MarginContainer/TopRow/StatsLabel

@onready var level_up_panel: PanelContainer = $LevelUpPanel
@onready var level_up_title: Label = $LevelUpPanel/VBox/TitleLabel
@onready var level_up_choices: VBoxContainer = $LevelUpPanel/VBox/ChoicesContainer

@onready var game_over_panel: PanelContainer = $GameOverPanel
@onready var restart_button: Button = $GameOverPanel/VBox/RestartButton
@onready var pause_panel: PanelContainer = $PausePanel
@onready var resume_button: Button = $PausePanel/VBox/ResumeRow/ResumeButton
@onready var pause_options_button: Button = $PausePanel/VBox/OptionsRow/OptionsButton
@onready var main_menu_button: Button = $PausePanel/VBox/MainMenuRow/MainMenuButton
@onready var audio_options: PanelContainer = $AudioOptions

var _player: CharacterBody2D
var _weapon_controller: Node2D
var _spawner: Node2D
var _elapsed_seconds: float = 0.0
var _elapsed_centiseconds: int = 0
var _timer_running: bool = true
var _score_saved: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	level_up_panel.visible = false
	game_over_panel.visible = false
	pause_panel.visible = false
	audio_options.visible = false
	restart_button.pressed.connect(_on_restart_pressed)
	resume_button.pressed.connect(_on_resume_pressed)
	pause_options_button.pressed.connect(_on_pause_options_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	audio_options.back_requested.connect(_on_audio_options_back)

	_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	_spawner = get_parent().get_node_or_null("EnemySpawner") as Node2D

	if is_instance_valid(_player):
		_weapon_controller = _player.get_node_or_null("WeaponController") as Node2D
		_player.health_changed.connect(_on_health_changed)
		_player.xp_changed.connect(_on_xp_changed)
		_player.leveled_up.connect(_on_leveled_up)
		_player.player_died.connect(_on_player_died)
		if is_instance_valid(_weapon_controller):
			_weapon_controller.weapons_changed.connect(_refresh_weapon_slots)

		_on_health_changed(_player.hp, _player.max_hp)
		_on_xp_changed(_player.xp, _player.xp_to_next_level, _player.level)
		_refresh_weapon_slots()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if level_up_panel.visible or game_over_panel.visible:
		return
	if audio_options.visible:
		_on_audio_options_back()
		get_viewport().set_input_as_handled()
		return

	pause_panel.visible = not pause_panel.visible
	get_tree().paused = pause_panel.visible
	if pause_panel.visible:
		resume_button.grab_focus()
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _timer_running and not get_tree().paused:
		_elapsed_seconds += _delta
		_elapsed_centiseconds = int(floor(_elapsed_seconds * 100.0))

	if not is_instance_valid(_spawner):
		return
	var count: int = get_tree().get_nodes_in_group("enemies").size()
	var cap: int = _spawner.get_current_enemy_cap()
	stats_label.text = "%s  |  Inimigos: %d/%d" % [
		HighScores.format_time(_elapsed_centiseconds),
		count,
		cap,
	]


func _on_health_changed(current_hp: float, max_hp: float) -> void:
	health_bar.max_value = max_hp
	health_bar.value = current_hp
	health_label.text = "HP: %d / %d" % [int(ceil(current_hp)), int(max_hp)]


func _on_xp_changed(current_xp: int, xp_needed: int, current_level: int) -> void:
	xp_bar.max_value = xp_needed
	xp_bar.value = current_xp
	var remaining: int = maxi(0, xp_needed - current_xp)
	xp_label.text = "Nível %d  |  XP: %d/%d (Faltam %d)" % [current_level, current_xp, xp_needed, remaining]


func _refresh_weapon_slots() -> void:
	if not is_instance_valid(_player):
		return
	var slots := slots_container.get_children()
	for i in range(slots.size()):
		var slot := slots[i]
		var icon_rect := slot.get_node("VBox/Icon") as TextureRect
		var lvl_label := slot.get_node("VBox/LevelLabel") as Label
		if i < _player.collected_weapons.size():
			var w_id: WeaponTypes.WeaponId = _player.collected_weapons[i]
			icon_rect.texture = load(WeaponTypes.ICONS[w_id])
			var lvl: int = _weapon_controller.get_weapon_level(w_id) if is_instance_valid(_weapon_controller) else 1
			lvl_label.text = "Nv %d" % lvl
		else:
			icon_rect.texture = null
			lvl_label.text = "Vazio"


func _on_leveled_up(new_level: int) -> void:
	for child in level_up_choices.get_children():
		child.queue_free()

	level_up_title.text = "Nível %d! Escolha uma melhoria:" % new_level

	var upgradeable: Array[WeaponTypes.WeaponId] = []
	if is_instance_valid(_weapon_controller):
		upgradeable = _weapon_controller.get_upgradeable_weapons()

	for w_id in upgradeable:
		var cur_lvl: int = _weapon_controller.get_weapon_level(w_id)
		var btn := Button.new()
		btn.icon = load(WeaponTypes.ICONS[w_id])
		btn.text = "%s  (Nv %d -> Nv %d)" % [WeaponTypes.NAMES[w_id], cur_lvl, cur_lvl + 1]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(280, 40)
		btn.pressed.connect(_on_upgrade_weapon_chosen.bind(w_id))
		level_up_choices.add_child(btn)

	if is_instance_valid(_player) and _player.bat_level < WeaponTypes.MAX_LEVEL:
		var bat_btn := Button.new()
		bat_btn.text = "Taco  (Nv %d -> Nv %d)" % [_player.bat_level, _player.bat_level + 1]
		bat_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bat_btn.custom_minimum_size = Vector2(280, 40)
		bat_btn.pressed.connect(_on_upgrade_bat_chosen)
		level_up_choices.add_child(bat_btn)

	if level_up_choices.get_child_count() == 0:
		var heal_btn := Button.new()
		heal_btn.text = "Recuperar +25 HP"
		heal_btn.custom_minimum_size = Vector2(280, 40)
		heal_btn.pressed.connect(_on_heal_chosen)
		level_up_choices.add_child(heal_btn)

	level_up_panel.visible = true
	get_tree().paused = true


func _on_upgrade_weapon_chosen(weapon_id: WeaponTypes.WeaponId) -> void:
	if is_instance_valid(_weapon_controller):
		_weapon_controller.upgrade_weapon(weapon_id)
	_close_level_up()


func _on_upgrade_bat_chosen() -> void:
	if is_instance_valid(_player):
		_player.upgrade_bat()
	_close_level_up()


func _on_heal_chosen() -> void:
	if is_instance_valid(_player):
		_player.heal(25.0)
	_close_level_up()


func _close_level_up() -> void:
	level_up_panel.visible = false
	get_tree().paused = false
	_refresh_weapon_slots()


func _on_player_died() -> void:
	_timer_running = false
	_elapsed_centiseconds = int(floor(_elapsed_seconds * 100.0))
	if not _score_saved:
		HighScores.record_score(_elapsed_centiseconds)
		_score_saved = true
	game_over_panel.visible = true
	get_tree().paused = true


func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_resume_pressed() -> void:
	pause_panel.hide()
	get_tree().paused = false


func _on_pause_options_pressed() -> void:
	pause_panel.hide()
	audio_options.show()
	audio_options.get_node("VBox/VolumeSlider").grab_focus()


func _on_audio_options_back() -> void:
	audio_options.hide()
	pause_panel.show()
	pause_options_button.grab_focus()


func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(MAIN_MENU_PATH)
	if error != OK:
		push_error("Could not load the main menu: %s" % error_string(error))
