extends CharacterBody2D

const XP_GEM_SCENE := preload("res://Entities/Drops/xp_gem.tscn")
const HEALTH_PACK_SCENE := preload("res://Entities/Drops/health_pack.tscn")
const SPINNING_BONE_SCENE := preload("res://Entities/Enemies/spinning_bone.tscn")

const HEALTH_PACK_DROP_CHANCE: float = 0.05

@export var max_hp: float = 20.0
@export var move_speed: float = 45.0
@export var base_damage: float = 10.0
@export_enum("Green", "Blue", "Purple") var xp_color: int = 0
@export var is_ranged: bool = false
@export var fire_interval: float = 3.0
@export var enemy_group: String = ""

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var current_damage: float = 10.0
var _current_speed: float = 45.0
var _hp: float = 20.0
var _dead: bool = false
var _player: CharacterBody2D
var _fire_timer: float = 1.5
var _hit_flash_tween: Tween


func _ready() -> void:
	add_to_group("enemies")
	if not enemy_group.is_empty():
		add_to_group(enemy_group)
	collision_layer = 4
	collision_mask = 1
	_hp = max_hp
	_current_speed = move_speed
	current_damage = base_damage
	if animated_sprite:
		animated_sprite.play("move")
	_player = get_tree().get_first_node_in_group("player") as CharacterBody2D


func apply_difficulty(hp_mult: float, dmg_mult: float, speed_mult: float = 1.0) -> void:
	_hp = max_hp * hp_mult
	current_damage = base_damage * dmg_mult
	_current_speed = move_speed * speed_mult


func get_contact_damage() -> float:
	return current_damage


func _physics_process(delta: float) -> void:
	if _dead:
		return

	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		return

	if is_ranged:
		velocity = Vector2.ZERO
		if animated_sprite:
			animated_sprite.flip_h = _player.global_position.x < global_position.x
		_fire_timer -= delta
		if _fire_timer <= 0.0:
			_fire_timer = fire_interval
			_shoot_at_player()
		return

	var dir := (_player.global_position - global_position).normalized()
	velocity = dir * _current_speed
	move_and_slide()
	if animated_sprite and absf(dir.x) > 0.05:
		animated_sprite.flip_h = dir.x < 0.0


func _shoot_at_player() -> void:
	var stage := get_parent()
	if not is_instance_valid(stage) or not is_instance_valid(_player):
		return
	var spawn_node := get_node_or_null("SpinningBone_Spawn") as Node2D
	var spawn_pos := spawn_node.global_position if spawn_node else global_position
	var bone := SPINNING_BONE_SCENE.instantiate()
	stage.add_child(bone)
	bone.global_position = spawn_pos
	if bone.has_method("setup"):
		bone.setup(_player.global_position, current_damage)


func take_damage(amount: float) -> void:
	if _dead:
		return
	_hp -= amount
	_play_hit_flash()
	if _hp <= 0.0:
		_die()


func _play_hit_flash() -> void:
	if not animated_sprite:
		return
	if _hit_flash_tween and _hit_flash_tween.is_valid():
		_hit_flash_tween.kill()
	animated_sprite.modulate = Color(1.8, 0.45, 0.45, 1.0)
	_hit_flash_tween = create_tween()
	_hit_flash_tween.tween_property(animated_sprite, "modulate", Color.WHITE, 0.12)


func _die() -> void:
	_dead = true
	remove_from_group("enemies")
	if not enemy_group.is_empty():
		remove_from_group(enemy_group)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	var stage := get_parent()
	if is_instance_valid(stage):
		var gem := XP_GEM_SCENE.instantiate()
		stage.add_child(gem)
		if gem.has_method("setup"):
			gem.setup(xp_color, global_position)
		if randf() < HEALTH_PACK_DROP_CHANCE:
			var health_pack := HEALTH_PACK_SCENE.instantiate()
			stage.add_child(health_pack)
			health_pack.global_position = global_position

	if animated_sprite and animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(&"death"):
		animated_sprite.play("death")
		animated_sprite.animation_finished.connect(queue_free, CONNECT_ONE_SHOT)
	else:
		queue_free()
