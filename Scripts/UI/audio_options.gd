extends PanelContainer

signal back_requested

@onready var volume_label: Label = $VBox/VolumeLabel
@onready var volume_slider: HSlider = $VBox/VolumeSlider
@onready var mute_button: Button = $VBox/MuteButton
@onready var back_button: Button = $VBox/BackButton

var _master_bus_index: int = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -200.0
	offset_top = -130.0
	offset_right = 200.0
	offset_bottom = 130.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH

	_master_bus_index = AudioServer.get_bus_index("Master")
	if _master_bus_index < 0:
		push_error("Audio bus 'Master' was not found.")
		return

	var volume_percent: float = db_to_linear(AudioServer.get_bus_volume_db(_master_bus_index)) * 100.0
	volume_slider.set_value_no_signal(roundf(volume_percent))
	_update_volume_label(volume_slider.value)
	mute_button.button_pressed = AudioServer.is_bus_mute(_master_bus_index)
	_update_mute_button_text()

	volume_slider.value_changed.connect(_on_volume_changed)
	mute_button.toggled.connect(_on_mute_toggled)
	back_button.pressed.connect(_on_back_pressed)


func _on_volume_changed(value: float) -> void:
	_update_volume_label(value)
	var linear_volume: float = value / 100.0
	var volume_db: float = linear_to_db(linear_volume) if linear_volume > 0.0 else -80.0
	AudioServer.set_bus_volume_db(_master_bus_index, volume_db)
	if value > 0.0 and AudioServer.is_bus_mute(_master_bus_index):
		AudioServer.set_bus_mute(_master_bus_index, false)
		mute_button.set_pressed_no_signal(false)
		_update_mute_button_text()


func _on_mute_toggled(is_muted: bool) -> void:
	AudioServer.set_bus_mute(_master_bus_index, is_muted)
	_update_mute_button_text()


func _update_volume_label(value: float) -> void:
	volume_label.text = "Volume: %d%%" % int(roundf(value))


func _update_mute_button_text() -> void:
	mute_button.text = "Unmute" if mute_button.button_pressed else "Mute"


func _on_back_pressed() -> void:
	back_requested.emit()
