class_name CombatFeedback
extends RefCounted

enum EffectKind { PARRY, WALL_RICOCHET, ENEMY_HIT, CHARGED_HIT }
enum SoundKind { NONE, BALL_LAUNCH, WALL_RICOCHET, RACKET_PARRY, SHIELD_BLOCK, TARGET_HIT, ENEMY_HIT }

const BURST_SCENE: PackedScene = preload("res://scenes/feedback/combat_feedback_burst.tscn")
const HitScreenShake = preload("res://scripts/feedback/hit_screen_shake.gd")
const MAX_ACTIVE_BURSTS_PER_SCENE: int = 20
const REFERENCE_SHOT_SPEED: float = 760.0
const PENDING_META := &"_combat_feedback_pending_dispatches"
const WALL_SFX_DEBOUNCE_META := &"_combat_feedback_wall_sfx_time_msec"
const MAX_ACTIVE_SFX_PER_SCOPE: int = 8
const MAX_ACTIVE_WALL_SFX_PER_SCOPE: int = 2
const WALL_SFX_DEBOUNCE_MSEC: int = 50
const WALL_SFX_RESERVED_VOICES: int = 2
const SFX_MAX_DISTANCE: float = 4096.0
const SFX_ATTENUATION: float = 0.5
const SFX_PANNING_STRENGTH: float = 0.45
const BALL_LAUNCH_STREAM: AudioStream = preload("res://assets/audio/sfx/combat/ball-launch.wav")
const WALL_RICOCHET_STREAM: AudioStream = preload("res://assets/audio/sfx/combat/wall-ricochet.wav")
const RACKET_PARRY_STREAM: AudioStream = preload("res://assets/audio/sfx/combat/racket-parry.wav")
const SHIELD_BLOCK_STREAM: AudioStream = preload("res://assets/audio/sfx/combat/shield-block.wav")
const TARGET_HIT_STREAM: AudioStream = preload("res://assets/audio/sfx/combat/target-hit.wav")
const ENEMY_HIT_STREAM: AudioStream = preload("res://assets/audio/sfx/combat/enemy-hit.wav")

static func enqueue(
	scene_root: Node, world_position: Vector2, effect_kind: int,
	direction: Vector2 = Vector2.ZERO, impact_speed: float = 0.0, scope: Node = null,
	sound_kind_override: int = -1, sound_source: Node = null
) -> void:
	if not is_instance_valid(scene_root) or scene_root.is_queued_for_deletion() or not scene_root.is_inside_tree():
		return
	var tree := scene_root.get_tree()
	if tree.current_scene != scene_root:
		return
	var sound_kind := sound_kind_override if sound_kind_override >= 0 else _sound_for_effect(effect_kind)
	if sound_kind != SoundKind.NONE:
		play_sfx(scene_root, world_position, sound_kind, sound_source, scope)
	var owner_id := scope.get_instance_id() if is_instance_valid(scope) else scene_root.get_instance_id()
	var pending_count := int(scene_root.get_meta(PENDING_META, 0))
	if _count_active_bursts(scene_root, tree) + pending_count >= MAX_ACTIVE_BURSTS_PER_SCENE:
		return
	scene_root.set_meta(PENDING_META, pending_count + 1)
	Callable(CombatFeedback, "_spawn_if_current").call_deferred(
		scene_root.get_instance_id(), owner_id, tree, world_position, effect_kind, direction, impact_speed
	)

static func play_sfx(
	scene_root: Node, world_position: Vector2, sound_kind: int,
	sound_source: Node = null, requested_scope: Node = null
) -> void:
	var scope := resolve_scope(scene_root, sound_source, requested_scope)
	if scope == null:
		return
	var emitter := sound_source if sound_source != null else scope
	if not _is_live_scene_descendant(scene_root, emitter) \
		or (emitter != scope and not scope.is_ancestor_of(emitter)):
		return
	var stream := _stream_for_sound(sound_kind)
	if stream == null or not _allow_sound_voice(scope, sound_kind):
		return
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.bus = "Master"
	player.max_distance = SFX_MAX_DISTANCE
	player.attenuation = SFX_ATTENUATION
	player.panning_strength = SFX_PANNING_STRENGTH
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.add_to_group(&"combat_feedback_sfx")
	if sound_kind == SoundKind.WALL_RICOCHET:
		player.add_to_group(&"combat_feedback_wall_sfx")
	player.finished.connect(player.queue_free, CONNECT_ONE_SHOT)
	scope.add_child(player)
	player.global_position = world_position
	player.play()

