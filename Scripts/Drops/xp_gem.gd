extends Area2D

enum XpColor { GREEN, BLUE, PURPLE }

const XP_VALUES := {
	XpColor.GREEN: 10,
	XpColor.BLUE: 25,
	XpColor.PURPLE: 50,
}

const ANIMATIONS := {
	XpColor.GREEN: &"green",
	XpColor.BLUE: &"blue",
	XpColor.PURPLE: &"purple",
}

@export var xp_color: XpColor = XpColor.GREEN
@export var magnet_radius: float = 40.0
@export var pull_speed: float = 160.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var xp_value: int = 10
var _player: Node2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_apply_color()
	_player = get_tree().get_first_node_in_group("player") as Node2D


func setup(color: XpColor, pos: Vector2) -> void:
	xp_color = color
	global_position = pos
	_apply_color()


func _apply_color() -> void:
	xp_value = XP_VALUES.get(xp_color, 10)
	if animated_sprite:
		animated_sprite.play(ANIMATIONS.get(xp_color, &"green"))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		return
	var to_player: Vector2 = _player.global_position - global_position
	var dist: float = to_player.length()
	if dist <= magnet_radius and dist > 0.0:
		global_position += to_player.normalized() * pull_speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("gain_xp"):
		body.gain_xp(xp_value)
		queue_free()
