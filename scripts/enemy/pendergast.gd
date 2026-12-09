class_name Pendergast
extends CharacterBody2D

signal defeated
signal phase_changed(phase: int)

## Provisional test tuning; final boss balance is not established.
const BASE_HEALTH: int = 72
const PHASE_TWO_THRESHOLD: int = 36
const PHASE_THREE_THRESHOLD: int = 24
const PHASE_FOUR_THRESHOLD: int = 12
const SWING_WARNING: float = 0.95
const STAGGER_DURATION: float = 1.65
const PHASE_TRANSITION_DURATION: float = 1.1
const PERFECT_PARRY_WINDOW: float = 0.36
const OVERSPEED_THRESHOLD: float = 930.0
const REFLECTOR_REPOSITION_INTERVAL: float = 7.5
const BOSS_BOLT_SPEED: float = 440.0
const BOSS_BOLT_LIFETIME: float = 3.2
const INITIAL_ATTACK_DELAY: float = 1.0
const PHASE_TWO_INITIAL_ATTACK_DELAY: float = 1.5
const FUTURE_PHASE_INITIAL_ATTACK_DELAY: float = 1.5
const POST_STAGGER_PHASE_ONE_DELAY: float = 0.7
const POST_STAGGER_PHASE_TWO_DELAY: float = 1.8
const POST_TRANSITION_ATTACK_DELAY: float = 1.6
const PHASE_TWO_VOLLEY_INTERVAL: float = 2.05
const FUTURE_PHASE_VOLLEY_INTERVAL: float = 1.75
const MAGNET_WARNING_DURATION: float = 0.9
const MAGNET_CAPTURE_MAX_DURATION: float = 7.0
const MAGNET_RECAPTURE_DELAY: float = 7.5
const PHASE_THREE_ACCURATE_RETURNS: int = 3
const PHASE_FOUR_MAGNET_RETURNS: int = 1
const PHASE_FOUR_MODE_DURATION: float = 5.5
const PHASE_FOUR_HITS_PER_ROTATION: int = 2
const ARENA_ROTATION_DURATION: float = 0.95
const DEFEAT_CLEANUP_DELAY: float = 1.1
const BALL_DEFLECT_SPEED_MULTIPLIER: float = 1.12
const WARNING_DRAW_REACH: float = 1600.0
const ACTIVE_REFLECTOR_COUNT: int = 3
const REFLECTOR_GLOW_TEXTURE_SIZE: int = 64
const REFLECTOR_HIT_GLOW_DURATION: float = 0.28
const ANIMATION_METADATA_PATH: String = "res://assets/boss/pendergast/pendergast.json"
const ATLAS: Texture2D = preload("res://assets/boss/pendergast/pendergast.png")
const CORE_ARMORED: Texture2D = preload("res://assets/boss/pendergast/arena/core-armored.png")
const CORE_EXPOSED: Texture2D = preload("res://assets/boss/pendergast/arena/core-exposed.png")
const BOSS_BOLT_SCENE: PackedScene = preload("res://scenes/hostile_rivet.tscn")
const MAGNET_WARNING_TEXTURE: Texture2D = preload("res://assets/boss/pendergast/arena/magnet-warning.png")
const PENDERGAST_PROJECTILE_TEXTURE: Texture2D = preload("res://assets/boss/pendergast/arena/pendergast-projectile.png")

enum BossState { IDLE, SWING_WARNING, MAGNET_WARNING, STAGGERED, PHASE_TRANSITION, DEFEATED }
enum PhaseFourMode { REFLECTORS, DUEL, MAGNET }

@export var display_name: String = "PENDERGAST"
## Provisional test damage; final boss balance is not established.
@export_range(1, 5, 1) var attack_damage: int = 1

@onready var _body_sprite: AnimatedSprite2D = $Visuals/BossSprite
@onready var _core_visual: Sprite2D = $Visuals/CoreVisual

var health: int = BASE_HEALTH
var max_health: int = BASE_HEALTH
var enemy_level: int = 1
var phase: int = 1
var _state: BossState = BossState.IDLE
var _state_remaining: float = INITIAL_ATTACK_DELAY
var _attack_remaining: float = INITIAL_ATTACK_DELAY
var _reflector_reposition_remaining: float = REFLECTOR_REPOSITION_INTERVAL
var _reflector_pattern: int = 0
var _attack_aim: Vector2 = Vector2.LEFT
var _player: Player
var _phase_one_successful_parries: int = 0
var _reflected_ball_ids: Dictionary = {}
var _tracked_ball_ids: Dictionary = {}
var _owned_bolts: Array[HostileRivet] = []
var _defeated_emitted: bool = false
var _flash_remaining: float = 0.0
var _hurt_remaining: float = 0.0
var _attack_count: int = 0
var _reflector_glow_elapsed: float = 0.0
var _reflector_glow_texture: Texture2D
var _reflector_hit_remaining: Dictionary = {}
var ball_captured: bool = false
var accurate_returns: int = 0
var arena_angle_degrees: float = 0.0
var arena_rotating: bool = false
var phase_four_mode: PhaseFourMode = PhaseFourMode.REFLECTORS
var _captured_ball_ref: WeakRef
var _captured_ball_is_physical: bool = false
var _ball_capture_remaining: float = 0.0
var _magnet_cycle_remaining: float = 0.4
var _phase_four_mode_remaining: float = PHASE_FOUR_MODE_DURATION
var _phase_four_hits_since_rotation: int = 0
var _arena_rotation_tween: Tween
var _arena_rotation_token: int = 0
var _arena_collision_states: Dictionary = {}
var _rotation_player_physics_enabled: bool = true
var _rotation_player_shape_disabled: bool = false
var _rotation_player_layer: int = 0
var _rotation_player_mask: int = 0
var _rotation_player_protected: bool = false
var _magnet_marker: Sprite2D
var _captured_ball_visual: Sprite2D
var _arena_pivot: Node2D
var _arena_geometry: Node2D