static func resolve_scope(
	scene_root: Node, sound_source: Node = null, requested_scope: Node = null
) -> Node:
	if not _is_live_scene_descendant(scene_root, scene_root) \
		or scene_root.get_tree().current_scene != scene_root:
		return null
	if sound_source != null and not _is_live_scene_descendant(scene_root, sound_source):
		return null
	if requested_scope != null:
		if not _is_live_scene_descendant(scene_root, requested_scope):
			return null
		if sound_source != null and requested_scope != sound_source \
			and not requested_scope.is_ancestor_of(sound_source):
			return null
		return requested_scope
	if sound_source != null:
		var ancestor: Node = sound_source
		while ancestor != null:
			if ancestor.has_node("CombatRoom"):
				return ancestor if _is_live_scene_descendant(scene_root, ancestor) else null
			if ancestor == scene_root:
				break
			ancestor = ancestor.get_parent()
		return scene_root
	return scene_root

static func accepted_hit_sound_kind(target: Node) -> int:
	if not is_instance_valid(target):
		return SoundKind.NONE
	if target.is_in_group("practice_target") or target.is_in_group("room_objective_target"):
		return SoundKind.TARGET_HIT
	return SoundKind.ENEMY_HIT

static func _is_live_scene_descendant(scene_root: Node, candidate: Node) -> bool:
	if not is_instance_valid(scene_root) or not is_instance_valid(candidate) \
		or scene_root.is_queued_for_deletion() or candidate.is_queued_for_deletion() \
		or not scene_root.is_inside_tree() or not candidate.is_inside_tree():
		return false
	return candidate == scene_root or scene_root.is_ancestor_of(candidate)

static func _allow_sound_voice(scope: Node, sound_kind: int) -> bool:
	var tree := scope.get_tree()
	var active_count := _count_active_sfx(scope, &"combat_feedback_sfx", tree)
	if sound_kind == SoundKind.WALL_RICOCHET:
		if active_count >= MAX_ACTIVE_SFX_PER_SCOPE - WALL_SFX_RESERVED_VOICES \
			or _count_active_sfx(scope, &"combat_feedback_wall_sfx", tree) >= MAX_ACTIVE_WALL_SFX_PER_SCOPE:
			return false
		var now_msec := Time.get_ticks_msec()
		var last_wall_sfx_msec := int(scope.get_meta(WALL_SFX_DEBOUNCE_META, -WALL_SFX_DEBOUNCE_MSEC))
		if now_msec - last_wall_sfx_msec < WALL_SFX_DEBOUNCE_MSEC:
			return false
		scope.set_meta(WALL_SFX_DEBOUNCE_META, now_msec)
		return true
	if active_count >= MAX_ACTIVE_SFX_PER_SCOPE and not _stop_one_wall_sfx(scope, tree):
		return false
	return true

static func _count_active_sfx(scope: Node, group_name: StringName, tree: SceneTree) -> int:
	var count := 0
	for node in tree.get_nodes_in_group(group_name):
		if node is AudioStreamPlayer2D and is_instance_valid(node) \
			and not node.is_queued_for_deletion() and node.is_playing() \
			and scope.is_ancestor_of(node):
			count += 1
	return count

static func _stop_one_wall_sfx(scope: Node, tree: SceneTree) -> bool:
	for node in tree.get_nodes_in_group(&"combat_feedback_wall_sfx"):
		if node is AudioStreamPlayer2D and is_instance_valid(node) \
			and not node.is_queued_for_deletion() and node.is_playing() \
			and scope.is_ancestor_of(node):
			node.stop()
			node.queue_free()
			return true
	return false

