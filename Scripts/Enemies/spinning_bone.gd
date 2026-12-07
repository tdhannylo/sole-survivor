extends Area2D

@export var speed: float = 110.0
@export var max_lifetime: float = 6.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var damage: float = 10.0
var _direction: Vector2 = Vector2.RIGHT
var _lifetime: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if animated_sprite:
		animated_sprite.play("default")


func setup(target_pos: Vector2, dmg: float) -> void:
	damage = dmg
	var diff := target_pos - global_position
	_direction = diff.normalized() if diff.length_squared() > 0.0 else Vector2.RIGHT


func _physics_process(delta: float) -> void:
	_lifetime += delta
	if _lifetime >= max_lifetime:
		queue_free()
		return
	global_position += _direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
		queue_free()