func configure_level(level: int, _level_config: EnemyLevelConfigResource) -> bool:
	if is_inside_tree() or level < 1:
		return false
	enemy_level = level
	return true


func _ready() -> void:
	health = maxi(max_health, 1)
	add_to_group(&"damageable")
	add_to_group(&"combat_enemy")
	add_to_group(&"boss_enemy")
	_body_sprite.sprite_frames = _build_frames()
	_body_sprite.play(&"idle")
	var portrait := AtlasTexture.new()
	portrait.atlas = preload("res://assets/boss/pendergast/pendergast-hud.png")
	portrait.region = Rect2(0.0, 0.0, 32.0, 28.0)
	portrait.filter_clip = true
	set_meta(&"hud_portrait", portrait)
	_player = get_parent().get_node_or_null("Player") as Player
	_create_magnet_marker()
	_arena_pivot = get_parent().get_node_or_null("RotatingArena") as Node2D
	_arena_geometry = _arena_pivot.get_node_or_null("RotatingArenaGeometry") as Node2D if is_instance_valid(_arena_pivot) else null
	if is_instance_valid(_player) and _player.has_signal("died") \
		and not _player.died.is_connected(_on_player_died):
		_player.died.connect(_on_player_died)
	if not get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.connect(_on_tree_node_added)
	_set_phase(1)
	_refresh_hud()
	call_deferred("_track_existing_balls")


func _exit_tree() -> void:
	if get_tree() != null and get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.disconnect(_on_tree_node_added)
	if is_instance_valid(_player) and _player.has_signal("died") \
		and _player.died.is_connected(_on_player_died):
		_player.died.disconnect(_on_player_died)
	_cancel_arena_rotation()
	_return_captured_ball(false)
	_set_player_ball_capture_lock(false)
	_cancel_owned_bolts()


func force_phase_for_qa(phase_number: int) -> bool:
	if _defeated_emitted or phase_number < 1 or phase_number > 4:
		return false
	_set_phase(phase_number)
	return true


func force_ball_capture_for_qa() -> bool:
	if phase not in [3, 4] or _defeated_emitted:
		return false
	_capture_player_ball()
	return ball_captured


func force_ball_return_for_qa() -> void:
	_return_captured_ball()


func force_arena_rotation_for_qa() -> bool:
	if phase != 4 or _defeated_emitted or arena_rotating:
		return false
	_begin_arena_rotation()
	return arena_rotating


func force_defeat_for_qa() -> void:
	_finish_defeat()


func get_qa_state() -> Dictionary:
	return {
		"phase": phase,
		"ball_captured": ball_captured,
		"accurate_returns": accurate_returns,
		"arena_angle_degrees": arena_angle_degrees,
		"arena_rotating": arena_rotating,
		"phase_four_mode": PhaseFourMode.keys()[phase_four_mode],
	}


func get_phase() -> int:
	return phase


func is_shielded() -> bool:
	return (phase == 2 or (phase == 4 and phase_four_mode == PhaseFourMode.REFLECTORS)) \
		and _state != BossState.DEFEATED


func _process(delta: float) -> void:
	_track_existing_balls()
	_update_captured_ball()
	_flash_remaining = maxf(_flash_remaining - delta, 0.0)
	_hurt_remaining = maxf(_hurt_remaining - delta, 0.0)
	if is_instance_valid(_body_sprite):
		_body_sprite.modulate = Color(1.0, 0.75, 0.58) if _flash_remaining > 0.0 else Color.WHITE
	if is_instance_valid(_magnet_marker):
		_magnet_marker.visible = _state == BossState.MAGNET_WARNING
		if _magnet_marker.visible:
			var pulse := (sin(float(Time.get_ticks_msec()) * 0.012) + 1.0) * 0.5
			_magnet_marker.modulate = Color(1.0, 1.0, 1.0, lerpf(0.62, 1.0, pulse))
	if is_instance_valid(_captured_ball_visual):
		_captured_ball_visual.visible = ball_captured and not _captured_ball_is_physical
	_update_reflector_glows(delta)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _defeated_emitted:
		return
	if not is_instance_valid(_player):
		_player = get_parent().get_node_or_null("Player") as Player
	if arena_rotating:
		_update_animation()
		return
	if ball_captured:
		_ball_capture_remaining -= delta
		if _ball_capture_remaining <= 0.0:
			_return_captured_ball()
	elif phase == 3 or (phase == 4 and phase_four_mode == PhaseFourMode.MAGNET):
		_magnet_cycle_remaining -= delta
	if phase == 4 and _state == BossState.IDLE and not arena_rotating:
		_phase_four_mode_remaining -= delta
		if _phase_four_mode_remaining <= 0.0:
			_advance_phase_four_mode()
	match _state:
		BossState.IDLE:
			_attack_remaining -= delta
			if phase == 1 and _attack_remaining <= 0.0:
				_begin_swing_warning()
			elif phase == 2 or (phase == 4 and phase_four_mode == PhaseFourMode.REFLECTORS):
				_reflector_reposition_remaining -= delta
				if _reflector_reposition_remaining <= 0.0:
					_reposition_reflectors()
					_reflector_reposition_remaining = REFLECTOR_REPOSITION_INTERVAL
				if _attack_remaining <= 0.0:
					_begin_ranged_warning()
			elif phase == 3 or (phase == 4 and phase_four_mode == PhaseFourMode.MAGNET):
				if not ball_captured and _magnet_cycle_remaining <= 0.0:
					_begin_magnet_warning()
				elif _attack_remaining <= 0.0:
					_begin_ranged_warning()
			elif phase == 4 and phase_four_mode == PhaseFourMode.DUEL:
				if _attack_remaining <= 0.0:
					_begin_swing_warning()
		BossState.SWING_WARNING:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				if phase == 1 or (phase == 4 and phase_four_mode == PhaseFourMode.DUEL):
					# A missed swing never exposes the core; the duel advances only
					# after a successful player parry.
					_state = BossState.IDLE
					_attack_remaining = POST_STAGGER_PHASE_ONE_DELAY if phase == 1 else 0.9
					_hint("REBATA A BOLA DEVOLVIDA PELA RAQUETE" if phase == 1 else "REBATA DURANTE O GOLPE")
					_update_animation()
					_refresh_hud()
				else:
					_fire_ranged_attack()
		BossState.MAGNET_WARNING:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				_capture_player_ball()
				_state = BossState.IDLE
				_attack_remaining = 0.0
				_update_animation()
				_refresh_hud()
		BossState.STAGGERED:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				_state = BossState.IDLE
				_attack_remaining = POST_STAGGER_PHASE_ONE_DELAY if phase == 1 else POST_STAGGER_PHASE_TWO_DELAY
				_update_animation()
				_refresh_hud()
		BossState.PHASE_TRANSITION:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				_state = BossState.IDLE
				_attack_remaining = POST_TRANSITION_ATTACK_DELAY
				_update_animation()
				_refresh_hud()
	_update_animation()


