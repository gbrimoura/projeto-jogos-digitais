class_name CombatRoom
extends Node

## Controlador mínimo de encontro. O grupo e os labels são configuráveis para
## que a sala possa ser reutilizada com outros inimigos e HUDs.

signal room_cleared
signal enemy_defeated(enemy: Node2D)

enum ClearMode { COMBAT, TARGETS }

const TARGET_TIME_LIMIT_SECONDS: float = 20.0
const TARGET_TIME_BONUS_SCRAP: int = 4
const TARGET_RESULT_REVEAL_SECONDS: float = 0.9
const HudBitmapTextScript = preload("res://scripts/ui/hud/bitmap_text.gd")

@export var enemy_group: StringName = &"combat_enemy"
@export var counter_label_path: NodePath = NodePath("")
@export var status_label_path: NodePath = NodePath("")
@export var health_label_path: NodePath = NodePath("")
@export var player_path: NodePath = NodePath("../Player")
@export var clear_mode: ClearMode = ClearMode.COMBAT
@export var elite_room: bool = false

var _counter_label: Label
var _status_label: Label
var _health_label: Label
var _player: Player
var _remaining_enemies: Dictionary = {}
var _remaining_targets: Dictionary = {}
var _required_targets: int = 0
var _pending_elite_effects: int = 0
var _room_was_cleared: bool = false
var _player_was_defeated: bool = false
var _target_timer_label: Control
var _elite_banner_label: Control
var _target_timer_started: bool = false
var _target_timer_expired: bool = false
var _target_bonus_awarded: bool = false
var _target_bonus_missed: bool = false
var _target_result_decided: bool = false
var _target_time_remaining: float = TARGET_TIME_LIMIT_SECONDS
var _target_timer: Timer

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
		_create_target_timer_label()
		_create_target_timer()
	else:
		_register_enemies()
	if elite_room:
		_show_elite_entry_banner()
	_update_hud()
	if clear_mode == ClearMode.COMBAT and _remaining_enemies.is_empty():
		_clear_room()
	elif clear_mode == ClearMode.TARGETS and _required_targets == 0:
		push_warning("CombatRoom: objetivo de alvos sem alvos registrados; progressão permanece bloqueada.")

func _process(_delta: float) -> void:
	if clear_mode != ClearMode.TARGETS or _room_was_cleared or _player_was_defeated:
		return
	_update_target_timer_label()

func _physics_process(_delta: float) -> void:
	if clear_mode != ClearMode.TARGETS or _room_was_cleared or _player_was_defeated \
		or _target_result_decided or _remaining_targets.is_empty():
		return
	if not _target_timer_started:
		if _target_timer_can_start():
			_start_target_timer()
	_refresh_target_timer_state()

func _target_timer_can_start() -> bool:
	if _player == null or not is_instance_valid(_player) or _player.is_dead \
		or not _player.is_physics_processing():
		return false
	var room_root := get_parent()
	if room_root != null and room_root.has_method("is_gameplay_action_blocked") \
		and bool(room_root.call("is_gameplay_action_blocked", &"launch_ball")):
		return false
	return true

func _start_target_timer() -> void:
	if _target_timer_started:
		return
	_target_timer_started = true
	_target_time_remaining = TARGET_TIME_LIMIT_SECONDS
	if is_instance_valid(_target_timer):
		_target_timer.start(TARGET_TIME_LIMIT_SECONDS)

func _refresh_target_timer_state() -> void:
	if not _target_timer_started or _target_timer_expired or _target_result_decided:
		return
	_target_time_remaining = maxf(_target_timer.time_left, 0.0) if is_instance_valid(_target_timer) else 0.0
	if _target_time_remaining <= 0.0:
		_on_target_timer_timeout()
	_update_target_timer_label()

func _create_target_timer() -> void:
	_target_timer = Timer.new()
	_target_timer.name = "TargetTimeAttackTimer"
	_target_timer.one_shot = true
	_target_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	_target_timer.timeout.connect(_on_target_timer_timeout)
	add_child(_target_timer)

func _on_target_timer_timeout() -> void:
	if _target_result_decided or _target_timer_expired:
		return
	_target_timer_expired = true
	_target_time_remaining = 0.0
	if _has_run_controller():
		_target_bonus_missed = true
		_update_hud()
	_update_target_timer_label()

