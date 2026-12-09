class_name PlayerHealth
extends Node

signal health_changed(current_health: int, maximum_health: int)
signal damage_accepted(amount: int, current_health: int, maximum_health: int)
signal died

@export_range(1, 100, 1) var maximum_health: int = 5
@export_range(0.0, 5.0, 0.05) var invulnerability_duration: float = 0.5

var current_health: int
var _base_maximum_health: int = 5
var _permanent_bonus_applied: bool = false
var _invulnerability_remaining: float = 0.0
var _aegis_rank_applied: int = 0
var _aegis_blocks_remaining: int = 0

const UpgradeCatalogScript = preload("res://scripts/progression/upgrade_catalog.gd")
const ShopItemCatalogScript = preload("res://scripts/progression/shop_item_catalog.gd")

var is_dead: bool:
	get:
		return current_health <= 0
var is_invulnerable: bool:
	get:
		return _invulnerability_remaining > 0.0

func _ready() -> void:
	_base_maximum_health = maxi(maximum_health, 1)
	current_health = maxi(maximum_health, 1)
	health_changed.emit(current_health, maximum_health)

func apply_permanent_health_bonus(amount: int, fill: bool) -> void:
	if _permanent_bonus_applied:
		return
	_permanent_bonus_applied = true
	var bonus := clampi(amount, 0, maxi(0, 100 - _base_maximum_health))
	_base_maximum_health += bonus
	if fill and bonus > 0:
		maximum_health += bonus
		current_health += bonus
		health_changed.emit(current_health, maximum_health)

func get_base_maximum_health() -> int:
	return _base_maximum_health

func apply_run_build(build: RunBuild, acquired_upgrade_id: StringName = &"", previous_rank: int = 0) -> void:
	var chassis_rank := build.count_for(&"chassi_reforcado") if build != null else 0
	maximum_health = UpgradeCatalogScript.maximum_health(_base_maximum_health, chassis_rank)
	current_health = clampi(current_health, 0, maximum_health)
	if not acquired_upgrade_id.is_empty() and current_health > 0:
		var recovered := UpgradeCatalogScript.acquisition_heal(
			acquired_upgrade_id,
			previous_rank,
			build.count_for(acquired_upgrade_id) if build != null else previous_rank
		)
		current_health = mini(current_health + recovered, maximum_health)
	var aegis_rank := build.item_level_for(&"fusivel_aegis") if build != null else 0
	if aegis_rank > _aegis_rank_applied:
		_aegis_blocks_remaining = mini(_aegis_blocks_remaining + aegis_rank - _aegis_rank_applied, aegis_rank)
	elif aegis_rank < _aegis_rank_applied:
		_aegis_blocks_remaining = 0
	_aegis_rank_applied = aegis_rank
	health_changed.emit(current_health, maximum_health)

func heal(amount: int) -> int:
	if amount <= 0 or is_dead:
		return 0
	var previous_health := current_health
	current_health = mini(current_health + amount, maximum_health)
	if current_health != previous_health:
		health_changed.emit(current_health, maximum_health)
	return current_health - previous_health

func restore_health_for_room_transition(restored_current: int, restored_maximum: int) -> bool:
	if is_dead:
		return false
	maximum_health = clampi(restored_maximum, 1, 100)
	current_health = clampi(restored_current, 1, maximum_health)
	_invulnerability_remaining = 0.0
	_aegis_blocks_remaining = _aegis_rank_applied
	health_changed.emit(current_health, maximum_health)
	return true

func take_damage(amount: int, _source: Node = null) -> bool:
	if amount <= 0 or is_dead or is_invulnerable:
		return false
	if _aegis_blocks_remaining > 0:
		_aegis_blocks_remaining -= 1
		_invulnerability_remaining = maxf(invulnerability_duration, 0.0)
		return false
	current_health = maxi(current_health - amount, 0)
	_invulnerability_remaining = maxf(invulnerability_duration, 0.0)
	health_changed.emit(current_health, maximum_health)
	damage_accepted.emit(amount, current_health, maximum_health)
	if is_dead:
		GameAudio.play_ui(&"player_defeat")
		died.emit()
	else:
		var player_body := get_parent() as Node2D
		if player_body != null:
			GameAudio.play_world(&"player_hurt", player_body.global_position, 1200.0, 0.0, player_body)
	return true

func _process(delta: float) -> void:
	_invulnerability_remaining = maxf(_invulnerability_remaining - delta, 0.0)