func take_damage(amount: int, source: Node = null) -> bool:
	if source is RicochetBall:
		var ball := source as RicochetBall
		return _take_ball_damage(amount, ball, ball.get_ball_speed())
	if source is HostileRivet:
		return _take_parried_bolt_damage(amount, source as HostileRivet)
	return false


## RicochetBall supplies the incoming speed captured before reflecting from this collider.
func take_direct_projectile_impact_with_speed(
	amount: int, source: Node, _incoming_direction: Vector2, _surface_normal: Vector2,
	incoming_speed: float
) -> bool:
	if not source is RicochetBall:
		return false
	return _take_ball_damage(amount, source as RicochetBall, incoming_speed)


func _take_ball_damage(amount: int, ball: RicochetBall, incoming_speed: float) -> bool:
	if _defeated_emitted or health <= 0 or amount <= 0 or arena_rotating \
		or _state == BossState.PHASE_TRANSITION:
		return false
	if phase == 3 or (phase == 4 and phase_four_mode == PhaseFourMode.MAGNET):
		_deflect_ball(ball)
		return false
	if (phase == 1 or (phase == 4 and phase_four_mode == PhaseFourMode.DUEL)) \
		and _state != BossState.STAGGERED:
		if _phase_one_successful_parries > 0 and incoming_speed >= OVERSPEED_THRESHOLD:
			_begin_stagger("BOLA RÁPIDA — NÚCLEO EXPOSTO")
		else:
			_deflect_ball(ball)
			_hint("PENDERGAST DEVOLVEU A BOLA — REBATA-A")
		return false
	var ball_was_reflected: bool = _reflected_ball_ids.has(ball.get_instance_id()) \
		and ball.is_boss_reflector_charged()
	if (phase == 2 or (phase == 4 and phase_four_mode == PhaseFourMode.REFLECTORS)) \
		and not ball_was_reflected:
		_deflect_ball(ball)
		_hint("BOLA BLOQUEADA — USE UM REFLETOR")
		return false
	_reflected_ball_ids.erase(ball.get_instance_id())
	ball.set_boss_reflector_charge(false)
	return _apply_health_loss(amount)


func _take_parried_bolt_damage(amount: int, bolt: HostileRivet) -> bool:
	if _defeated_emitted or health <= 0 or amount <= 0 or _state == BossState.PHASE_TRANSITION \
		or arena_rotating or not bolt.is_friendly_projectile():
		return false
	var allowed := phase == 3 or (phase == 4 and phase_four_mode == PhaseFourMode.MAGNET)
	if not allowed:
		return false
	var phase_before_hit := phase
	if not _apply_health_loss(amount):
		return false
	accurate_returns += 1
	if phase_before_hit == 3 and phase == 3 and accurate_returns >= PHASE_THREE_ACCURATE_RETURNS:
		_return_captured_ball()
	elif phase_before_hit == 4 and phase == 4:
		if accurate_returns >= PHASE_FOUR_MAGNET_RETURNS:
			_return_captured_ball()
	_hint("DEVOLUÇÃO CERTA — %d" % accurate_returns)
	return true


func _apply_health_loss(amount: int) -> bool:
	var phase_before_hit := phase
	var accepted := mini(amount, health)
	if accepted <= 0:
		return false
	health = maxi(health - accepted, 0)
	_flash_remaining = 0.12
	_hurt_remaining = 0.18
	_refresh_hud()
	if phase_before_hit == 1 and health <= PHASE_TWO_THRESHOLD:
		health = PHASE_TWO_THRESHOLD
		_set_phase(2)
	elif phase_before_hit == 2 and health <= PHASE_THREE_THRESHOLD:
		health = PHASE_THREE_THRESHOLD
		_set_phase(3)
	elif phase_before_hit == 3 and health <= PHASE_FOUR_THRESHOLD:
		health = PHASE_FOUR_THRESHOLD
		_set_phase(4)
	elif health <= 0:
		_finish_defeat()
	if phase_before_hit == 4 and health > 0 and phase == 4 and not _defeated_emitted:
		_register_phase_four_strong_hit()
	return true


