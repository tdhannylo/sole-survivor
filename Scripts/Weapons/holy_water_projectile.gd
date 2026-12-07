extends Area2D

@export var fall_speed: float = 240.0
@export var flame_duration: float = 2.5
@export var base_damage: float = 48.0
@export var tick_interval: float = 0.5
@export var screen_margin: Vector2 = Vector2(32.0, 24.0)
@export var stage_margin: Vector2 = Vector2(24.0, 24.0)

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _target_pos: Vector2 = Vector2.ZERO
var _landed: bool = false
var _flame_timer: float = 0.0
var _damage: float = 48.0
var _tick_timer: float = 0.0


func set_level(lvl: int) -> void:
	_damage = base_damage + float(maxi(0, lvl - 4)) * 12.0
	flame_duration = 2.5 + float(maxi(0, lvl - 4)) * 0.4


func setup(player: CharacterBody2D) -> void:
	var cam_rect: Rect2 = player.get_camera_world_rect()
	var limits_rect: Rect2 = player.get_camera_limits_rect()

	var min_x: float = maxf(cam_rect.position.x + screen_margin.x, limits_rect.position.x + stage_margin.x)
	var max_x: float = minf(cam_rect.end.x - screen_margin.x, limits_rect.end.x - stage_margin.x)
	var min_y: float = maxf(cam_rect.position.y + screen_margin.y, limits_rect.position.y + stage_margin.y)
	var max_y: float = minf(cam_rect.end.y - screen_margin.y, limits_rect.end.y - stage_margin.y)

	if min_x > max_x:
		var mid_x: float = (min_x + max_x) * 0.5
		min_x = mid_x
		max_x = mid_x
	if min_y > max_y:
		var mid_y: float = (min_y + max_y) * 0.5
		min_y = mid_y
		max_y = mid_y

	var safe_rect := Rect2(min_x, min_y, max_x - min_x, max_y - min_y)
	var valid_enemies: Array[Node2D] = []
	for enemy in player.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and safe_rect.has_point(enemy.global_position):
			valid_enemies.append(enemy)

	if not valid_enemies.is_empty():
		var chosen := valid_enemies[randi() % valid_enemies.size()]
		_target_pos = chosen.global_position
	else:
		_target_pos = Vector2(randf_range(min_x, max_x), randf_range(min_y, max_y))
	global_position = Vector2(_target_pos.x, cam_rect.position.y - 16.0)
	z_index = 2

	if collision_shape:
		collision_shape.disabled = true
	if animated_sprite:
		animated_sprite.play("flask")


func _physics_process(delta: float) -> void:
	if not _landed:
		global_position.y += fall_speed * delta
		if global_position.y >= _target_pos.y:
			_on_landed()
		return

	_flame_timer -= delta
	if _flame_timer <= 0.0:
		queue_free()
		return

	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		for body in get_overlapping_bodies():
			if body.has_method("take_damage"):
				body.take_damage(_damage)


func _on_landed() -> void:
	_landed = true
	_flame_timer = flame_duration
	global_position = _target_pos
	z_index = 0
	if collision_shape:
		collision_shape.disabled = false
	if animated_sprite:
		animated_sprite.play("flames")
