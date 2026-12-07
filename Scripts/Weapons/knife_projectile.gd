extends Area2D

@export var speed: float = 260.0
@export var max_lifetime: float = 5.0
@export var base_damage: float = 48.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

const DIRECTION_VECTORS := {
	"right": Vector2.RIGHT,
	"down": Vector2.DOWN,
	"left": Vector2.LEFT,
	"up": Vector2.UP,
}

var _player: CharacterBody2D
var _direction: Vector2 = Vector2.RIGHT
var _lifetime: float = 0.0
var _damage: float = 48.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func set_level(lvl: int) -> void:
	_damage = base_damage + float(maxi(0, lvl - 4)) * (10.0 / 7.0)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(_damage)
		queue_free()


func setup(player: CharacterBody2D, angle_offset_deg: float = 0.0) -> void:
	_player = player
	global_position = player.global_position
	_direction = DIRECTION_VECTORS.get(player.last_direction, Vector2.RIGHT).rotated(deg_to_rad(angle_offset_deg))
	rotation = _direction.angle()

	if animated_sprite:
		animated_sprite.play("default")


func _physics_process(delta: float) -> void:
	_lifetime += delta
	global_position += _direction * speed * delta

	if _lifetime >= max_lifetime:
		queue_free()
		return

	if is_instance_valid(_player):
		var cam_rect: Rect2 = _player.get_camera_world_rect().grow(16.0)
		if not cam_rect.has_point(global_position):
			queue_free()