func _has_run_controller() -> bool:
	var controller := get_tree().get_first_node_in_group(&"run_controller")
	return controller != null and controller.has_method("register_temporary_scrap")

func _create_target_timer_label() -> void:
	var hud := get_node_or_null("HUD") as CanvasLayer
	if hud == null:
		return
	_target_timer_label = Control.new()
	_target_timer_label.set_script(HudBitmapTextScript)
	_target_timer_label.name = "TargetTimeAttackLabel"
	_target_timer_label.anchor_left = 0.5
	_target_timer_label.anchor_right = 0.5
	_target_timer_label.offset_left = -96.0
	_target_timer_label.offset_right = 96.0
	_target_timer_label.offset_top = 8.0
	_target_timer_label.offset_bottom = 20.0
	_target_timer_label.pivot_offset = Vector2(96.0, 6.0)
	_target_timer_label.scale = Vector2(2.0, 2.0)
	_target_timer_label.set("center_text", true)
	_target_timer_label.set("max_lines", 1)
	_target_timer_label.set("font_color", Color("#e8d8b5"))
	_target_timer_label.set("text", "TEMPO 20.0s - EXTRA 4")
	hud.add_child(_target_timer_label)
	_update_target_timer_label()

func _update_target_timer_label() -> void:
	if _target_timer_label == null:
		return
	if _target_bonus_awarded:
		_target_timer_label.set("text", "BONUS +%d SUCATA" % TARGET_TIME_BONUS_SCRAP)
		_target_timer_label.set("font_color", Color("#52bac7"))
	elif _target_bonus_missed:
		_target_timer_label.set("text", "EXTRA PERDIDO")
		_target_timer_label.set("font_color", Color("#e86b69"))
	elif _room_was_cleared:
		_target_timer_label.set("text", "ALVOS CONCLUÍDOS")
		_target_timer_label.set("font_color", Color("#52bac7"))
	else:
		var displayed_time := _target_time_remaining if _target_timer_started else TARGET_TIME_LIMIT_SECONDS
		_target_timer_label.set(
			"text", "TEMPO %.1fs - EXTRA %d" % [displayed_time, TARGET_TIME_BONUS_SCRAP]
		)

func _show_elite_entry_banner() -> void:
	if clear_mode == ClearMode.TARGETS:
		return
	var hud := get_node_or_null("HUD") as CanvasLayer
	if hud == null:
		return
	_elite_banner_label = Control.new()
	_elite_banner_label.set_script(HudBitmapTextScript)
	_elite_banner_label.name = "EliteEntryBanner"
	_elite_banner_label.anchor_left = 0.5
	_elite_banner_label.anchor_right = 0.5
	_elite_banner_label.anchor_top = 0.5
	_elite_banner_label.anchor_bottom = 0.5
	_elite_banner_label.offset_left = -96.0
	_elite_banner_label.offset_right = 96.0
	_elite_banner_label.offset_top = -70.0
	_elite_banner_label.offset_bottom = -58.0
	_elite_banner_label.pivot_offset = Vector2(96.0, 6.0)
	_elite_banner_label.scale = Vector2(2.0, 2.0)
	_elite_banner_label.set("center_text", true)
	_elite_banner_label.set("max_lines", 1)
	_elite_banner_label.set("font_color", Color("#d2a75c"))
	_elite_banner_label.set("text", "ELITE")
	_elite_banner_label.modulate.a = 0.0
	hud.add_child(_elite_banner_label)
	var tween := create_tween()
	tween.tween_property(_elite_banner_label, "modulate:a", 1.0, 0.15)
	tween.tween_interval(1.45)
	tween.tween_property(_elite_banner_label, "modulate:a", 0.0, 0.4)
	tween.tween_callback(_elite_banner_label.queue_free)

func is_target_objective() -> bool:
	return clear_mode == ClearMode.TARGETS

