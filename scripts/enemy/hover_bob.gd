extends Node

## Oscila o sprite irmão para apresentar um ator suspenso sem mexer no corpo físico.

@export var target_path: NodePath = NodePath("../Visuals/BodySprite")
@export_range(0.0, 16.0, 0.5) var amplitude: float = 3.0
@export_range(0.1, 10.0, 0.1) var period: float = 1.4

var _target: Node2D
var _base_y: float = 0.0
var _elapsed: float = 0.0

func _ready() -> void:
	_target = get_node_or_null(target_path) as Node2D
	if _target != null:
		_base_y = _target.position.y
	# Fase inicial distinta por instância evita que vários drones oscilem em uníssono.
	_elapsed = float(get_instance_id() % 997) / 997.0 * period

func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	_elapsed = fmod(_elapsed + delta, period)
	_target.position.y = _base_y + roundf(sin(_elapsed / period * TAU) * amplitude)
