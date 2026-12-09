extends Node2D

var _radius: float = 1.0
var _warning_seconds: float = 0.0
var _damage: int = 1
var _elapsed: float = 0.0
var _detonated: bool = false
var _encounter: Node
var _effect_finished: bool = false


func configure(radius: float, warning_seconds: float, damage: int, encounter: Node) -> void:
	_radius = maxf(radius, 1.0)
	_warning_seconds = maxf(warning_seconds, 0.0)
	_damage = maxi(damage, 1)
	_encounter = encounter


func _ready() -> void:
	z_index = 4
	queue_redraw()


func _exit_tree() -> void:
	if _effect_finished:
		return
	var room_root := _encounter.get_parent() if is_instance_valid(_encounter) else null
	var discarding_room := room_root == null or not room_root.is_inside_tree() \
		or room_root.is_queued_for_deletion()
	_finish_effect(not discarding_room)


func _process(delta: float) -> void:
	_elapsed += delta
	if not _detonated and _elapsed >= _warning_seconds:
		_detonate()
	if _elapsed >= _warning_seconds + 0.18:
		_finish_effect()
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	if not _detonated:
		var pulse: float = (sin(_elapsed * 18.0) + 1.0) * 0.5
		draw_circle(Vector2.ZERO, _radius, Color(0.91, 0.24, 0.19, lerpf(0.08, 0.16, pulse)))
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, Color("#f07866"), 3.0, false)
		for direction: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			draw_line(direction * (_radius - 8.0), direction * (_radius + 2.0), Color("#f3e2bd"), 2.0, false)
		draw_circle(Vector2.ZERO, 5.0, Color("#f3e2bd"))
		return
	var progress := clampf((_elapsed - _warning_seconds) / 0.18, 0.0, 1.0)
	draw_arc(Vector2.ZERO, _radius * progress, 0.0, TAU, 48, Color(0.91, 0.42, 0.28, 1.0 - progress), 3.0, false)


func _detonate() -> void:
	_detonated = true
	var room := get_parent()
	if room == null or not room.is_inside_tree():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.get_parent() != room or player.is_dead:
		return
	if player.global_position.distance_to(global_position) <= _radius:
		player.take_damage(_damage, self)


func _finish_effect(allow_room_clear: bool = true) -> void:
	if _effect_finished:
		return
	_effect_finished = true
	if not is_instance_valid(_encounter):
		return
	if allow_room_clear and _encounter.has_method("complete_pending_elite_effect"):
		_encounter.call("complete_pending_elite_effect")
	elif _encounter.has_method("cancel_pending_elite_effect"):
		_encounter.call("cancel_pending_elite_effect")
