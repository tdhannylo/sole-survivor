extends Node2D

const WeaponTypes := preload("res://Scripts/Weapons/weapon_types.gd")

const AURA_SCENE := preload("res://Entities/Weapons/aura.tscn")
const AXE_SCENE := preload("res://Entities/Weapons/axe_projectile.tscn")
const BOOMERANG_SCENE := preload("res://Entities/Weapons/boomerang_projectile.tscn")
const HOLY_WATER_SCENE := preload("res://Entities/Weapons/holy_water_projectile.tscn")
const KNIFE_SCENE := preload("res://Entities/Weapons/knife_projectile.tscn")

@export var axe_cooldown: float = 5.0
@export var boomerang_cooldown: float = 3.0
@export var holy_water_cooldown: float = 4.0
@export var knife_cooldown: float = 2.0

signal weapons_changed

var _player: CharacterBody2D
var _aura_instance: Node2D
var _boomerang_next_direction: float = 0.0
var _timers: Dictionary = {}
var weapon_levels: Dictionary = {}


func _ready() -> void:
	_player = get_parent() as CharacterBody2D


func activate_weapon(weapon_id: WeaponTypes.WeaponId) -> void:
	if not weapon_levels.has(weapon_id):
		weapon_levels[weapon_id] = 1

	match weapon_id:
		WeaponTypes.WeaponId.AURA:
			if not is_instance_valid(_aura_instance):
				_aura_instance = AURA_SCENE.instantiate()
				add_child(_aura_instance)
				_aura_instance.set_level(weapon_levels[weapon_id])
		WeaponTypes.WeaponId.AXE:
			_start_timed_weapon(weapon_id, _get_cooldown(weapon_id), _spawn_axe)
		WeaponTypes.WeaponId.BOOMERANG:
			_start_timed_weapon(weapon_id, _get_cooldown(weapon_id), _spawn_boomerang)
		WeaponTypes.WeaponId.HOLY_WATER:
			_start_timed_weapon(weapon_id, _get_cooldown(weapon_id), _spawn_holy_water)
		WeaponTypes.WeaponId.KNIFE:
			_start_timed_weapon(weapon_id, _get_cooldown(weapon_id), _spawn_knife)

	weapons_changed.emit()


func upgrade_weapon(weapon_id: WeaponTypes.WeaponId) -> bool:
	if not weapon_levels.has(weapon_id):
		return false
	var current_lvl: int = weapon_levels[weapon_id]
	if current_lvl >= WeaponTypes.MAX_LEVEL:
		return false
	weapon_levels[weapon_id] = current_lvl + 1

	if weapon_id == WeaponTypes.WeaponId.AURA and is_instance_valid(_aura_instance):
		_aura_instance.set_level(weapon_levels[weapon_id])
	elif _timers.has(weapon_id):
		var timer: Timer = _timers[weapon_id]
		timer.wait_time = _get_cooldown(weapon_id)

	weapons_changed.emit()
	return true


func get_weapon_level(weapon_id: WeaponTypes.WeaponId) -> int:
	return weapon_levels.get(weapon_id, 0)


func get_upgradeable_weapons() -> Array[WeaponTypes.WeaponId]:
	var list: Array[WeaponTypes.WeaponId] = []
	for weapon_id in weapon_levels.keys():
		if weapon_levels[weapon_id] < WeaponTypes.MAX_LEVEL:
			list.append(weapon_id)
	return list


func _get_cooldown(weapon_id: WeaponTypes.WeaponId) -> float:
	var lvl: int = weapon_levels.get(weapon_id, 1)
	var reduction: float = float(lvl - 1)
	match weapon_id:
		WeaponTypes.WeaponId.AXE:
			return maxf(2.0, axe_cooldown - reduction * 0.35)
		WeaponTypes.WeaponId.BOOMERANG:
			return boomerang_cooldown / float(mini(lvl, 4))
		WeaponTypes.WeaponId.HOLY_WATER:
			return maxf(1.8, holy_water_cooldown - reduction * 0.3)
		WeaponTypes.WeaponId.KNIFE:
			return maxf(0.8, knife_cooldown - reduction * 0.2)
	return 1.0


func _start_timed_weapon(weapon_id: WeaponTypes.WeaponId, cooldown: float, fire_callable: Callable) -> void:
	if _timers.has(weapon_id):
		return
	fire_callable.call()
	var timer := Timer.new()
	timer.wait_time = cooldown
	timer.one_shot = false
	timer.timeout.connect(fire_callable)
	add_child(timer)
	timer.start()
	_timers[weapon_id] = timer


func _spawn_projectile(scene: PackedScene, weapon_id: WeaponTypes.WeaponId) -> void:
	if not is_instance_valid(_player):
		return
	var stage := _player.get_parent()
	if not is_instance_valid(stage):
		return
	var projectile := scene.instantiate()
	stage.add_child(projectile)
	var lvl: int = weapon_levels.get(weapon_id, 1)
	if projectile.has_method("set_level"):
		projectile.set_level(lvl)
	if projectile.has_method("setup"):
		projectile.setup(_player)


func _spawn_axe() -> void:
	var level: int = weapon_levels.get(WeaponTypes.WeaponId.AXE, 1)
	var projectile_count: int = mini(level, 5)
	for i in range(projectile_count):
		var projectile := AXE_SCENE.instantiate()
		if not _add_projectile(projectile, WeaponTypes.WeaponId.AXE):
			return
		var angle_offset: float = (float(i) - float(projectile_count - 1) * 0.5) * 7.0
		projectile.setup(_player, angle_offset)


func _spawn_boomerang() -> void:
	var projectile := BOOMERANG_SCENE.instantiate()
	if not _add_projectile(projectile, WeaponTypes.WeaponId.BOOMERANG):
		return
	var facing_direction: float = 1.0 if _player.last_horizontal_direction == "right" else -1.0
	var level: int = weapon_levels.get(WeaponTypes.WeaponId.BOOMERANG, 1)
	var direction: float = facing_direction
	if level >= 2:
		direction = _boomerang_next_direction
		if is_zero_approx(direction):
			direction = facing_direction
		_boomerang_next_direction = -direction
	else:
		_boomerang_next_direction = -facing_direction
	projectile.setup(_player, direction)


func _spawn_holy_water() -> void:
	var projectile_count: int = mini(weapon_levels.get(WeaponTypes.WeaponId.HOLY_WATER, 1), 4)
	for _i in range(projectile_count):
		_spawn_projectile(HOLY_WATER_SCENE, WeaponTypes.WeaponId.HOLY_WATER)


func _spawn_knife() -> void:
	var projectile_count: int = mini(weapon_levels.get(WeaponTypes.WeaponId.KNIFE, 1), 4)
	for i in range(projectile_count):
		var projectile := KNIFE_SCENE.instantiate()
		if not _add_projectile(projectile, WeaponTypes.WeaponId.KNIFE):
			return
		var angle_offset: float = (float(i) - float(projectile_count - 1) * 0.5) * 10.0
		projectile.setup(_player, angle_offset)


func _add_projectile(projectile: Node2D, weapon_id: WeaponTypes.WeaponId) -> bool:
	if not is_instance_valid(_player):
		projectile.free()
		return false
	var stage := _player.get_parent()
	if not is_instance_valid(stage):
		projectile.free()
		return false
	stage.add_child(projectile)
	var lvl: int = weapon_levels.get(weapon_id, 1)
	if projectile.has_method("set_level"):
		projectile.set_level(lvl)
	return true
