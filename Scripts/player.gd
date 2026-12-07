extends CharacterBody2D

const WeaponTypes := preload("res://Scripts/Weapons/weapon_types.gd")

signal health_changed(current_hp: float, max_hp: float)
signal xp_changed(current_xp: int, xp_needed: int, level: int)
signal leveled_up(new_level: int)
signal player_died

const SPEED = 100.0
const MAX_WEAPONS = 3
const INVULNERABILITY_DURATION = 0.25
const ENEMY_TOUCH_SPEED_MULT = 0.75

@export var max_hp: float = 100.0
@export var bat_damage: float = 50.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var bat: Node2D = $Bat
@onready var bat_sprite: AnimatedSprite2D = $Bat/AnimatedSprite2D
@onready var bat_hitbox: Area2D = $Bat/Hitbox
@onready var bat_hitbox_shape: CollisionShape2D = $Bat/Hitbox/CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var weapon_controller: Node2D = $WeaponController

var last_direction = "down"
var last_horizontal_direction = "right"
var is_attacking = false
var collected_weapons: Array[WeaponTypes.WeaponId] = []

var hp: float = 100.0
var level: int = 1
var xp: int = 0
var xp_to_next_level: int = 30
var bat_level: int = 1

var _invuln_timer: float = 0.0
var _is_dead: bool = false
var _overlapping_enemies: Array[Node2D] = []
var _bat_hit_enemies: Array[Node2D] = []
var _damage_tween: Tween

var weapon_positions = {
	"down": Vector2(-2, 6),
	"up": Vector2(2, -3),
	"left": Vector2(0, -1),
	"right": Vector2(0, -1)
}


func _ready() -> void:
	add_to_group("player")
	hp = max_hp
	bat.visible = false
	camera.limit_left = -480
	camera.limit_top = -272
	camera.limit_right = 480
	camera.limit_bottom = 288

	if hurtbox:
		hurtbox.body_entered.connect(_on_hurtbox_body_entered)
		hurtbox.body_exited.connect(_on_hurtbox_body_exited)
	if bat_hitbox:
		bat_hitbox.body_entered.connect(_on_bat_hitbox_body_entered)

	health_changed.emit(hp, max_hp)
	xp_changed.emit(xp, xp_to_next_level, level)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)

	_cleanup_overlapping_enemies()
	if not _overlapping_enemies.is_empty() and _invuln_timer <= 0.0:
		var enemy := _overlapping_enemies[0]
		if hurtbox.overlaps_body(enemy):
			var dmg: float = enemy.get_contact_damage() if enemy.has_method("get_contact_damage") else 10.0
			take_damage(dmg)

	var direction := Input.get_vector("left", "right", "up", "down")

	if Input.is_action_just_pressed("attack") and not is_attacking:
		attack()

	if is_attacking:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var current_speed := SPEED
	if not _overlapping_enemies.is_empty() and hurtbox.overlaps_body(_overlapping_enemies[0]):
		current_speed *= ENEMY_TOUCH_SPEED_MULT

	velocity = direction * current_speed
	move_and_slide()

	if direction != Vector2.ZERO:
		if direction.x != 0.0:
			last_horizontal_direction = "right" if direction.x > 0.0 else "left"
		if abs(direction.x) > abs(direction.y):
			last_direction = "right" if direction.x > 0 else "left"
		else:
			last_direction = "down" if direction.y > 0 else "up"

		animated_sprite.play("run_" + last_direction)
	else:
		animated_sprite.play("idle_" + last_direction)

	update_bat()


func update_bat() -> void:
	bat.position = weapon_positions[last_direction]


func attack() -> void:
	is_attacking = true
	bat.visible = true
	_bat_hit_enemies.clear()
	if bat_hitbox_shape:
		bat_hitbox_shape.set_deferred("disabled", false)
	bat_sprite.play("bat_" + last_direction + "_attack")


func _on_animated_sprite_2d_animation_finished() -> void:
	if is_attacking:
		is_attacking = false
		bat.visible = false
		if bat_hitbox_shape:
			bat_hitbox_shape.set_deferred("disabled", true)


func _on_bat_hitbox_body_entered(body: Node2D) -> void:
	if body in _bat_hit_enemies:
		return
	if body.has_method("take_damage"):
		_bat_hit_enemies.append(body)
		body.take_damage(bat_damage)


func _on_hurtbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies") and body not in _overlapping_enemies:
		_overlapping_enemies.append(body)


func _on_hurtbox_body_exited(body: Node2D) -> void:
	_overlapping_enemies.erase(body)


func _cleanup_overlapping_enemies() -> void:
	for i in range(_overlapping_enemies.size() - 1, -1, -1):
		var enemy := _overlapping_enemies[i]
		if not is_instance_valid(enemy) or not enemy.is_in_group("enemies"):
			_overlapping_enemies.remove_at(i)


func take_damage(amount: float) -> void:
	if _is_dead or _invuln_timer > 0.0:
		return

	# Never allow a single hit to one-shot the player even at high scaling
	var capped_damage: float = minf(amount, max_hp * 0.45)
	hp = maxf(0.0, hp - capped_damage)
	_invuln_timer = INVULNERABILITY_DURATION
	_play_damage_flash()
	health_changed.emit(hp, max_hp)

	if hp <= 0.0:
		_die()


func heal(amount: float) -> bool:
	if _is_dead or amount <= 0.0 or hp >= max_hp:
		return false
	hp = minf(max_hp, hp + amount)
	health_changed.emit(hp, max_hp)
	return true


func upgrade_bat() -> bool:
	if bat_level >= WeaponTypes.MAX_LEVEL:
		return false
	bat_level += 1
	bat_damage += 12.0
	return true


func _play_damage_flash() -> void:
	if not animated_sprite:
		return
	if _damage_tween and _damage_tween.is_valid():
		_damage_tween.kill()
	animated_sprite.modulate = Color(1.8, 0.35, 0.35, 1.0)
	_damage_tween = create_tween()
	_damage_tween.tween_property(animated_sprite, "modulate", Color.WHITE, INVULNERABILITY_DURATION)


func _die() -> void:
	_is_dead = true
	is_attacking = false
	bat.visible = false
	if bat_hitbox_shape:
		bat_hitbox_shape.set_deferred("disabled", true)
	if animated_sprite and animated_sprite.sprite_frames.has_animation(&"death"):
		animated_sprite.play("death")
	player_died.emit()


func gain_xp(amount: int) -> void:
	if _is_dead or amount <= 0:
		return
	xp += amount
	while xp >= xp_to_next_level:
		xp -= xp_to_next_level
		level += 1
		xp_to_next_level = int(round(float(xp_to_next_level) * 1.35))
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_to_next_level, level)


func collect_weapon(weapon_id: WeaponTypes.WeaponId) -> bool:
	if collected_weapons.size() >= MAX_WEAPONS or weapon_id in collected_weapons:
		return false
	collected_weapons.append(weapon_id)
	weapon_controller.activate_weapon(weapon_id)
	if collected_weapons.size() >= MAX_WEAPONS:
		get_tree().call_group("weapon_pickups", "queue_free")
	return true


func get_camera_world_rect() -> Rect2:
	var cam_center := camera.get_screen_center_position()
	var view_size := get_viewport_rect().size / camera.zoom
	return Rect2(cam_center - view_size * 0.5, view_size)


func get_camera_limits_rect() -> Rect2:
	return Rect2(
		Vector2(camera.limit_left, camera.limit_top),
		Vector2(camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
	)
