extends RefCounted

const ARMORED: StringName = &"armored"
const ACCELERATED: StringName = &"accelerated"
const EXPLOSIVE: StringName = &"explosive"
const ROBUST: StringName = &"robust"
const SPEED_MULTIPLIER: float = 1.3
const ROBUST_HEALTH_MULTIPLIER: float = 1.5
const ELITE_SCRAP_AMOUNT: int = 2
const EXPLOSIVE_RADIUS: float = 88.0
const EXPLOSIVE_WARNING_SECONDS: float = 0.5
const EXPLOSIVE_DAMAGE: int = 1
const EliteModifierMarkScript = preload("res://scripts/enemy/elite_modifier_mark.gd")
const EliteExplosionScript = preload("res://scripts/enemy/elite_explosion.gd")
const CombatFeedbackScript = preload("res://scripts/feedback/combat_feedback.gd")


static func apply_to_enemy(enemy: Node, modifier: StringName) -> bool:
	if not is_instance_valid(enemy) or enemy.has_meta(&"elite_modifier"):
		return false
	if not [ARMORED, ACCELERATED, EXPLOSIVE, ROBUST].has(modifier):
		return false

	enemy.set_meta(&"elite_modifier", modifier)
	enemy.set_meta(&"elite_armor_charged", modifier == ARMORED)
	if modifier == ROBUST and _has_property(enemy, &"max_health"):
		var current_maximum := maxi(int(enemy.get("max_health")), 1)
		var robust_maximum := ceili(float(current_maximum) * ROBUST_HEALTH_MULTIPLIER)
		enemy.set("max_health", robust_maximum)
		if _has_property(enemy, &"health"):
			enemy.set("health", robust_maximum)
			if enemy.is_inside_tree() and enemy.has_method("_update_visuals"):
				enemy.call("_update_visuals")
	elif modifier == ACCELERATED:
		var has_custom_speed := enemy.has_method("set_elite_speed_multiplier")
		if has_custom_speed:
			enemy.call("set_elite_speed_multiplier", SPEED_MULTIPLIER)
		else:
			if _has_property(enemy, &"move_speed"):
				enemy.set("move_speed", float(enemy.get("move_speed")) * SPEED_MULTIPLIER)
			if _has_property(enemy, &"patrol_speed"):
				enemy.set("patrol_speed", float(enemy.get("patrol_speed")) * SPEED_MULTIPLIER)
			if _has_property(enemy, &"minimum_shot_interval"):
				enemy.set("minimum_shot_interval", maxf(float(enemy.get("minimum_shot_interval")) / SPEED_MULTIPLIER, 0.2))
			if _has_property(enemy, &"recovery_duration"):
				enemy.set("recovery_duration", maxf(float(enemy.get("recovery_duration")) / SPEED_MULTIPLIER, 0.25))

	var mark := Node2D.new()
	mark.name = "EliteModifierMark"
	mark.set_script(EliteModifierMarkScript)
	mark.call("configure", modifier)
	mark.position = Vector2(0.0, -_enemy_top_extent(enemy) - 14.0)
	mark.z_index = 5
	enemy.add_child(mark)
	return true


static func absorb_first_hit(enemy: Node) -> bool:
	if not is_instance_valid(enemy) or enemy.get_meta(&"elite_modifier", &"") != ARMORED \
		or not bool(enemy.get_meta(&"elite_armor_charged", false)):
		return false
	enemy.set_meta(&"elite_armor_charged", false)
	var mark := enemy.get_node_or_null("EliteModifierMark")
	if mark != null and mark.has_method("set_armor_charged"):
		mark.call("set_armor_charged", false)
	var tree := enemy.get_tree()
	var scene_root := tree.current_scene if tree != null else null
	if scene_root != null:
		CombatFeedbackScript.play_sfx(
			scene_root,
			enemy.global_position,
			CombatFeedbackScript.SoundKind.SHIELD_BLOCK,
			enemy
		)
	return true


static func is_elite(enemy: Node) -> bool:
	return is_instance_valid(enemy) and enemy.has_meta(&"elite_modifier")


static func modifier_for(enemy: Node) -> StringName:
	if not is_elite(enemy):
		return &""
	return StringName(enemy.get_meta(&"elite_modifier", &""))


static func trigger_on_defeated(enemy: Node) -> void:
	if not is_instance_valid(enemy) or modifier_for(enemy) != EXPLOSIVE:
		return
	var room := enemy.get_parent()
	if room == null or not room.is_inside_tree():
		return
	var encounter := room.get_node_or_null("CombatRoom")
	if encounter == null or not encounter.has_method("register_pending_elite_effect") \
		or not bool(encounter.call("register_pending_elite_effect")):
		return
	var explosion := Node2D.new()
	explosion.name = "EliteDeathExplosion"
	explosion.set_script(EliteExplosionScript)
	explosion.call(
		"configure", EXPLOSIVE_RADIUS, EXPLOSIVE_WARNING_SECONDS, EXPLOSIVE_DAMAGE, encounter
	)
	room.add_child(explosion)
	explosion.global_position = enemy.global_position


static func _enemy_top_extent(enemy: Node) -> float:
	var collision := enemy.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision != null:
		var shape := collision.shape
		if shape is RectangleShape2D:
			return maxf(float(shape.size.y) * 0.5 - collision.position.y, 12.0)
		if shape is CapsuleShape2D:
			return maxf(float(shape.height) * 0.5 - collision.position.y, 12.0)
	return 48.0


static func _has_property(object: Object, property_name: StringName) -> bool:
	for property_variant: Variant in object.get_property_list():
		if typeof(property_variant) == TYPE_DICTIONARY \
			and StringName((property_variant as Dictionary).get("name", "")) == property_name:
			return true
	return false
