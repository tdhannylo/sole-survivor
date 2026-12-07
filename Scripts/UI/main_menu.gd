extends Control

const HighScores := preload("res://Scripts/Systems/high_scores.gd")
const MAIN_STAGE_PATH: String = "res://Scenes/main_stage.tscn"

@onready var center_container: CenterContainer = $CenterContainer
@onready var start_button: Button = $CenterContainer/MainPanel/VBox/StartRow/StartButton
@onready var options_button: Button = $CenterContainer/MainPanel/VBox/OptionsRow/OptionsButton
@onready var scores_button: Button = $CenterContainer/MainPanel/VBox/ScoresRow/ScoresButton
@onready var tutorial_button: Button = $CenterContainer/MainPanel/VBox/TutorialRow/TutorialButton
@onready var quit_button: Button = $CenterContainer/MainPanel/VBox/QuitRow/QuitButton
@onready var audio_options: PanelContainer = $AudioOptions
@onready var scores_container: CenterContainer = $ScoresContainer
@onready var score_list: VBoxContainer = $ScoresContainer/ScoresPanel/VBox/ScoreList
@onready var scores_back_button: Button = $ScoresContainer/ScoresPanel/VBox/BackRow/BackButton
@onready var tutorial_container: CenterContainer = $TutorialContainer
@onready var tutorial_back_button: Button = $TutorialContainer/TutorialPanel/VBox/BackRow/BackButton


func _ready() -> void:
	HighScores.reset_scores_once()
	start_button.pressed.connect(_on_start_pressed)
	options_button.pressed.connect(_on_options_pressed)
	scores_button.pressed.connect(_on_scores_pressed)
	tutorial_button.pressed.connect(_on_tutorial_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	audio_options.back_requested.connect(_on_audio_options_back)
	scores_back_button.pressed.connect(_on_scores_back_pressed)
	tutorial_back_button.pressed.connect(_on_tutorial_back_pressed)
	start_button.grab_focus()


func _on_start_pressed() -> void:
	var error: Error = get_tree().change_scene_to_file(MAIN_STAGE_PATH)
	if error != OK:
		push_error("Could not load the main stage: %s" % error_string(error))


func _on_options_pressed() -> void:
	center_container.hide()
	audio_options.show()
	audio_options.get_node("VBox/VolumeSlider").grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_scores_pressed() -> void:
	center_container.hide()
	scores_container.show()
	_refresh_scores()
	scores_back_button.grab_focus()


func _refresh_scores() -> void:
	var scores: Array[int] = HighScores.get_top_scores()
	var rows: Array[Node] = score_list.get_children()
	for i in range(rows.size()):
		var score_label := rows[i] as Label
		if i < scores.size():
			score_label.text = "%d. %s" % [i + 1, HighScores.format_time(scores[i])]
		else:
			score_label.text = "%d. --:--:--" % [i + 1]


func _on_scores_back_pressed() -> void:
	scores_container.hide()
	center_container.show()
	scores_button.grab_focus()


func _on_tutorial_pressed() -> void:
	center_container.hide()
	tutorial_container.show()
	tutorial_back_button.grab_focus()


func _on_tutorial_back_pressed() -> void:
	tutorial_container.hide()
	center_container.show()
	tutorial_button.grab_focus()


func _on_audio_options_back() -> void:
	audio_options.hide()
	center_container.show()
	options_button.grab_focus()
