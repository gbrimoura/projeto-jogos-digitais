extends StaticBody2D

const MAX_HEALTH: int = 5
const RESET_DELAY: float = 0.65

@onready var _body_sprite: AnimatedSprite2D = $BodySprite
@onready var _health_fill: Polygon2D = $HealthFill
@onready var _health_frame: Polygon2D = $HealthFrame
@onready var _name_label: Control = $NameLabel

var health: int = MAX_HEALTH
var _lethal_animation_pending: bool = false

func _ready() -> void:
	add_to_group("damageable")
	add_to_group("practice_target")
	collision_layer = 8
	collision_mask = 0
	health = MAX_HEALTH
	_body_sprite.animation_finished.connect(_on_body_animation_finished)
	_update_health_bar()

func take_damage(amount: int, _source: Node = null) -> bool:
	if amount <= 0 or health <= 0:
		return false
	health = maxi(health - amount, 0)
	_update_health_bar()
	if health > 0:
		_play_body_animation(&"hit")
	if health == 0:
		_lethal_animation_pending = true
		set_deferred("collision_layer", 0)
		_health_fill.hide()
		_health_frame.hide()
		_name_label.hide()
		_play_body_animation(&"break")
		get_tree().create_timer(RESET_DELAY).timeout.connect(_reset_target)
	return true

func _play_body_animation(animation_name: StringName) -> void:
	_body_sprite.stop()
	_body_sprite.play(animation_name)

func _on_body_animation_finished() -> void:
	if _lethal_animation_pending and _body_sprite.animation == &"break":
		_body_sprite.hide()
	elif not _lethal_animation_pending and _body_sprite.animation == &"hit":
		_body_sprite.play(&"idle")

func _update_health_bar() -> void:
	_health_fill.scale.x = float(health) / float(MAX_HEALTH)

func _reset_target() -> void:
	if not is_inside_tree():
		return
	_lethal_animation_pending = false
	health = MAX_HEALTH
	set_deferred("collision_layer", 8)
	_body_sprite.show()
	_body_sprite.play(&"idle")
	_health_fill.show()
	_health_frame.show()
	_name_label.show()
	_update_health_bar()