func _set_phase(next_phase: int) -> void:
	if next_phase < 1 or next_phase > 4 or _defeated_emitted:
		return
	if ball_captured:
		_return_captured_ball()
	if next_phase > 1:
		_cancel_owned_bolts()
	phase = next_phase
	_clear_reflector_charges()
	_reflected_ball_ids.clear()
	_state_remaining = PHASE_TRANSITION_DURATION if phase > 1 else 0.0
	_state = BossState.PHASE_TRANSITION if phase > 1 else BossState.IDLE
	_attack_count = 0
	if phase == 1:
		_phase_one_successful_parries = 0
		_attack_remaining = INITIAL_ATTACK_DELAY
		_set_reflectors_active(false)
		_hint("REBATIDA: ACELERE A BOLA OU ACERTE NO TEMPO CERTO")
	elif phase == 2:
		_attack_remaining = PHASE_TWO_INITIAL_ATTACK_DELAY
		_reflector_reposition_remaining = REFLECTOR_REPOSITION_INTERVAL
		_reflector_pattern = 0
		_set_reflectors_active(true)
		_hint("FAÇA A BOLA TOCAR UM REFLETOR")
		GameAudio.play_world(&"boss_phase", global_position, 1500.0, 0.0, self)
	elif phase == 3:
		_attack_remaining = FUTURE_PHASE_INITIAL_ATTACK_DELAY
		_magnet_cycle_remaining = 0.35
		accurate_returns = 0
		_set_reflectors_active(false)
		_hint("AVISO DO ÍMÃ — A BOLA VAI SER CAPTURADA")
		GameAudio.play_world(&"boss_phase", global_position, 1500.0, 0.0, self)
	else:
		_attack_remaining = 0.9
		_reflector_reposition_remaining = REFLECTOR_REPOSITION_INTERVAL
		phase_four_mode = PhaseFourMode.REFLECTORS
		_phase_four_mode_remaining = PHASE_FOUR_MODE_DURATION
		_phase_four_hits_since_rotation = 0
		_magnet_cycle_remaining = 0.2
		accurate_returns = 0
		_set_reflectors_active(true)
		_hint("ARENA GIRATÓRIA — REBATA, USE REFLETORES E DESVIE-SE")
		_begin_arena_rotation()
	phase_changed.emit(phase)
	_update_animation()
	_refresh_hud()


func _begin_swing_warning() -> void:
	_state = BossState.SWING_WARNING
	_state_remaining = SWING_WARNING
	_attack_aim = _aim_at_player()
	_hint("PREPARE A REBATIDA — PARRY NO ÚLTIMO INSTANTE")
	GameAudio.play_world(&"racket_swing", global_position, 1500.0, 0.0, self)
	_update_animation()
	_refresh_hud()


func _begin_stagger(message: String) -> void:
	var can_open_core := phase == 1 or (phase == 4 and phase_four_mode == PhaseFourMode.DUEL)
	if not can_open_core or _state == BossState.STAGGERED or _defeated_emitted:
		return
	_state = BossState.STAGGERED
	_state_remaining = STAGGER_DURATION
	_attack_remaining = 0.0
	_hint(message)
	GameAudio.play_world(&"boss_phase", global_position, 1500.0, 0.0, self)
	_update_animation()
	_refresh_hud()


func _begin_ranged_warning() -> void:
	_state = BossState.SWING_WARNING
	_state_remaining = 0.72
	_attack_aim = _aim_at_player()
	_hint("PENDERGAST ARMA O DISPARO — DESVIE-SE")
	GameAudio.play_world(&"enemy_fire", global_position, 1500.0, 0.0, self)
	_update_animation()
	_refresh_hud()


func _begin_magnet_warning() -> void:
	if _defeated_emitted or ball_captured or _state == BossState.PHASE_TRANSITION:
		return
	_state = BossState.MAGNET_WARNING
	_state_remaining = MAGNET_WARNING_DURATION
	_attack_aim = _aim_at_player()
	_magnet_cycle_remaining = MAGNET_WARNING_DURATION
	_hint("ÍMÃ ARMADO — DESVIE-SE; A BOLA SERÁ PRESA")
	GameAudio.play_world(&"boss_phase", global_position, 1500.0, 0.0, self)
	_update_animation()
	_refresh_hud()


func _fire_ranged_attack() -> void:
	if not is_inside_tree() or _defeated_emitted:
		return
	_state = BossState.IDLE
	_attack_remaining = PHASE_TWO_VOLLEY_INTERVAL if phase == 2 else FUTURE_PHASE_VOLLEY_INTERVAL
	_attack_count += 1
	var parent := get_tree().get_first_node_in_group(&"hostile_projectile_container")
	if parent == null:
		parent = get_parent()
	if parent == null:
		return
	var angles: Array[float] = []
	if phase == 3 or (phase == 4 and phase_four_mode == PhaseFourMode.MAGNET):
		if _attack_count % 2 == 0:
			angles.assign([-0.12, 0.12])
		else:
			angles.append(0.0)
	else:
		if _attack_count % 2 == 0:
			angles.assign([-0.16, 0.0, 0.16])
		else:
			angles.assign([-0.27, 0.0, 0.27])
	for angle in angles:
		var bolt := BOSS_BOLT_SCENE.instantiate() as HostileRivet
		if bolt == null:
			continue
		if phase == 3 or (phase == 4 and phase_four_mode == PhaseFourMode.MAGNET):
			# These volleys are the player's only way to damage the boss while the
			# ball is held. Let them cross the rotating arena's internal walls.
			bolt.collision_mask = 2 # Player; the racket sweep parries independently.
		var bolt_sprite := bolt.get_node_or_null("Visuals/Sprite2D") as Sprite2D
		if bolt_sprite != null:
			bolt_sprite.texture = PENDERGAST_PROJECTILE_TEXTURE
			bolt_sprite.scale = Vector2.ONE * 1.5
		parent.add_child(bolt)
		bolt.global_position = global_position + Vector2(-108.0, -110.0)
		bolt.launch(_attack_aim.rotated(angle), self, BOSS_BOLT_SPEED, attack_damage, BOSS_BOLT_LIFETIME)
		_owned_bolts.append(bolt)
		bolt.finished.connect(_on_bolt_finished.bind(bolt), CONNECT_ONE_SHOT)
	_update_animation()
	_refresh_hud()


func _deflect_ball(ball: RicochetBall) -> void:
	if not is_instance_valid(ball):
		return
	var destination := _player.global_position if is_instance_valid(_player) else Vector2(160.0, 560.0)
	var direction := (destination - ball.global_position).normalized()
	if direction.is_zero_approx():
		direction = Vector2.LEFT
	ball.deflect_from_boss(direction, BALL_DEFLECT_SPEED_MULTIPLIER)


