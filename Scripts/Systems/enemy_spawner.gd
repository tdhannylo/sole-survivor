extends Node2D

const CROW_SCENE := preload("res://Entities/Enemies/crow.tscn")
const MINION_SCENE := preload("res://Entities/Enemies/minion.tscn")
const GRUNT_SCENE := preload("res://Entities/Enemies/grunt.tscn")
const RANGED_SCENE := preload("res://Entities/Enemies/ranged.tscn")

@export var initial_max_enemies: int = 20
@export var final_max_enemies: int = 70
@export var max_ranged_enemies: int = 5
@export var max_grunt_enemies: int = 10
@export var cap_increase_interval: float = 5.0
@export var initial_spawn_interval: float = 1.4
@export var min_spawn_interval: float = 0.45
@export var spawn_margin_outside_screen: float = 24.0
@export var stage_wall_margin: float = 24.0
@export var initial_speed_multiplier: float = 0.75
@export var max_speed_multiplier: float = 1.35
@export var enemy_spawn_radius: float = 16.0
@export var spawn_position_attempts: int = 32

var elapsed_time: float = 0.0
var _spawn_timer: float = 1.0
var _player: CharacterBody2D


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as CharacterBody2D


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		return

	elapsed_time += delta
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = get_current_spawn_interval()
		_try_spawn_enemy()


func get_current_enemy_cap() -> int:
	var bonus: int = int(elapsed_time / cap_increase_interval)
	return mini(final_max_enemies, initial_max_enemies + bonus)


func get_current_spawn_interval() -> float:
	return maxf(min_spawn_interval, initial_spawn_interval - elapsed_time * 0.004)


func get_hp_multiplier() -> float:
	return 1.0 + elapsed_time * 0.015


func get_damage_multiplier() -> float:
	return 1.0 + elapsed_time * 0.02


func get_speed_multiplier() -> float:
	return minf(max_speed_multiplier, initial_speed_multiplier + elapsed_time * 0.0025)


func _try_spawn_enemy() -> void:
	var active_count: int = get_tree().get_nodes_in_group("enemies").size()
	if active_count >= get_current_enemy_cap():
		return

	var spawn_pos: Vector2 = Vector2.INF
	for attempt in range(spawn_position_attempts):
		var candidate: Vector2 = _pick_offscreen_spawn_position()
		if _is_spawn_position_safe(candidate):
			spawn_pos = candidate
			break

	if not spawn_pos.is_finite():
		return

	var scene: PackedScene = _pick_enemy_scene()
	var stage := get_parent()
	if not is_instance_valid(stage):
		return

	var enemy := scene.instantiate()
	enemy.position = stage.to_local(spawn_pos)
	stage.add_child(enemy)
	if enemy.has_method("apply_difficulty"):
		enemy.apply_difficulty(get_hp_multiplier(), get_damage_multiplier(), get_speed_multiplier())


func _pick_enemy_scene() -> PackedScene:
	var can_spawn_ranged: bool = get_tree().get_nodes_in_group("ranged_enemies").size() < max_ranged_enemies
	var can_spawn_grunt: bool = get_tree().get_nodes_in_group("grunt_enemies").size() < max_grunt_enemies
	var roll: float = randf()

	if elapsed_time < 25.0:
		return MINION_SCENE if roll < 0.55 else CROW_SCENE
	if elapsed_time < 75.0:
		if roll < 0.40:
			return MINION_SCENE
		if roll < 0.80:
			return CROW_SCENE
		return RANGED_SCENE if can_spawn_ranged else MINION_SCENE

	if roll < 0.35:
		return MINION_SCENE
	if roll < 0.65:
		return CROW_SCENE
	if roll < 0.85:
		return RANGED_SCENE if can_spawn_ranged else CROW_SCENE
	return GRUNT_SCENE if can_spawn_grunt else MINION_SCENE


func _pick_offscreen_spawn_position() -> Vector2:
	var cam_rect: Rect2 = _player.get_camera_world_rect()
	var limits: Rect2 = _player.get_camera_limits_rect().grow(-stage_wall_margin)

	var candidates: Array[Vector2] = []
	var m: float = spawn_margin_outside_screen

	var min_y: float = maxf(limits.position.y, cam_rect.position.y - m)
	var max_y: float = minf(limits.end.y, cam_rect.end.y + m)
	var min_x: float = maxf(limits.position.x, cam_rect.position.x - m)
	var max_x: float = minf(limits.end.x, cam_rect.end.x + m)

	# Left of screen
	if cam_rect.position.x - m >= limits.position.x and min_y <= max_y:
		candidates.append(Vector2(cam_rect.position.x - m, randf_range(min_y, max_y)))
	# Right of screen
	if cam_rect.end.x + m <= limits.end.x and min_y <= max_y:
		candidates.append(Vector2(cam_rect.end.x + m, randf_range(min_y, max_y)))
	# Above screen
	if cam_rect.position.y - m >= limits.position.y and min_x <= max_x:
		candidates.append(Vector2(randf_range(min_x, max_x), cam_rect.position.y - m))
	# Below screen
	if cam_rect.end.y + m <= limits.end.y and min_x <= max_x:
		candidates.append(Vector2(randf_range(min_x, max_x), cam_rect.end.y + m))

	if candidates.is_empty():
		return Vector2(
			clampf(_player.global_position.x + 180.0, limits.position.x, limits.end.x),
			clampf(_player.global_position.y, limits.position.y, limits.end.y)
		)

	return candidates[randi() % candidates.size()]


func _is_spawn_position_safe(position: Vector2) -> bool:
	var space_state := get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = enemy_spawn_radius

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, position)
	query.collision_mask = 1 | 2 | 4
	query.collide_with_bodies = true
	query.collide_with_areas = false

	return space_state.intersect_shape(query, 1).is_empty()
