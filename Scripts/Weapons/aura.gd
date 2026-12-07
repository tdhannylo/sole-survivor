extends Area2D

@export var base_damage: float = 48.0
@export var tick_interval: float = 0.25

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _damage: float = 48.0
var _tick_timer: float = 0.0


func _ready() -> void:
	if animated_sprite:
		animated_sprite.play("default")
	set_level(1)


func set_level(lvl: int) -> void:
	_damage = base_damage / 3.0 + float(lvl - 1) * 4.0
	var s: float = 1.0 + float(lvl - 1) * 0.12
	scale = Vector2(s, s)


func _physics_process(delta: float) -> void:
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		for body in get_overlapping_bodies():
			if body.has_method("take_damage"):
				body.take_damage(_damage)
