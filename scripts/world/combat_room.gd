class_name CombatRoom
extends Node

## Controlador mínimo de encontro. O grupo e os labels são configuráveis para
## que a sala possa ser reutilizada com outros inimigos e HUDs.

signal room_cleared
signal enemy_defeated(enemy: Node2D)

enum ClearMode { COMBAT, TARGETS }

@export var enemy_group: StringName = &"combat_enemy"
@export var counter_label_path: NodePath = NodePath("")
@export var status_label_path: NodePath = NodePath("")
@export var health_label_path: NodePath = NodePath("")
@export var player_path: NodePath = NodePath("../Player")
@export var clear_mode: ClearMode = ClearMode.COMBAT

var _counter_label: Label
var _status_label: Label
var _health_label: Label
var _player: Player
var _remaining_enemies: Dictionary = {}
var _remaining_targets: Dictionary = {}
var _required_targets: int = 0
var _room_was_cleared: bool = false
var _player_was_defeated: bool = false

var room_is_cleared: bool:
	get:
		return _room_was_cleared

func _unhandled_input(event: InputEvent) -> void:
	if not _player_was_defeated or not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if key_event.pressed and not key_event.echo and key_event.keycode == KEY_R:
		get_tree().reload_current_scene()

func _ready() -> void:
	add_to_group("combat_room")
	_counter_label = get_node_or_null(counter_label_path) as Label
	_status_label = get_node_or_null(status_label_path) as Label
	_health_label = get_node_or_null(health_label_path) as Label
	_player = get_node_or_null(player_path) as Player
	if _player != null:
		_player.health_changed.connect(_on_player_health_changed)
		_player.died.connect(_on_player_died)
		_on_player_health_changed(_player.current_health, _player.maximum_health)
	if clear_mode == ClearMode.TARGETS:
		_register_targets()
	else:
		_register_enemies()
	_update_hud()
	if clear_mode == ClearMode.COMBAT and _remaining_enemies.is_empty():
		_clear_room()
	elif clear_mode == ClearMode.TARGETS and _required_targets == 0:
		push_warning("CombatRoom: objetivo de alvos sem alvos registrados; progressão permanece bloqueada.")

func is_target_objective() -> bool:
	return clear_mode == ClearMode.TARGETS

func get_objective_status_text() -> String:
	if clear_mode != ClearMode.TARGETS:
		return ""
	var completed := _required_targets - _remaining_targets.size()
	if _room_was_cleared:
		return "ALVOS %d/%d CONCLUÍDOS" % [completed, _required_targets]
	if _player_was_defeated:
		return "ALVOS %d/%d" % [completed, _required_targets]
	return "ALVOS %d/%d. ACERTE COM A BOLA" % [completed, _required_targets]

func _register_targets() -> void:
	var room := get_parent()
	if room == null:
		return
	for target in get_tree().get_nodes_in_group(&"room_objective_target"):
		if not is_instance_valid(target) or not room.is_ancestor_of(target):
			continue
		if not target.has_signal("objective_hit"):
			push_warning("CombatRoom: ignorando alvo sem o sinal 'objective_hit'.")
			continue
		_remaining_targets[target] = true
		if not target.is_connected("objective_hit", _on_target_hit):
			target.connect("objective_hit", _on_target_hit, CONNECT_ONE_SHOT)
	_required_targets = _remaining_targets.size()

func _on_target_hit(target: Node) -> void:
	if clear_mode != ClearMode.TARGETS or _player_was_defeated or _room_was_cleared \
		or not _remaining_targets.has(target):
		return
	_remaining_targets.erase(target)
	_update_hud()
	if _required_targets > 0 and _remaining_targets.is_empty():
		_clear_room()

func _register_enemies() -> void:
	var room := get_parent()
	if room == null:
		return
	for enemy in get_tree().get_nodes_in_group(enemy_group):
		if not is_instance_valid(enemy) or not room.is_ancestor_of(enemy):
			continue
		if not enemy.has_signal("defeated"):
			push_warning(
				"CombatRoom: ignorando %s no grupo '%s'; o nó não possui o sinal 'defeated'."
				% [enemy.get_path(), enemy_group]
			)
			continue

		register_enemy(enemy)