func _create_magnet_marker() -> void:
	_magnet_marker = Sprite2D.new()
	_magnet_marker.name = "MagnetWarningMarker"
	_magnet_marker.texture = MAGNET_WARNING_TEXTURE
	_magnet_marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_magnet_marker.position = Vector2(-132.0, -246.0)
	_magnet_marker.scale = Vector2.ONE * 1.5
	_magnet_marker.z_index = 5
	_magnet_marker.visible = false
	add_child(_magnet_marker)
	_captured_ball_visual = Sprite2D.new()
	_captured_ball_visual.name = "MagnetCapturedBallVisual"
	_captured_ball_visual.texture = PENDERGAST_PROJECTILE_TEXTURE
	_captured_ball_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_captured_ball_visual.position = Vector2(-108.0, -196.0) # Test values: local marker offset and size.
	_captured_ball_visual.scale = Vector2.ONE * 1.5
	_captured_ball_visual.z_index = 6
	_captured_ball_visual.visible = false
	add_child(_captured_ball_visual)


func _capture_player_ball() -> void:
	if ball_captured or _defeated_emitted:
		return
	ball_captured = true
	_attack_remaining = 0.0
	if _state == BossState.MAGNET_WARNING:
		_state = BossState.IDLE
		_state_remaining = 0.0
	accurate_returns = 0
	_ball_capture_remaining = MAGNET_CAPTURE_MAX_DURATION
	_captured_ball_ref = null
	_captured_ball_is_physical = false
	_set_player_ball_capture_lock(true)
	for candidate in get_tree().get_nodes_in_group(&"ricochet_ball"):
		var ball := candidate as RicochetBall
		if ball == null or not is_instance_valid(ball) or not ball.is_primary_projectile():
			continue
		if ball.capture_for_boss():
			_captured_ball_ref = weakref(ball)
			_captured_ball_is_physical = true
			ball.update_boss_capture_position(_magnet_ball_position())
			break
	_magnet_cycle_remaining = MAGNET_RECAPTURE_DELAY
	_hint("BOLA PRESA PELO ÍMÃ — PARE OS REBITES COM A RAQUETE")
	_update_animation()
	_refresh_hud()


func _return_captured_ball(return_to_player: bool = true) -> void:
	if not ball_captured:
		_set_player_ball_capture_lock(false)
		return
	ball_captured = false
	_ball_capture_remaining = 0.0
	if is_instance_valid(_captured_ball_visual):
		_captured_ball_visual.hide()
	var ball: RicochetBall
	if _captured_ball_ref != null:
		ball = _captured_ball_ref.get_ref() as RicochetBall
	_captured_ball_ref = null
	_captured_ball_is_physical = false
	if is_instance_valid(ball) and ball.is_boss_captured():
		ball.release_from_boss(return_to_player)
	_set_player_ball_capture_lock(false)
	if phase == 3 or (phase == 4 and phase_four_mode == PhaseFourMode.MAGNET):
		_magnet_cycle_remaining = MAGNET_RECAPTURE_DELAY
	_hint("BOLA DEVOLVIDA — VOCÊ PODE LANÇÁ-LA DE NOVO")
	_update_animation()
	_refresh_hud()


func _update_captured_ball() -> void:
	if not ball_captured:
		return
	if not _captured_ball_is_physical:
		return
	var ball: RicochetBall
	if _captured_ball_ref != null:
		ball = _captured_ball_ref.get_ref() as RicochetBall
	if not is_instance_valid(ball) or not ball.is_boss_captured():
		_return_captured_ball()
		return
	ball.update_boss_capture_position(_magnet_ball_position())


func _magnet_ball_position() -> Vector2:
	return global_position + Vector2(-108.0, -196.0)


func _set_player_ball_capture_lock(active: bool) -> void:
	if not is_instance_valid(_player):
		return
	var launcher := _player.get_node_or_null("BallLauncher")
	if launcher != null and launcher.has_method("set_boss_capture_active"):
		launcher.call("set_boss_capture_active", active)
	for path in ["ReticleVisual", "TrajectoryPreview"]:
		var visual := _player.get_node_or_null(path)
		if visual is CanvasItem:
			(visual as CanvasItem).visible = not active and not _player.is_dead


func _on_player_died() -> void:
	_cancel_arena_rotation()
	_return_captured_ball(false)


func _advance_phase_four_mode() -> void:
	var previous_mode := phase_four_mode
	_clear_reflector_charges()
	_reflected_ball_ids.clear()
	phase_four_mode = (phase_four_mode + 1) % PhaseFourMode.size()
	if previous_mode == PhaseFourMode.MAGNET and ball_captured:
		_return_captured_ball()
	_phase_four_mode_remaining = PHASE_FOUR_MODE_DURATION
	accurate_returns = 0
	_attack_remaining = 0.65
	if phase_four_mode == PhaseFourMode.REFLECTORS:
		_set_reflectors_active(true)
		_reflector_reposition_remaining = 2.5
		_hint("REFLETORES ATIVOS — CARREGUE A BOLA E ATINJA O NÚCLEO")
	elif phase_four_mode == PhaseFourMode.DUEL:
		_set_reflectors_active(false)
		_phase_one_successful_parries = 0
		_hint("TROCA DE REBATIDA — PARE O GOLPE E DEVOLVA A BOLA")
	else:
		_set_reflectors_active(false)
		_magnet_cycle_remaining = 0.2
		_hint("ÍMÃ ARMADO — DESVIE-SE E DEVOLVA OS REBITES")
	GameAudio.play_world(&"boss_phase", global_position, 1500.0, 0.0, self)
	_refresh_hud()


func _register_phase_four_strong_hit() -> void:
	if _defeated_emitted or health <= 0 or phase != 4 or arena_rotating:
		return
	_phase_four_hits_since_rotation += 1
	if _phase_four_hits_since_rotation < PHASE_FOUR_HITS_PER_ROTATION:
		return
	_phase_four_hits_since_rotation = 0
	_hint("GOLPE FORTE — A ARENA VAI GIRAR")
	_begin_arena_rotation()


