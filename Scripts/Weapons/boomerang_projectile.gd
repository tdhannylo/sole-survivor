extends Area2D

@export var deceleration: float = 340.0
@export var return_acceleration: float = 480.0
@export var max_return_speed: float = 420.0
@export var base_damage: float = 50.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _player: CharacterBody2D
var _dir_x: float = 1.0
var _outbound_speed: float = 0.0
var _return_speed: float = 40.0
var _returning: bool = false
var _damage: float = 50.0
var _hit_enemies: Array[Node2D] = []


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func set_level(lvl: int) -> void:
	_damage = base_damage + float(maxi(0, lvl - 4)) * 12.0


func _on_body_entered(body: Node2D) -> void:
	if body in _hit_enemies:
		return
	if body.has_method("take_damage"):
		_hit_enemies.append(body)
		body.take_damage(_damage)


func setup(player: CharacterBody2D, direction_override: float = 0.0) -> void:
	_player = player
	global_position = player.global_position
	_dir_x = direction_override
	if is_zero_approx(_dir_x):
		_dir_x = 1.0 if player.last_horizontal_direction == "right" else -1.0

	var cam_rect: Rect2 = player.get_camera_world_rect()
	var max_distance: float = cam_rect.size.x * 0.75
	_outbound_speed = sqrt(2.0 * deceleration * max_distance)

	if animated_sprite:
		animated_sprite.flip_h = _dir_x < 0.0
		animated_sprite.play("default")


func _physics_process(delta: float) -> void:
	if not _returning:
		_outbound_speed -= deceleration * delta
		global_position.x += _dir_x * maxf(_outbound_speed, 0.0) * delta
		if _outbound_speed <= 0.0:
			_returning = true
			_return_speed = 40.0
			_hit_enemies.clear()
		return

	if not is_instance_valid(_player):
		queue_free()
		return

	var to_player: Vector2 = _player.global_position - global_position
	var dist: float = to_player.length()
	_return_speed = minf(_return_speed + return_acceleration * delta, max_return_speed)
	var step: float = _return_speed * delta
	if dist <= maxf(10.0, step):
		queue_free()
		return
	global_position += to_player.normalized() * step
