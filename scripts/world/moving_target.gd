extends AnimatableBody2D

signal objective_hit(target: Node)

const TARGET_RADIUS: float = 14.0

@export var track_center_x: float = 300.0
@export_range(0.0, 120.0, 1.0) var track_half_width: float = 40.0
@export_range(1.0, 180.0, 1.0) var movement_speed: float = 36.0
@export var starts_moving_right: bool = true
@export var target_label: String = "ALVO"

var _resolved: bool = false
var _track_direction: float = 1.0
var _target_sprite: AnimatedSprite2D
var _target_outline: Line2D
var _name_label: Control

func _ready() -> void:
	add_to_group(&"room_objective_target")
	_track_direction = 1.0 if starts_moving_right else -1.0
	_target_sprite = get_node_or_null("TargetSprite") as AnimatedSprite2D
	_target_outline = get_node_or_null("TargetOutline") as Line2D
	_name_label = get_node_or_null("NameLabel") as Control
	if _name_label != null:
		_name_label.call("set_pixel_text", target_label)
	if _target_sprite != null and not _target_sprite.animation_finished.is_connected(_on_target_animation_finished):
		_target_sprite.animation_finished.connect(_on_target_animation_finished)

func _physics_process(delta: float) -> void:
	if _resolved:
		return
	position.x += _track_direction * movement_speed * delta
	var left_edge := track_center_x - track_half_width
	var right_edge := track_center_x + track_half_width
	if position.x >= right_edge:
		position.x = right_edge
		_track_direction = -1.0
	elif position.x <= left_edge:
		position.x = left_edge
		_track_direction = 1.0

func take_damage(_amount: int, _source: Node = null) -> bool:
	return false

func take_direct_projectile_impact(
	amount: int, source: Node, _incoming_direction: Vector2, _surface_normal: Vector2
) -> bool:
	if _resolved or amount <= 0:
		return false
	var ball := source as RicochetBall
	if ball == null or not ball.is_primary_projectile():
		return false
	_resolved = true
	set_physics_process(false)
	if _target_outline != null:
		_target_outline.hide()
	if _name_label != null:
		_name_label.call("set_pixel_text", "ACERTO")
	if _target_sprite != null:
		_target_sprite.process_mode = Node.PROCESS_MODE_ALWAYS
		_target_sprite.stop()
		_target_sprite.play(&"hit")
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision != null:
		collision.set_deferred("disabled", true)
	objective_hit.emit(self)
	return true

func _on_target_animation_finished() -> void:
	if _resolved and _target_sprite != null and _target_sprite.animation == &"hit":
		_target_sprite.process_mode = Node.PROCESS_MODE_INHERIT
		_target_sprite.play(&"resolved")

func configure_track(
	center_x: float, center_y: float, half_width: float, speed: float,
	moving_right: bool, label: String
) -> bool:
	if is_inside_tree() or half_width < 0.0 or speed <= 0.0:
		return false
	track_center_x = center_x
	track_half_width = half_width
	movement_speed = speed
	starts_moving_right = moving_right
	target_label = label
	position = Vector2(center_x, center_y)
	_track_direction = 1.0 if moving_right else -1.0
	if _name_label != null:
		_name_label.call("set_pixel_text", target_label)
	return true