func _begin_arena_rotation() -> void:
	if arena_rotating or not is_instance_valid(_arena_pivot) or _defeated_emitted:
		return
	_arena_rotation_token += 1
	var rotation_token := _arena_rotation_token
	arena_rotating = true
	_cancel_owned_bolts()
	_protect_player_for_rotation()
	_arena_collision_states.clear()
	if is_instance_valid(_arena_geometry):
		for candidate in _arena_geometry.find_children("*", "CollisionShape2D", true, false):
			var shape := candidate as CollisionShape2D
			_arena_collision_states[shape] = shape.disabled
			shape.set_deferred("disabled", true)
	GameAudio.play_world(&"boss_phase", global_position, 1500.0, 0.0, self)
	_update_animation()
	_arena_rotation_tween = create_tween()
	_arena_rotation_tween.tween_property(
		_arena_pivot, "rotation", _arena_pivot.rotation + PI * 0.5, ARENA_ROTATION_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _arena_rotation_tween.finished
	if not _is_arena_rotation_current(rotation_token):
		return
	arena_angle_degrees = fposmod(rad_to_deg(_arena_pivot.rotation), 360.0)
	_restore_arena_collisions()
	_set_reflectors_active(phase == 2 or (phase == 4 and phase_four_mode == PhaseFourMode.REFLECTORS))
	await get_tree().physics_frame
	if not _is_arena_rotation_current(rotation_token):
		return
	_restore_player_after_rotation()
	arena_rotating = false
	_hint("ARENA GIRADA — AS PAREDES INTERNAS MUDARAM DE LUGAR")
	_update_animation()
	_refresh_hud()


func _is_arena_rotation_current(token: int) -> bool:
	return token == _arena_rotation_token and is_inside_tree() and not _defeated_emitted


func _cancel_arena_rotation() -> void:
	_arena_rotation_token += 1
	if _arena_rotation_tween != null and _arena_rotation_tween.is_valid():
		_arena_rotation_tween.kill()
	if arena_rotating and is_instance_valid(_arena_pivot):
		# Test value: cancelled rotations snap to the nearest completed quarter turn.
		_arena_pivot.rotation = roundf(_arena_pivot.rotation / (PI * 0.5)) * (PI * 0.5)
		arena_angle_degrees = fposmod(rad_to_deg(_arena_pivot.rotation), 360.0)
	_restore_arena_collisions()
	_restore_player_after_rotation()
	arena_rotating = false


func _protect_player_for_rotation() -> void:
	if not is_instance_valid(_player):
		return
	_rotation_player_protected = true
	_rotation_player_physics_enabled = _player.is_physics_processing()
	_rotation_player_layer = _player.collision_layer
	_rotation_player_mask = _player.collision_mask
	_player.set_physics_process(false)
	_player.velocity = Vector2.ZERO
	_player.collision_layer = 0
	_player.collision_mask = 0
	var shape := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null:
		_rotation_player_shape_disabled = shape.disabled
		shape.set_deferred("disabled", true)


func _restore_player_after_rotation() -> void:
	if not _rotation_player_protected:
		return
	if is_instance_valid(_player) and not _player.is_dead:
		_player.global_position = Vector2(176.0, 560.0)
		_player.velocity = Vector2.ZERO
		_player.collision_layer = _rotation_player_layer
		_player.collision_mask = _rotation_player_mask
		var shape := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape != null:
			shape.set_deferred("disabled", _rotation_player_shape_disabled)
		_player.set_physics_process(_rotation_player_physics_enabled)
	_rotation_player_protected = false


func _restore_arena_collisions() -> void:
	for candidate in _arena_collision_states.keys():
		var shape := candidate as CollisionShape2D
		if is_instance_valid(shape):
			shape.set_deferred("disabled", bool(_arena_collision_states[candidate]))
	_arena_collision_states.clear()


func _aim_at_player() -> Vector2:
	if not is_instance_valid(_player):
		return Vector2.LEFT
	var direction := (_player.global_position + Vector2(0.0, -38.0) - (global_position + Vector2(-108.0, -110.0))).normalized()
	return Vector2.LEFT if direction.is_zero_approx() else direction


func _on_tree_node_added(node: Node) -> void:
	if node is RicochetBall:
		call_deferred("_track_ball", node)


func _track_existing_balls() -> void:
	if not is_inside_tree():
		return
	for candidate in get_tree().get_nodes_in_group(&"ricochet_ball"):
		_track_ball(candidate)


func _track_ball(candidate: Node) -> void:
	var ball := candidate as RicochetBall
	if ball == null or not is_instance_valid(ball) or not ball.is_inside_tree() \
		or not ball.is_primary_projectile():
		return
	var instance_id := ball.get_instance_id()
	if _tracked_ball_ids.has(instance_id):
		return
	_tracked_ball_ids[instance_id] = weakref(ball)
	if not ball.bounced.is_connected(_on_ball_bounced):
		ball.bounced.connect(_on_ball_bounced.bind(ball))
	if not ball.parry_succeeded.is_connected(_on_ball_parry_succeeded):
		ball.parry_succeeded.connect(_on_ball_parry_succeeded.bind(ball))
	if not ball.tree_exited.is_connected(_on_ball_tree_exited.bind(instance_id)):
		ball.tree_exited.connect(_on_ball_tree_exited.bind(instance_id), CONNECT_ONE_SHOT)


func _on_ball_tree_exited(instance_id: int) -> void:
	_tracked_ball_ids.erase(instance_id)
	_reflected_ball_ids.erase(instance_id)


func _on_ball_bounced(
	_bounce_index: int, _impact_position: Vector2, _normal: Vector2,
	collider: Object, ball: RicochetBall
) -> void:
	if phase < 2 or not collider is Node:
		return
	var reflector := collider as Node
	if not reflector.is_in_group(&"pendergast_reflector") or not reflector.is_visible_in_tree():
		return
	_reflected_ball_ids[ball.get_instance_id()] = true
	ball.set_boss_reflector_charge(true)
	_reflector_hit_remaining[reflector.get_instance_id()] = REFLECTOR_HIT_GLOW_DURATION
	var reflector_sprite := reflector.get_node_or_null("Sprite2D") as Sprite2D
	if reflector_sprite != null:
		reflector_sprite.frame = 2
	_hint("REFLETOR ATIVOU A BOLA — ATINJA O NÚCLEO")


func _on_ball_parry_succeeded(_swing_id: int, ball: RicochetBall) -> void:
	if not is_instance_valid(ball):
		return
	if phase == 2 or (phase == 4 and phase_four_mode == PhaseFourMode.REFLECTORS):
		return
	if phase != 1 and not (phase == 4 and phase_four_mode == PhaseFourMode.DUEL):
		return
	_phase_one_successful_parries += 1
	var speed_after_parry := ball.increase_boss_parry_speed()
	if phase == 4 and phase_four_mode == PhaseFourMode.DUEL \
		and _state == BossState.SWING_WARNING:
		_begin_stagger("REBATIDA CERTA — NÚCLEO EXPOSTO")
		return
	if speed_after_parry >= OVERSPEED_THRESHOLD:
		_begin_stagger("BOLA RÁPIDA — NÚCLEO EXPOSTO")
		return
	if _state == BossState.SWING_WARNING and _state_remaining <= PERFECT_PARRY_WINDOW:
		_begin_stagger("PARADA PERFEITA — NÚCLEO EXPOSTO")


func _clear_reflector_charges() -> void:
	for value in _tracked_ball_ids.values():
		if not value is WeakRef:
			continue
		var ball := (value as WeakRef).get_ref() as RicochetBall
		if is_instance_valid(ball):
			ball.set_boss_reflector_charge(false)


func _reflectors() -> Array[Node2D]:
	var result: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group(&"pendergast_reflector"):
		if is_instance_valid(node) and node is Node2D and get_parent().is_ancestor_of(node):
			result.append(node as Node2D)
	result.sort_custom(func(a: Node2D, b: Node2D) -> bool: return String(a.name) < String(b.name))
	return result


func _set_reflectors_active(active: bool) -> void:
	_reflector_hit_remaining.clear()
	for reflector in _reflectors():
		var collision := reflector.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collision != null:
			collision.set_deferred("disabled", not active)
		if active:
			_ensure_reflector_glow(reflector)
		var reflector_sprite := reflector.get_node_or_null("Sprite2D") as Sprite2D
		if reflector_sprite != null:
			reflector_sprite.frame = 1 if active else 0
		reflector.visible = active
		var glow := reflector.get_node_or_null("PendergastReflectorGlow") as Sprite2D
		if glow != null:
			glow.visible = active


func _ensure_reflector_glow(reflector: Node2D) -> void:
	if reflector.get_node_or_null("PendergastReflectorGlow") != null:
		return
	if _reflector_glow_texture == null:
		_reflector_glow_texture = _build_reflector_glow_texture()
	var glow := Sprite2D.new()
	glow.name = "PendergastReflectorGlow"
	glow.texture = _reflector_glow_texture
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.position = Vector2.ZERO
	glow.z_index = -1
	glow.scale = Vector2(3.2, 2.5)
	glow.modulate = Color(0.12, 0.82, 1.0, 0.28)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = additive
	reflector.add_child(glow)


func _build_reflector_glow_texture() -> Texture2D:
	var image := Image.create(
		REFLECTOR_GLOW_TEXTURE_SIZE,
		REFLECTOR_GLOW_TEXTURE_SIZE,
		false,
		Image.FORMAT_RGBA8
	)
	var center := Vector2.ONE * (float(REFLECTOR_GLOW_TEXTURE_SIZE - 1) * 0.5)
	var radius := maxf(center.x, 1.0)
	for y in range(REFLECTOR_GLOW_TEXTURE_SIZE):
		for x in range(REFLECTOR_GLOW_TEXTURE_SIZE):
			var normalized_distance := Vector2(float(x), float(y)).distance_to(center) / radius
			var alpha := pow(maxf(1.0 - normalized_distance, 0.0), 2.4)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)