static func _sound_for_effect(effect_kind: int) -> int:
	match effect_kind:
		EffectKind.PARRY:
			return SoundKind.RACKET_PARRY
		EffectKind.WALL_RICOCHET:
			return SoundKind.WALL_RICOCHET
		EffectKind.ENEMY_HIT, EffectKind.CHARGED_HIT:
			return SoundKind.ENEMY_HIT
	return SoundKind.NONE

static func _stream_for_sound(sound_kind: int) -> AudioStream:
	match sound_kind:
		SoundKind.BALL_LAUNCH:
			return BALL_LAUNCH_STREAM
		SoundKind.WALL_RICOCHET:
			return WALL_RICOCHET_STREAM
		SoundKind.RACKET_PARRY:
			return RACKET_PARRY_STREAM
		SoundKind.SHIELD_BLOCK:
			return SHIELD_BLOCK_STREAM
		SoundKind.TARGET_HIT:
			return TARGET_HIT_STREAM
		SoundKind.ENEMY_HIT:
			return ENEMY_HIT_STREAM
	return null

static func _spawn_if_current(
	scene_id: int, owner_id: int, tree: SceneTree, world_position: Vector2,
	effect_kind: int, direction: Vector2, impact_speed: float
) -> void:
	var scene_root := instance_from_id(scene_id) as Node
	if is_instance_valid(scene_root):
		_decrement_pending(scene_root)
	if not is_instance_valid(scene_root) or scene_root.is_queued_for_deletion():
		return
	if not is_instance_valid(tree) or not scene_root.is_inside_tree() \
		or scene_root.get_tree() != tree or tree.current_scene != scene_root:
		return
	var effect_parent := instance_from_id(owner_id) as Node
	if not is_instance_valid(effect_parent) or effect_parent.is_queued_for_deletion() \
		or not effect_parent.is_inside_tree():
		return
	if effect_parent != scene_root and not scene_root.is_ancestor_of(effect_parent):
		return
	if _count_active_bursts(scene_root, tree) >= MAX_ACTIVE_BURSTS_PER_SCENE:
		return

	var burst := BURST_SCENE.instantiate() as CombatFeedbackBurst
	if burst == null:
		return
	var speed_ratio := impact_speed / REFERENCE_SHOT_SPEED
	burst.configure(effect_kind, direction, speed_ratio)
	effect_parent.add_child(burst)
	burst.global_position = world_position
	_kick_screen(effect_parent, effect_kind, direction, speed_ratio)

static func _kick_screen(room: Node, effect_kind: int, direction: Vector2, speed_ratio: float) -> void:
	var is_wall := effect_kind == EffectKind.WALL_RICOCHET
	var threshold := 1.28 if is_wall else 1.16
	if speed_ratio < threshold or not room.has_node("CombatRoom"):
		return
	var shaker := room.get_node_or_null("HitScreenShake") as HitScreenShake
	if shaker == null:
		shaker = HitScreenShake.new()
		shaker.name = "HitScreenShake"
		room.add_child(shaker)
	var strength := clampf(1.3 + (speed_ratio - threshold) * 3.0, 1.3, 3.0)
	shaker.kick(strength * (0.65 if is_wall else 1.0), direction)

static func _count_active_bursts(scene_root: Node, tree: SceneTree) -> int:
	var count := 0
	for node in tree.get_nodes_in_group("combat_feedback_burst"):
		if is_instance_valid(node) and scene_root.is_ancestor_of(node):
			count += 1
	return count

static func _decrement_pending(scene_root: Node) -> void:
	var pending_count := maxi(int(scene_root.get_meta(PENDING_META, 0)) - 1, 0)
	if pending_count == 0:
		if scene_root.has_meta(PENDING_META):
			scene_root.remove_meta(PENDING_META)
	else:
		scene_root.set_meta(PENDING_META, pending_count)