## Register a scripted reinforcement while the room is active.
func register_enemy(enemy: Node) -> bool:
	if clear_mode != ClearMode.COMBAT or _room_was_cleared or _player_was_defeated or not is_instance_valid(enemy):
		return false
	var room := get_parent()
	if room == null or not room.is_ancestor_of(enemy) or not enemy.is_in_group(enemy_group):
		return false
	if _remaining_enemies.has(enemy) or not enemy.has_signal("defeated"):
		return false
	_remaining_enemies[enemy] = true
	enemy.connect("defeated", _on_enemy_defeated.bind(enemy), CONNECT_ONE_SHOT)
	_update_hud()
	return true

## Remove a boss-owned reinforcement before the boss signals its defeat.
func unregister_enemy(enemy: Node) -> bool:
	if clear_mode != ClearMode.COMBAT or not _remaining_enemies.has(enemy):
		return false
	_remaining_enemies.erase(enemy)
	var callback := _on_enemy_defeated.bind(enemy)
	if is_instance_valid(enemy) and enemy.is_connected("defeated", callback):
		enemy.disconnect("defeated", callback)
	_update_hud()
	if _remaining_enemies.is_empty():
		_clear_room()
	return true

func _on_enemy_defeated(enemy: Node) -> void:
	if clear_mode != ClearMode.COMBAT or _player_was_defeated or _room_was_cleared or not _remaining_enemies.has(enemy):
		return

	_remaining_enemies.erase(enemy)
	enemy_defeated.emit(enemy as Node2D)
	_update_hud()
	if _remaining_enemies.is_empty():
		_clear_room()

func _clear_room() -> void:
	if _player_was_defeated or _room_was_cleared:
		return

	_room_was_cleared = true
	_request_hostile_projectile_stops()
	GameAudio.play_ui(&"room_clear")
	room_cleared.emit()

func _on_player_health_changed(current: int, maximum: int) -> void:
	if _health_label != null:
		_health_label.text = "VIDA: %d / %d" % [current, maximum]

func _on_player_died() -> void:
	if _player_was_defeated:
		return
	_player_was_defeated = true
	_request_hostile_projectile_stops()

## Callback-safe request only; projectiles are removed by Main after the flush.
func _request_hostile_projectile_stops() -> void:
	for projectile in get_tree().get_nodes_in_group("hostile_projectile"):
		if is_instance_valid(projectile) and projectile.has_method("request_stop_sweep"):
			projectile.call("request_stop_sweep")

## Post-flush cleanup. This includes parried rivets, which remain in the group.
func cleanup_hostile_projectiles_after_flush() -> void:
	for projectile in get_tree().get_nodes_in_group("hostile_projectile"):
		if is_instance_valid(projectile) and projectile.has_method("cancel"):
			projectile.call("cancel")

func refresh_status_after_physics() -> void:
	_update_hud()

func _update_hud() -> void:
	if clear_mode == ClearMode.TARGETS:
		var completed := _required_targets - _remaining_targets.size()
		if _counter_label != null:
			_counter_label.text = "ALVOS %d/%d" % [completed, _required_targets]
		if _status_label != null:
			if _player_was_defeated:
				_status_label.text = "DERROTA — PRESSIONE R PARA REINICIAR"
			elif _room_was_cleared:
				_status_label.text = "ALVOS CONCLUÍDOS"
			else:
				_status_label.text = "ALVO MÓVEL — SÓ A BOLA LANÇADA CONTA"
		return
	var remaining := _remaining_enemies.size()
	if _counter_label != null:
		_counter_label.text = "INIMIGOS RESTANTES: %d" % remaining
	if _status_label == null:
		return
	if _player_was_defeated:
		_status_label.text = "DERROTA — PRESSIONE R PARA REINICIAR"
	elif _room_was_cleared:
		_status_label.text = "ÁREA LIMPA — SALA CONCLUÍDA"
	else:
		_status_label.text = "ENCONTRO ATIVO"