func _update_reflector_glows(delta: float) -> void:
	if phase < 2 or _state == BossState.DEFEATED:
		return
	_reflector_glow_elapsed += delta
	var pulse := (sin(_reflector_glow_elapsed * 5.0) + 1.0) * 0.5
	for reflector in _reflectors():
		if not reflector.visible:
			continue
		var reflector_instance_id := reflector.get_instance_id()
		var hit_remaining := maxf(
			float(_reflector_hit_remaining.get(reflector_instance_id, 0.0)) - delta,
			0.0
		)
		if hit_remaining > 0.0:
			_reflector_hit_remaining[reflector_instance_id] = hit_remaining
		else:
			_reflector_hit_remaining.erase(reflector_instance_id)
		var reflector_sprite := reflector.get_node_or_null("Sprite2D") as Sprite2D
		if reflector_sprite != null:
			reflector_sprite.frame = 2 if hit_remaining > 0.0 else 1
		var glow := reflector.get_node_or_null("PendergastReflectorGlow") as Sprite2D
		if glow == null:
			continue
		glow.scale = Vector2(3.0, 2.3) * lerpf(0.9, 1.18, pulse)
		glow.modulate = Color(0.12, 0.82, 1.0, lerpf(0.18, 0.48, pulse))


func _reposition_reflectors() -> void:
	# Test values: positions keep all reflector bounds within the rotated play area.
	var positions: Array[Array] = [
		[Vector2(-165.0, -145.0), Vector2(0.0, -190.0), Vector2(165.0, -145.0)],
		[Vector2(-165.0, 145.0), Vector2(0.0, 190.0), Vector2(165.0, 145.0)],
		[Vector2(-165.0, 145.0), Vector2(0.0, 0.0), Vector2(165.0, 145.0)],
	]
	_reflector_pattern = (_reflector_pattern + 1) % positions.size()
	var reflectors := _reflectors()
	for index in range(mini(reflectors.size(), ACTIVE_REFLECTOR_COUNT)):
		reflectors[index].position = positions[_reflector_pattern][index]
		reflectors[index].rotation = [-0.45, 0.0, 0.45][index] * (-1.0 if _reflector_pattern % 2 else 1.0)
	GameAudio.play_world(&"boss_phase", global_position, 1300.0, 0.0, self)
	_hint("REFLETORES REPOSICIONADOS")


