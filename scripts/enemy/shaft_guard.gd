extends RivetWorker

const CombatFeedbackScript = preload("res://scripts/feedback/combat_feedback.gd")

@export var shield_active_during_windup_only: bool = false

var _shield_plate: AnimatedSprite2D
var _pixel_name_label: Control
var _legacy_name_label: Label
var _shield_feedback_remaining: float = 0.0
var _variant_base_captured: bool = false
var _variant_base_rivet_speed: float
var _variant_base_minimum_shot_interval: float
var _variant_base_windup_duration: float

func configure_variant(variant: StringName) -> bool:
	if is_inside_tree() or _level_base_captured \
		or (variant != &"shaft_guard" and variant != &"shaft_guard_windup"):
		return false
	if not _variant_base_captured:
		_variant_base_rivet_speed = rivet_speed
		_variant_base_minimum_shot_interval = minimum_shot_interval
		_variant_base_windup_duration = windup_duration
		_variant_base_captured = true
	else:
		rivet_speed = _variant_base_rivet_speed
		minimum_shot_interval = _variant_base_minimum_shot_interval
		windup_duration = _variant_base_windup_duration
	var charges := variant == &"shaft_guard_windup"
	max_health = maxi(max_health, 5)
	shield_active_during_windup_only = charges
	display_name = "Guarda de Carga" if charges else "Guarda de Eixo"
	if charges:
		windup_duration = maxf(windup_duration, 0.82)
		rivet_speed = maxf(rivet_speed, 520.0)
		minimum_shot_interval = minf(minimum_shot_interval, 2.35)
	else:
		rivet_speed = maxf(rivet_speed, 440.0)
		minimum_shot_interval = minf(minimum_shot_interval, 2.45)
	return true

func _ready() -> void:
	super._ready()
	_shield_plate = get_node_or_null("ShieldPlate") as AnimatedSprite2D
	_legacy_name_label = get_node_or_null("NameLabel") as Label
	_pixel_name_label = get_node_or_null("NameLabel/PixelText") as Control
	if _pixel_name_label != null:
		_pixel_name_label.call("set_pixel_text", display_name)
		var bitmap_ready := _pixel_name_label.has_method("is_bitmap_ready") \
			and bool(_pixel_name_label.call("is_bitmap_ready"))
		if bitmap_ready:
			if _legacy_name_label != null:
				_legacy_name_label.self_modulate = Color(1.0, 1.0, 1.0, 0.0)
		else:
			_pixel_name_label.hide()
	_update_shield_visual()

func _process(delta: float) -> void:
	super._process(delta)
	_shield_feedback_remaining = maxf(_shield_feedback_remaining - delta, 0.0)
	_update_shield_visual()

func take_direct_projectile_impact(
	amount: int, source: Node, incoming_direction: Vector2, surface_normal: Vector2
) -> bool:
	if _shield_is_active() and _is_hit_from_shield_front(source, incoming_direction, surface_normal):
		_shield_feedback_remaining = 0.18
		_update_shield_visual()
		var scene_tree := get_tree()
		if scene_tree != null:
			var source_node := source as Node2D
			var impact_position := source_node.global_position if source_node != null else global_position
			CombatFeedbackScript.play_sfx(
				scene_tree.current_scene, impact_position,
				CombatFeedbackScript.SoundKind.SHIELD_BLOCK, self
			)
		return false
	return super.take_damage(amount, source)

func _shield_is_active() -> bool:
	if _defeated_emitted or health <= 0:
		return false
	if shield_active_during_windup_only:
		return _state == AttackState.WINDUP
	return _state != AttackState.RECOVERY

func _is_hit_from_shield_front(
	source: Node, incoming_direction: Vector2, surface_normal: Vector2
) -> bool:
	if not source is RicochetBall or incoming_direction.is_zero_approx() or surface_normal.is_zero_approx():
		return false
	var facing := _get_shield_facing()
	var incoming := incoming_direction.normalized()
	var normal := surface_normal.normalized()
	var front_face_alignment := normal.x * float(facing)
	return incoming.x * float(facing) < -0.35 and absf(incoming.x) > 0.35 \
		and front_face_alignment >= 0.7 and absf(normal.x) >= absf(normal.y)

func _get_shield_facing() -> int:
	if _state == AttackState.WINDUP:
		return _facing_direction
	if is_instance_valid(_player) and _player.get_parent() == get_parent():
		return _get_facing_for_target(_player.global_position)
	return _facing_direction

func _update_shield_visual() -> void:
	if not is_instance_valid(_shield_plate):
		return
	var active := _shield_is_active()
	var facing := _get_shield_facing()
	_shield_plate.position = Vector2(float(facing) * 22.0, -30.0)
	_shield_plate.flip_h = facing < 0
	_shield_plate.visible = active
	_shield_plate.modulate = Color.WHITE
	var desired_animation: StringName = &"normal"
	if _shield_feedback_remaining > 0.0:
		desired_animation = &"block"
	elif shield_active_during_windup_only and _state == AttackState.WINDUP:
		desired_animation = &"charge"
	if _shield_plate.animation != desired_animation or not _shield_plate.is_playing():
		_shield_plate.play(desired_animation)
