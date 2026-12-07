extends Area2D

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if animated_sprite:
		animated_sprite.play("default")


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or not body.has_method("heal"):
		return
	var healed: bool = body.heal(body.get("max_hp") * 0.25)
	if healed:
		queue_free()
