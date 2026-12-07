extends Area2D

@export var projectile_gravity: float = 420.0
@export var launch_angle_deg: float = 70.0
@export var apex_top_margin: float = 12.0
@export var base_damage: float = 55.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _player: CharacterBody2D
var _velocity: Vector2 = Vector2.ZERO
var _damage: float = 55.0
var _hit_enemies: Array[Node2D] = []


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func set_level(lvl: int) -> void:
	_damage = base_damage + float(lvl - 1) * (15.0 / 7.0)


func _on_body_entered(body: Node2D) -> void:
	if body in _hit_enemies:
		return
	if body.has_method("take_damage"):
		_hit_enemies.append(body)
		body.take_damage(_damage)


func setup(player: CharacterBody2D, angle_offset_deg: float = 0.0) -> void:
	_player = player
	global_position = player.global_position

	var dir_x: float
	if player.last_direction == "left":
		dir_x = -1.0
	elif player.last_direction == "right":
		dir_x = 1.0
	else:
		dir_x = 1.0 if player.last_horizontal_direction == "right" else -1.0

	var cam_rect: Rect2 = player.get_camera_world_rect()
	var target_apex_y: float = cam_rect.position.y + apex_top_margin
	var rise_height: float = maxf(24.0, global_position.y - target_apex_y)

	var vy0: float = -sqrt(2.0 * projectile_gravity * rise_height)
	var vx: float = dir_x * absf(vy0) / tan(deg_to_rad(launch_angle_deg))
	_velocity = Vector2(vx, vy0).rotated(deg_to_rad(angle_offset_deg))

	if animated_sprite:
		animated_sprite.flip_h = dir_x < 0.0
		animated_sprite.play("default")


func _physics_process(delta: float) -> void:
	_velocity.y += projectile_gravity * delta
	global_position += _velocity * delta

	if _velocity.y > 0.0:
		if not is_instance_valid(_player):
			queue_free()
			return
		var current_cam_rect: Rect2 = _player.get_camera_world_rect().grow(10.0)
		if not current_cam_rect.has_point(global_position):
			queue_free()