func _update_default_hint() -> void:
	pass


func _hint(_message: String) -> void:
	# Phase text moved out with the dedicated boss panel; visual attack cues remain.
	pass


func _refresh_hud() -> void:
	pass


func _update_animation() -> void:
	if not is_instance_valid(_body_sprite):
		return
	var desired: StringName = &"idle"
	if _state == BossState.DEFEATED:
		desired = &"defeat"
	elif arena_rotating:
		desired = &"rotate_brace"
	elif _state == BossState.MAGNET_WARNING:
		desired = &"magnet"
	elif _state == BossState.STAGGERED:
		desired = &"stagger"
	elif _state == BossState.PHASE_TRANSITION:
		desired = &"deploy"
	elif _hurt_remaining > 0.0:
		desired = &"hurt"
	elif _state == BossState.SWING_WARNING:
		desired = &"swing" if phase == 1 or (phase == 4 and phase_four_mode == PhaseFourMode.DUEL) else &"fire"
	if _body_sprite.animation != desired:
		_body_sprite.play(desired)
	if is_instance_valid(_core_visual):
		_core_visual.texture = CORE_EXPOSED if _state == BossState.STAGGERED else CORE_ARMORED
		_core_visual.visible = phase >= 1


func _finish_defeat() -> void:
	if _defeated_emitted:
		return
	_defeated_emitted = true
	_state = BossState.DEFEATED
	_return_captured_ball()
	_set_player_ball_capture_lock(false)
	_cancel_arena_rotation()
	_cancel_owned_bolts()
	_set_reflectors_active(false)
	remove_from_group(&"damageable")
	remove_from_group(&"combat_enemy")
	remove_from_group(&"boss_enemy")
	_hint("PENDERGAST DERROTADO")
	_update_animation()
	GameAudio.play_ui(&"boss_phase")
	defeated.emit()
	await get_tree().create_timer(DEFEAT_CLEANUP_DELAY, true).timeout
	if is_instance_valid(self):
		queue_free()


func _on_bolt_finished(_reason: String, bolt: HostileRivet) -> void:
	_owned_bolts.erase(bolt)


func _cancel_owned_bolts() -> void:
	for bolt in _owned_bolts:
		if not is_instance_valid(bolt):
			continue
		bolt.request_stop_sweep()
		bolt.hide()
		bolt.call_deferred("cancel")
	_owned_bolts.clear()


func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var specs: Array[Dictionary] = [
		{"name": &"idle", "first": 0, "last": 3, "fps": 7.0, "loop": true},
		{"name": &"swing", "first": 4, "last": 9, "fps": 10.0, "loop": false},
		{"name": &"stagger", "first": 10, "last": 13, "fps": 8.0, "loop": true},
		{"name": &"deploy", "first": 14, "last": 17, "fps": 7.0, "loop": false},
		{"name": &"magnet", "first": 18, "last": 21, "fps": 7.0, "loop": false},
		{"name": &"fire", "first": 22, "last": 25, "fps": 10.0, "loop": false},
		{"name": &"rotate_brace", "first": 26, "last": 29, "fps": 7.0, "loop": false},
		{"name": &"hurt", "first": 30, "last": 32, "fps": 9.0, "loop": false},
		{"name": &"defeat", "first": 33, "last": 38, "fps": 7.0, "loop": false},
	]
	var animation_metadata: Dictionary = {}
	var metadata_text := FileAccess.get_file_as_string(ANIMATION_METADATA_PATH)
	var metadata: Variant = JSON.parse_string(metadata_text)
	if metadata is Dictionary:
		var animations_variant: Variant = metadata.get("animations", {})
		if animations_variant is Dictionary:
			animation_metadata = animations_variant
	for spec in specs:
		var animation: StringName = spec["name"]
		frames.add_animation(animation)
		frames.set_animation_loop(animation, bool(spec["loop"]))
		var fps: float = float(spec["fps"])
		frames.set_animation_speed(animation, fps)
		var animation_data: Dictionary = animation_metadata.get(String(animation), {})
		var frame_indices: Array = animation_data.get("frames", [int(spec["first"]), int(spec["last"])])
		var durations_ms: Array = animation_data.get("durations_ms", [])
		var first_frame: int = int(frame_indices[0]) if frame_indices.size() >= 2 else int(spec["first"])
		var last_frame: int = int(frame_indices[1]) if frame_indices.size() >= 2 else int(spec["last"])
		for frame_index in range(first_frame, last_frame + 1):
			var atlas_region := AtlasTexture.new()
			atlas_region.atlas = ATLAS
			atlas_region.region = Rect2((frame_index % 13) * 144.0, floori(float(frame_index) / 13.0) * 120.0, 144.0, 120.0)
			atlas_region.filter_clip = true
			var duration_index: int = frame_index - first_frame
			var frame_weight: float = 1.0
			if duration_index >= 0 and duration_index < durations_ms.size():
				frame_weight = maxf(float(durations_ms[duration_index]) / 1000.0 * fps, 0.001)
			frames.add_frame(animation, atlas_region, frame_weight)
	return frames


func _draw() -> void:
	if _state == BossState.SWING_WARNING \
		and (phase == 1 or (phase == 4 and phase_four_mode == PhaseFourMode.DUEL)) \
		and is_instance_valid(_player):
		var start := Vector2(-112.0, -118.0)
		var end := to_local(_player.global_position)
		var pulse := (sin(float(Time.get_ticks_msec()) * 0.016) + 1.0) * 0.5
		draw_line(start, end, Color(1.0, 0.39, 0.21, lerpf(0.35, 0.82, pulse)), 3.0, true)
	elif _state == BossState.SWING_WARNING and phase >= 2:
		var end := _attack_aim * WARNING_DRAW_REACH + Vector2(-108.0, -110.0)
		draw_line(Vector2(-108.0, -110.0), end, Color(1.0, 0.43, 0.2, 0.56), 3.0, true)