func get_objective_status_text() -> String:
	if clear_mode != ClearMode.TARGETS:
		return ""
	var completed := _required_targets - _remaining_targets.size()
	if _target_bonus_awarded:
		return "ALVO %d/%d — EXTRA %d" % [completed, _required_targets, TARGET_TIME_BONUS_SCRAP]
	if _target_bonus_missed:
		return "ALVO %d/%d — EXTRA PERDIDO" % [completed, _required_targets]
	if _room_was_cleared:
		return "ALVO %d/%d CONCLUÍDO" % [completed, _required_targets]
	if _player_was_defeated:
		return "ALVO %d/%d" % [completed, _required_targets]
	var shown_time := _target_time_remaining if _target_timer_started else TARGET_TIME_LIMIT_SECONDS
	return "ALVO %d/%d — TEMPO %.1fs" % [completed, _required_targets, shown_time]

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
	if _required_targets > 0 and _remaining_targets.is_empty():
		if not _target_timer_started and _target_timer_can_start():
			_start_target_timer()
		_refresh_target_timer_state()
		_target_result_decided = true
		if is_instance_valid(_target_timer):
			_target_timer.stop()
		var controller := get_tree().get_first_node_in_group(&"run_controller")
		if controller != null and controller.has_method("register_temporary_scrap"):
			if _target_timer_started and not _target_timer_expired and _target_time_remaining > 0.0:
				_target_bonus_awarded = bool(controller.call(
					"register_temporary_scrap", TARGET_TIME_BONUS_SCRAP, false
				))
			if not _target_bonus_awarded:
				_target_bonus_missed = true
	_update_hud()
	_update_target_timer_label()
	if _required_targets > 0 and _remaining_targets.is_empty():
		await get_tree().create_timer(TARGET_RESULT_REVEAL_SECONDS, false).timeout
		if not is_inside_tree() or _room_was_cleared or _player_was_defeated:
			return
		var room_root := get_parent()
		if room_root == null or not room_root.is_inside_tree() \
			or room_root.is_queued_for_deletion():
			return
		var controller := get_tree().get_first_node_in_group(&"run_controller")
		if controller != null and controller.has_method("is_active_room_instance") \
			and not bool(controller.call("is_active_room_instance", room_root)):
			return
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
	if _remaining_enemies.is_empty() and _pending_elite_effects <= 0:
		_clear_room()
	return true

func register_pending_elite_effect() -> bool:
	if clear_mode != ClearMode.COMBAT or _room_was_cleared or _player_was_defeated:
		return false
	_pending_elite_effects += 1
	return true

func is_last_enemy_defeat_pending_clear() -> bool:
	return clear_mode == ClearMode.COMBAT and not _room_was_cleared \
		and not _player_was_defeated and _remaining_enemies.is_empty()

func complete_pending_elite_effect() -> void:
	if _pending_elite_effects <= 0:
		return
	_pending_elite_effects -= 1
	if _pending_elite_effects == 0 and clear_mode == ClearMode.COMBAT \
		and _remaining_enemies.is_empty() and not _player_was_defeated:
		_clear_room()

func cancel_pending_elite_effect() -> void:
	if _pending_elite_effects <= 0:
		return
	_pending_elite_effects -= 1

func _on_enemy_defeated(enemy: Node) -> void:
	if clear_mode != ClearMode.COMBAT or _player_was_defeated or _room_was_cleared or not _remaining_enemies.has(enemy):
		return

	_remaining_enemies.erase(enemy)
	enemy_defeated.emit(enemy as Node2D)
	_update_hud()
	if _remaining_enemies.is_empty() and _pending_elite_effects <= 0:
		_clear_room()

func _clear_room() -> void:
	if _player_was_defeated or _room_was_cleared \
		or (clear_mode == ClearMode.COMBAT and _pending_elite_effects > 0 and _remaining_enemies.is_empty()):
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
			elif _target_bonus_awarded:
				_status_label.text = "ALVOS CONCLUÍDOS — +%d SUCATA" % TARGET_TIME_BONUS_SCRAP
			elif _room_was_cleared:
				_status_label.text = "ALVOS CONCLUÍDOS" if not _target_bonus_missed else "ALVOS CONCLUÍDOS — BÔNUS PERDIDO"
			elif _target_bonus_missed:
				_status_label.text = "BÔNUS PERDIDO — ACERTE OS ALVOS"
			else:
				_status_label.text = "ALVOS MÓVEIS — BOLA LANÇADA CONTA"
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
