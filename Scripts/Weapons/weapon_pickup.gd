@tool
extends Area2D

const WeaponTypes := preload("res://Scripts/Weapons/weapon_types.gd")

@export var weapon_id: WeaponTypes.WeaponId = WeaponTypes.WeaponId.KNIFE:
	set(value):
		weapon_id = value
		_update_icon()

@onready var sprite: Sprite2D = $Sprite2D

var _bob_time: float = 0.0
var _base_sprite_y: float = 0.0


func _ready() -> void:
	if sprite:
		_base_sprite_y = sprite.position.y
	_update_icon()
	if not Engine.is_editor_hint():
		add_to_group("weapon_pickups")
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not sprite:
		return
	_bob_time += delta
	sprite.position.y = _base_sprite_y + sin(_bob_time * 3.0) * 2.0


func _update_icon() -> void:
	if not is_node_ready():
		return
	var icon_path: String = WeaponTypes.ICONS.get(weapon_id, "")
	if not icon_path.is_empty() and sprite:
		sprite.texture = load(icon_path)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("collect_weapon") and body.collect_weapon(weapon_id):
		queue_free()
