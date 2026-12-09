class_name TrainingTarget
extends CharacterBody2D

## Alvo móvel de contenção que preserva o contrato técnico TrainingTarget.

signal defeated

enum AttackState { IDLE, WINDUP, ACTIVE, RECOVERY }
enum LocomotionState { GROUND, PREPARE, FLIGHT, FALLING, LANDING }

const JumpSolver = preload("res://scripts/enemy/tranca_lata_jump.gd")
const PursuitSolver = preload("res://scripts/enemy/tranca_lata_pursuit.gd")
const EliteModifiers = preload("res://scripts/enemy/elite_modifiers.gd")

const PLAYER_MASK: int = 2
const WORLD_MASK: int = 1
const PATROL_MASK: int = PLAYER_MASK | WORLD_MASK
const MAX_QUERY_RESULTS: int = 32
const CLAIMED_META := &"_target_claimed"
const PATROL_SPEED: float = 48.0
const PURSUIT_SPEED: float = 156.0
const PREFERRED_MELEE_DISTANCE: float = 96.0
const PURSUIT_STOP_PADDING: float = 8.0
const PATROL_PAUSE: float = 0.25
const MIN_PATROL_DISTANCE: float = 8.0
const MOVEMENT_EPSILON: float = 0.01
const JUMP_COOLDOWN: float = 1.75
const JUMP_PREPARE_TIME: float = 0.16
const JUMP_IMPULSE_TIME: float = 0.06
const JUMP_LANDING_TIME: float = 0.18
const JUMP_MAX_FLIGHT_TIME: float = 2.0
const JUMP_GRAVITY: float = 1400.0
const JUMP_MAX_SEGMENT: float = 8.0
const JUMP_SAFE_MARGIN: float = 0.08
const ELITE_MINIMUM_WINDUP_SECONDS: float = 0.45
const ELITE_MINIMUM_RECOVERY_SECONDS: float = 0.25
const PLAYER_ESCAPE_SPEED: float = 48.0
const PURSUIT_REPLAN_INTERVAL: float = 0.30
const MELEE_LEAD_TIME: float = 0.22
const MELEE_LEAD_LIMIT: float = 48.0

const PURSUIT_DIRECTION_DEADZONE: float = 5.0
const PURSUIT_EDGE_CLEARANCE: float = 96.0
const PURSUIT_STUCK_TIMEOUT: float = 0.65
const PURSUIT_EDGE_BLOCK_TIME: float = 1.5
const SHOCKWAVE_VISUAL_DURATION: float = 0.175
const SHOCKWAVE_RECOVERY_TAIL: float = 0.035

@export var display_name: String = "Tranca-Lata"
@export_range(1, 100, 1) var max_health: int = 6
@export_range(0.0, 1.0, 0.01) var flash_duration: float = 0.12
@export_range(16.0, 400.0, 1.0) var attack_radius: float = 140.0
@export var attack_center_offset: Vector2 = Vector2.ZERO
@export_range(0.05, 3.0, 0.01) var windup_duration: float = 0.65
@export_range(0.05, 1.0, 0.01) var active_window: float = 0.14
@export_range(1, 100, 1) var attack_damage: int = 1
@export_range(0.05, 5.0, 0.01) var recovery_duration: float = 1.4
@export_range(0.0, 0.5, 0.01) var recovery_fade_duration: float = 0.18

@export_group("Spawn")
## Posiciona o inimigo automaticamente em cima de uma plataforma da sala.
@export var spawn_on_platform: bool = true
## Distância mínima entre o inimigo e as bordas da plataforma.
@export var edge_margin: float = 16.0
@export var authored_support_enabled: bool = false
@export var fixed_support_path: NodePath = NodePath("")
@export var fallback_support_path: NodePath = NodePath("")

@onready var _body_sprite: AnimatedSprite2D = $Visuals/BodySprite
@onready var _health_fill: Polygon2D = $Visuals/HealthFill
@onready var _name_label: Label = $Visuals/NameLabel
@onready var _attack_visual: Node2D = $AttackAreaVisual
@onready var _attack_dust: Node2D = $TrancaLataDust

var health: int
var enemy_level: int = 1
var _level_base_captured: bool = false
var _base_max_health: int = 6
var _base_attack_damage: int = 1
var _base_recovery_duration: float = 1.4
var _flash_remaining: float = 0.0
var _attack_state: AttackState = AttackState.IDLE
var _state_remaining: float = 0.0
var _recovery_fade_remaining: float = 0.0
var _shockwave_tail_remaining: float = 0.0
var _locked_attack_center: Vector2 = Vector2.ZERO
var _locked_player: PhysicsBody2D
var _known_player: PhysicsBody2D
var _damaged_player_ids: Dictionary = {}
var _defeated_emitted: bool = false
var _area_shape: CircleShape2D
var _area_query: PhysicsShapeQueryParameters2D
var _line_of_sight_query: PhysicsRayQueryParameters2D
var _patrol_query_shape: RectangleShape2D
var _patrol_query: PhysicsShapeQueryParameters2D
var _placement_pending: bool = false
var _bound_support: SolidPlatform
var _patrol_enabled: bool = false
var _patrol_min_x: float = 0.0
var _patrol_max_x: float = 0.0
var _patrol_direction: int = 1
var _patrol_pause_remaining: float = 0.0
var _patrol_moving: bool = false
var _patrol_warning_emitted: bool = false
var _jump_helper: RefCounted
var _pursuit_helper: RefCounted
var _pursuit_player_support: SolidPlatform
var _pursuit_goal_support: SolidPlatform
var _pursuit_path: Array[SolidPlatform] = []
var _pursuit_replan_remaining: float = 0.0
var _pursuit_blocked_edges: Dictionary = {}
var _pursuit_stuck_remaining: float = 0.0
var _pursuit_detour_active: bool = false
var _pursuit_retry_launch_edge: String = ""
var _pursuit_retry_launch_candidates: Array[float] = []
var _pursuit_retry_launch_index: int = -1
var _locomotion_state: LocomotionState = LocomotionState.GROUND
var _jump_plan: Dictionary = {}
var _jump_cooldown_remaining: float = JUMP_COOLDOWN
var _jump_landing_remaining: float = 0.0
var _jump_elapsed: float = 0.0
var _jump_impulse_remaining: float = 0.0
var _jump_source: SolidPlatform
var _jump_source_top: float = 0.0
var _jump_facing_direction: int = 1
var _jump_escape_direction: int = 0
var _decisions_suspended: bool = false
var _elite_speed_multiplier: float = 1.0

func configure_level(level: int, level_config: EnemyLevelConfigResource) -> bool:
	if is_inside_tree() or level < 1 or level_config == null:
		return false
	if not _level_base_captured:
		_base_max_health = maxi(max_health, 1)
		_base_attack_damage = maxi(attack_damage, 0)
		_base_recovery_duration = maxf(recovery_duration, 0.05)
		_level_base_captured = true
	enemy_level = level
	max_health = level_config.health_for_level(_base_max_health, level)
	attack_damage = level_config.damage_for_level(_base_attack_damage, level)
	recovery_duration = maxf(
		_base_recovery_duration * level_config.cooldown_multiplier_for_level(level),
		0.05
	)
	return true

func set_elite_speed_multiplier(multiplier: float) -> void:
	_elite_speed_multiplier = clampf(multiplier, 1.0, 2.0)

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_mask = PATROL_MASK
	safe_margin = JUMP_SAFE_MARGIN
	health = maxi(max_health, 1)
	add_to_group("damageable")
	add_to_group("combat_enemy")
	_known_player = get_tree().get_first_node_in_group("player") as PhysicsBody2D
	_name_label.text = display_name
	if not _parent_room_allows_enemy_activation():
		process_mode = Node.PROCESS_MODE_DISABLED
		return

	_configure_physics_queries()
	_jump_helper = JumpSolver.new()
	_jump_helper.call("configure", self, _get_collision_rect())
	_pursuit_helper = PursuitSolver.new()
	_set_attack_visual(&"hidden", 0.0)
	_update_visuals()
	if authored_support_enabled:
		var room := get_parent()
		var binding: Variant = {}
		if room != null and room.has_method("get_prepared_authored_target_binding"):
			binding = room.call("get_prepared_authored_target_binding", self)
		var prepared_position_value: Variant = null
		if typeof(binding) == TYPE_DICTIONARY:
			prepared_position_value = binding.get("position")
		if typeof(prepared_position_value) == TYPE_VECTOR2:
			_placement_pending = true
			var prepared_position: Vector2 = prepared_position_value
			position = prepared_position
			var prepared_support := binding.get("support") as SolidPlatform
			_bind_patrol_support(
				prepared_support,
				float(binding.get("patrol_min_x", global_position.x)),
				float(binding.get("patrol_max_x", global_position.x)),
				bool(binding.get("patrol_enabled", false))
			)
			_placement_pending = false
		else:
			_bind_patrol_support(null, global_position.x, global_position.x, false)
	elif spawn_on_platform:
		# O movimento e a aquisição de combate ficam bloqueados até posição e suporte estarem prontos.
		_placement_pending = true
		_place_on_platform.call_deferred()
	else:
		_warn_patrol_once("nenhum suporte foi vinculado; o alvo permanecerá estacionário")

func _parent_room_allows_enemy_activation() -> bool:
	var room := get_parent()
	if room == null or not room.has_method("is_authored_layout_valid"):
		return true
	return bool(room.call("is_authored_layout_valid"))

func take_damage(amount: int, _source: Node = null) -> bool:
	if _defeated_emitted or health <= 0 or amount <= 0:
		return false
	if EliteModifiers.absorb_first_hit(self):
		return true

	health = maxi(health - amount, 0)
	_flash_remaining = maxf(flash_duration, 0.0)
	_update_visuals()
	if health == 0:
		_defeated_emitted = true
		_cancel_attack()
		defeated.emit()
		queue_free()
	return true

func _physics_process(delta: float) -> void:
	_update_hit_flash(delta)
	if _defeated_emitted:
		return
	if _placement_pending:
		_stop_patrol()
		return

	var scene_active := _is_inside_current_scene()
	var live_player: PhysicsBody2D = _refresh_live_player()
	var player_active := scene_active and live_player != null
	var physics_step := maxf(delta, 0.0)
	_decay_pursuit_blocks(physics_step)
	if not player_active:
		_cancel_attack()
	if _locomotion_state == LocomotionState.FLIGHT or _locomotion_state == LocomotionState.FALLING:
		_decisions_suspended = not scene_active
		_advance_airborne(physics_step * _elite_speed_multiplier)
		_sync_shockwave_progress()
		return
	if not scene_active:
		_decisions_suspended = true
		if _locomotion_state == LocomotionState.PREPARE:
			_abort_jump_prepare()
		_clear_pursuit_state()
		_stop_patrol()
		_sync_shockwave_progress()
		return
	_decisions_suspended = not scene_active
	if _attack_state != AttackState.IDLE and not _is_alive_player(_locked_player):
		_cancel_attack()
	if _locomotion_state == LocomotionState.LANDING:
		_jump_landing_remaining = maxf(
			_jump_landing_remaining - physics_step * _elite_speed_multiplier, 0.0
		)
		velocity = Vector2.ZERO
		_patrol_moving = false
		if _jump_landing_remaining <= 0.0:
			_locomotion_state = LocomotionState.GROUND
		_update_visuals()
		_sync_shockwave_progress()
		return
	if _locomotion_state == LocomotionState.PREPARE:
		_update_jump_prepare(physics_step)
		_sync_shockwave_progress()
		return
	if not _ground_support_is_current():
		_cancel_attack()
		_start_unplanned_fall()
		_advance_airborne(physics_step * _elite_speed_multiplier)
		_sync_shockwave_progress()
		return
	if _attack_state == AttackState.IDLE:
		var previous_cooldown := _jump_cooldown_remaining
		_jump_cooldown_remaining = maxf(
			_jump_cooldown_remaining - physics_step * _elite_speed_multiplier, 0.0
		)
		if previous_cooldown > 0.0 and _jump_cooldown_remaining <= 0.0:
			_pursuit_replan_remaining = 0.0
	match _attack_state:
		AttackState.IDLE:
			var detected_player := _find_melee_engagement_player(global_position + attack_center_offset)
			if detected_player != null:
				_known_player = detected_player
				_begin_windup(detected_player)
				return
			if live_player != null:
				_pursue_player(live_player, physics_step)
			elif not _patrol_preconditions_hold():
				_stop_patrol()
			else:
				_advance_patrol(physics_step)
			if live_player == null and _attack_state == AttackState.IDLE and _jump_cooldown_remaining <= 0.0:
				_try_begin_jump()
		AttackState.WINDUP:
			_update_windup(physics_step)
		AttackState.ACTIVE:
			_update_active(physics_step)
		AttackState.RECOVERY:
			_update_recovery(physics_step)
	_sync_shockwave_progress()

func _refresh_live_player() -> PhysicsBody2D:
	var previous_player := _known_player
	if is_instance_valid(_known_player) and _is_alive_player(_known_player):
		return _known_player
	_known_player = null
	for node in get_tree().get_nodes_in_group("player"):
		var candidate := node as PhysicsBody2D
		if candidate == null or candidate.get_parent() != get_parent():
			continue
		if _is_alive_player(candidate):
			_known_player = candidate
			break
	if previous_player != _known_player or _known_player == null:
		_clear_pursuit_state()
	return _known_player

func _clear_pursuit_state() -> void:
	_pursuit_player_support = null
	_pursuit_goal_support = null
	_pursuit_path.clear()
	_pursuit_replan_remaining = 0.0
	_pursuit_blocked_edges.clear()
	_pursuit_stuck_remaining = 0.0
	_pursuit_detour_active = false
	_clear_pursuit_launch_retry()

func _clear_pursuit_route() -> void:
	_pursuit_goal_support = null
	_pursuit_path.clear()
	_pursuit_replan_remaining = 0.0
	_pursuit_stuck_remaining = 0.0
	_pursuit_detour_active = false
	_clear_pursuit_launch_retry()

func _clear_pursuit_launch_retry() -> void:
	_pursuit_retry_launch_edge = ""
	_pursuit_retry_launch_candidates.clear()
	_pursuit_retry_launch_index = -1

func _decay_pursuit_blocks(delta: float) -> void:
	for edge in _pursuit_blocked_edges.keys():
		var remaining := maxf(float(_pursuit_blocked_edges[edge]) - delta, 0.0)
		if remaining <= 0.0:
			_pursuit_blocked_edges.erase(edge)
		else:
			_pursuit_blocked_edges[edge] = remaining

func _collect_pursuit_supports() -> Array[SolidPlatform]:
	var supports: Array[SolidPlatform] = []
	for node in get_tree().get_nodes_in_group("solid_platform"):
		var support := node as SolidPlatform
		if support == null or support.get_parent() != get_parent() or not _is_valid_landing_support(support):
			continue
		supports.append(support)
	return supports

func _pursue_player(player: PhysicsBody2D, delta: float) -> void:
	if not _ground_support_is_current():
		_stop_patrol()
		return
	var supports: Array[SolidPlatform] = _collect_pursuit_supports()
	if _jump_helper == null or _pursuit_helper == null:
		_pursue_fallback(player, delta, supports)
		return
	var selected_support: SolidPlatform = _pursuit_helper.call(
		"choose_player_support",
		player,
		supports,
		_jump_helper,
		_pursuit_player_support
	)
	if selected_support != _pursuit_player_support:
		_clear_pursuit_launch_retry()
		_pursuit_player_support = selected_support
		_pursuit_path.clear()
		_pursuit_goal_support = selected_support
		_pursuit_replan_remaining = 0.0
		_pursuit_stuck_remaining = 0.0
		_pursuit_detour_active = false
	_pursuit_replan_remaining = maxf(_pursuit_replan_remaining - delta, 0.0)
	if selected_support == null:
		_clear_pursuit_launch_retry()
		_pursuit_goal_support = null
		_pursuit_path.clear()
		_pursuit_detour_active = false
		_pursue_fallback(player, delta, supports)
		return
	if selected_support == _bound_support and not _pursuit_detour_active:
		_clear_pursuit_launch_retry()
		_pursuit_goal_support = selected_support
		_pursuit_path.clear()
		_pursue_on_current_support(player, delta, supports)
		return
	if selected_support != _pursuit_goal_support:
		_clear_pursuit_launch_retry()
		_pursuit_goal_support = selected_support
		_pursuit_path.clear()
		_pursuit_replan_remaining = 0.0
		_pursuit_detour_active = false
	if selected_support == _bound_support and _pursuit_detour_active:
		if not _pursuit_path.is_empty() and _pursuit_path[0] != _bound_support:
			_pursuit_path.clear()
		if _pursuit_path.size() < 2:
			if _pursuit_replan_remaining <= 0.0 \
				and not _try_begin_pursuit_detour(selected_support, player, supports):
				_pursuit_detour_active = false
				_pursuit_path.clear()
				_pursuit_goal_support = selected_support
				_pursue_fallback(player, delta, supports)
				return
		if _pursuit_path.size() < 2:
			_pursuit_detour_active = false
			_pursuit_goal_support = selected_support
			_pursue_fallback(player, delta, supports)
			return
		_pursue_via_route(player, delta, supports)
		return
	if _pursuit_path.size() < 2 or _pursuit_path[0] != _bound_support:
		if _pursuit_replan_remaining <= 0.0:
			var route: Array[SolidPlatform] = _pursuit_helper.call(
				"find_path",
				_bound_support,
				selected_support,
				supports,
				_jump_helper,
				_pursuit_blocked_edges
			)
			if route.size() >= 2:
				_clear_pursuit_launch_retry()
				_pursuit_path = route
			else:
				_pursuit_path.clear()
				_pursuit_detour_active = false
				_pursuit_replan_remaining = PURSUIT_REPLAN_INTERVAL
	if _pursuit_path.size() < 2:
		_pursuit_detour_active = false
		_pursue_fallback(player, delta, supports)
		return
	_pursue_via_route(player, delta, supports)

func _pursue_fallback(
	player: PhysicsBody2D,
	delta: float,
	supports: Array[SolidPlatform]
) -> void:
	if not _is_alive_player(player) or not _ground_support_is_current():
		_stop_patrol()
		return
	_clear_pursuit_launch_retry()
	_pursuit_path.clear()
	_pursuit_detour_active = false
	_pursue_on_current_support(player, delta, supports, false)

func _pursue_on_current_support(
	player: PhysicsBody2D,
	delta: float,
	supports: Array[SolidPlatform],
	allow_detour: bool = true
) -> void:
	var player_center := _get_player_collider_center(player)
	var attack_center := global_position + attack_center_offset
	var delta_x := player_center.x - attack_center.x
	var delta_y := player_center.y - attack_center.y
	if absf(delta_x) > PURSUIT_DIRECTION_DEADZONE:
		_patrol_direction = 1 if delta_x > 0.0 else -1
	var preferred_distance := minf(PREFERRED_MELEE_DISTANCE, _effective_attack_radius())
	var preferred_horizontal_reach := sqrt(maxf(
		preferred_distance * preferred_distance - delta_y * delta_y,
		0.0
	))
	var desired_x := global_position.x
	var clear_shot := _has_clear_line_of_sight(player, attack_center)
	var center_distance := attack_center.distance_to(player_center)
	var needs_horizontal_approach := center_distance > preferred_distance \
		or _player_is_retreating_out_of_reach(player, attack_center) \
		or (not clear_shot and absf(delta_x) > PURSUIT_DIRECTION_DEADZONE)
	if needs_horizontal_approach:
		var direction := signf(delta_x)
		if absf(delta_x) <= PURSUIT_DIRECTION_DEADZONE or is_zero_approx(direction):
			direction = float(_patrol_direction)
		var stop_reach := maxf(preferred_horizontal_reach - PURSUIT_STOP_PADDING, 0.0) if clear_shot else 0.0
		var lead := 0.0
		if player is CharacterBody2D:
			lead = clampf((player as CharacterBody2D).velocity.x * MELEE_LEAD_TIME, -MELEE_LEAD_LIMIT, MELEE_LEAD_LIMIT)
		desired_x = player_center.x + lead - direction * stop_reach - attack_center_offset.x
	var moved_x := _move_toward_pursuit_x(desired_x, delta, _bound_support)
	if absf(moved_x) >= 0.1:
		_pursuit_stuck_remaining = 0.0
	elif needs_horizontal_approach:
		_pursuit_stuck_remaining += delta
	else:
		_pursuit_stuck_remaining = 0.0
	if _pursuit_stuck_remaining >= PURSUIT_STUCK_TIMEOUT \
		and _pursuit_replan_remaining <= 0.0:
		var stalled_player := _find_melee_engagement_player(global_position + attack_center_offset, true)
		if stalled_player != null:
			_known_player = stalled_player
			_begin_windup(stalled_player)
			return
		if allow_detour:
			_try_begin_pursuit_detour(_bound_support, player, supports)
		else:
			_pursuit_replan_remaining = PURSUIT_REPLAN_INTERVAL
	if _attack_state == AttackState.IDLE:
		_update_visuals()

func _try_begin_pursuit_detour(
	goal_support: SolidPlatform,
	player: PhysicsBody2D,
	supports: Array[SolidPlatform]
) -> bool:
	var toward_player := signf(_get_player_collider_center(player).x - global_position.x)
	if is_zero_approx(toward_player):
		toward_player = float(_patrol_direction)
	var best_score: float = INF
	var best_route: Array[SolidPlatform] = []
	for candidate in supports:
		if candidate == _bound_support or candidate == goal_support or candidate.name == &"Floor":
			continue
		if not bool(_jump_helper.call("can_reach_support", candidate, goal_support)):
			continue
		var data := _get_support_rect(candidate)
		if not bool(data.get("valid", false)):
			continue
		var rect: Rect2 = data.get("rect", Rect2())
		var progress := (rect.get_center().x - global_position.x) * toward_player
		if progress <= 16.0:
			continue
		var approach: Array[SolidPlatform] = _pursuit_helper.call(
			"find_path",
			_bound_support,
			candidate,
			supports,
			_jump_helper,
			_pursuit_blocked_edges
		)
		if approach.size() < 2:
			continue
		var score := absf(_get_player_collider_center(player).x - rect.get_center().x) + float(approach.size()) * 80.0
		if score < best_score:
			best_score = score
			approach.append(goal_support)
			best_route = approach
	if best_route.is_empty():
		_pursuit_replan_remaining = PURSUIT_REPLAN_INTERVAL
		return false
	_pursuit_path = best_route
	_pursuit_goal_support = goal_support
	_pursuit_detour_active = true
	_pursuit_stuck_remaining = 0.0
	_pursuit_replan_remaining = 0.0
	return true

func _pursue_via_route(
	player: PhysicsBody2D,
	delta: float,
	_supports: Array[SolidPlatform]
) -> void:
	var source := _bound_support
	var destination := _pursuit_path[1]
	if source == null or destination == null or not is_instance_valid(destination):
		_clear_pursuit_launch_retry()
		_pursuit_path.clear()
		_pursuit_detour_active = false
		_pursuit_replan_remaining = 0.0
		_stop_patrol()
		return
	var target_x := _get_player_collider_center(player).x
	if _pursuit_path.size() > 2:
		var next_rect: Rect2 = _jump_helper.call("support_rect", _pursuit_path[2])
		target_x = next_rect.get_center().x
	var launch_x := _pursuit_launch_x(source, destination, target_x)
	var moved_x := _move_toward_pursuit_x(launch_x, delta, source)
	var launch_distance := absf(global_position.x - launch_x)
	if launch_distance > 2.0:
		if absf(moved_x) >= 0.1:
			_pursuit_stuck_remaining = 0.0
		else:
			_pursuit_stuck_remaining += delta
		if _pursuit_stuck_remaining >= PURSUIT_STUCK_TIMEOUT:
			var blocked_edge: String = _pursuit_helper.call("edge_key", source, destination)
			if _try_alternate_pursuit_launch(source, destination, target_x, launch_x):
				return
			_clear_pursuit_launch_retry()
			_pursuit_blocked_edges[blocked_edge] = PURSUIT_EDGE_BLOCK_TIME
			_pursuit_path.clear()
			_pursuit_detour_active = false
			_pursuit_replan_remaining = 0.0
			_pursuit_stuck_remaining = 0.0
			_stop_patrol()
		return
	_pursuit_stuck_remaining = 0.0
	if _jump_cooldown_remaining > 0.0:
		return
	if _pursuit_replan_remaining > 0.0:
		return
	var landing_target_x := _get_player_collider_center(player).x
	if _pursuit_path.size() > 2:
		var landing_next_rect: Rect2 = _jump_helper.call("support_rect", _pursuit_path[2])
		landing_target_x = landing_next_rect.get_center().x
	var plan: Dictionary = _jump_helper.call("plan_jump_to", source, destination, landing_target_x)
	_pursuit_replan_remaining = PURSUIT_REPLAN_INTERVAL
	if plan.is_empty():
		var edge: String = _pursuit_helper.call("edge_key", source, destination)
		if _try_alternate_pursuit_launch(source, destination, landing_target_x, launch_x):
			return
		_clear_pursuit_launch_retry()
		_pursuit_blocked_edges[edge] = PURSUIT_EDGE_BLOCK_TIME
		_pursuit_path.clear()
		_pursuit_detour_active = false
		_pursuit_replan_remaining = 0.0
		_stop_patrol()
		return
	_clear_pursuit_launch_retry()
	_start_jump_prepare(plan)

func _try_alternate_pursuit_launch(
	source: SolidPlatform,
	destination: SolidPlatform,
	landing_target_x: float,
	current_launch_x: float
) -> bool:
	if _jump_helper == null or _pursuit_helper == null:
		return false
	if source == null or destination == null or not is_instance_valid(source) or not is_instance_valid(destination):
		return false
	var edge: String = _pursuit_helper.call("edge_key", source, destination)
	if _pursuit_retry_launch_edge == edge:
		_pursuit_retry_launch_index += 1
		if _pursuit_retry_launch_index >= _pursuit_retry_launch_candidates.size():
			return false
		_pursuit_stuck_remaining = 0.0
		return true

	var source_rect: Rect2 = _jump_helper.call("support_rect", source)
	var destination_rect: Rect2 = _jump_helper.call("support_rect", destination)
	var bounds := _pursuit_bounds_for_support(source)
	var raw_candidates: Array[float] = []
	if destination_rect.position.y > source_rect.position.y + 1.0:
		# Keep the existing single opposite-edge retry for descents.
		var alternate_x := bounds.x if absf(current_launch_x - bounds.y) <= 2.0 else bounds.y
		raw_candidates.append(alternate_x)
	else:
		# Source extremes can lead into a room wall. Try nearby positions and
		# actual destination standoffs, with the current physical position first.
		var current_x := global_position.x
		raw_candidates.append(current_x)
		var toward_destination := signf(destination_rect.get_center().x - current_x)
		if is_zero_approx(toward_destination):
			toward_destination = float(_patrol_direction)
		for offset in [16.0, 32.0]:
			raw_candidates.append(current_x + toward_destination * float(offset))
			raw_candidates.append(current_x - toward_destination * float(offset))
		var body := _get_collision_rect()
		var left_standoff := destination_rect.position.x - body.end.x - PURSUIT_EDGE_CLEARANCE
		var right_standoff := destination_rect.end.x - body.position.x + PURSUIT_EDGE_CLEARANCE
		if absf(current_x - left_standoff) <= absf(current_x - right_standoff):
			raw_candidates.append(left_standoff)
			raw_candidates.append(right_standoff)
		else:
			raw_candidates.append(right_standoff)
			raw_candidates.append(left_standoff)

	var checked_candidates: Array[float] = []
	var validated_candidates: Array[float] = []
	for candidate_x in raw_candidates:
		if candidate_x < bounds.x - 0.01 or candidate_x > bounds.y + 0.01:
			continue
		if absf(candidate_x - current_launch_x) <= 2.0:
			continue
		var unique := true
		for existing_x in checked_candidates:
			if absf(candidate_x - existing_x) <= 2.0:
				unique = false
				break
		if not unique:
			continue
		checked_candidates.append(candidate_x)
		var alternate_plan: Dictionary = _jump_helper.call(
			"plan_jump_to_from",
			source,
			destination,
			landing_target_x,
			candidate_x
		)
		if not alternate_plan.is_empty():
			validated_candidates.append(candidate_x)
	if validated_candidates.is_empty():
		return false
	_pursuit_retry_launch_edge = edge
	_pursuit_retry_launch_candidates = validated_candidates
	_pursuit_retry_launch_index = 0
	_pursuit_stuck_remaining = 0.0
	return true

func _pursuit_launch_x(source: SolidPlatform, destination: SolidPlatform, target_x: float) -> float:
	var edge: String = _pursuit_helper.call("edge_key", source, destination)
	if _pursuit_retry_launch_edge == edge:
		if _pursuit_retry_launch_index >= 0 \
			and _pursuit_retry_launch_index < _pursuit_retry_launch_candidates.size():
			return _pursuit_retry_launch_candidates[_pursuit_retry_launch_index]
		_clear_pursuit_launch_retry()
	if not _pursuit_retry_launch_edge.is_empty():
		_clear_pursuit_launch_retry()
	var source_data := _get_support_rect(source)
	var destination_data := _get_support_rect(destination)
	if not bool(source_data.get("valid", false)) or not bool(destination_data.get("valid", false)):
		return global_position.x
	var source_rect: Rect2 = source_data.get("rect", Rect2())
	var destination_rect: Rect2 = destination_data.get("rect", Rect2())
	var bounds := _pursuit_bounds_for_support(source)
	if destination.name == &"Floor":
		var direction := signf(target_x - source_rect.get_center().x)
		if is_zero_approx(direction):
			var left_distance := absf(global_position.x - bounds.x) + absf(target_x - source_rect.position.x)
			var right_distance := absf(global_position.x - bounds.y) + absf(target_x - source_rect.end.x)
			direction = -1.0 if left_distance <= right_distance else 1.0
		return bounds.y if direction > 0.0 else bounds.x
	if destination_rect.position.y < source_rect.position.y - 1.0:
		var body := _get_collision_rect()
		var left_standoff := destination_rect.position.x - body.end.x - PURSUIT_EDGE_CLEARANCE
		var right_standoff := destination_rect.end.x - body.position.x + PURSUIT_EDGE_CLEARANCE
		var left_valid := left_standoff >= bounds.x and left_standoff <= bounds.y
		var right_valid := right_standoff >= bounds.x and right_standoff <= bounds.y
		if left_valid and right_valid:
			var left_distance := absf(global_position.x - left_standoff)
			var right_distance := absf(global_position.x - right_standoff)
			if absf(left_distance - right_distance) > 1.0:
				return left_standoff if left_distance < right_distance else right_standoff
			var toward_goal := signf(target_x - global_position.x)
			if is_zero_approx(toward_goal):
				toward_goal = signf(target_x - destination_rect.get_center().x)
			if is_zero_approx(toward_goal):
				toward_goal = float(_patrol_direction)
			return right_standoff if toward_goal > 0.0 else left_standoff
		if left_valid:
			return left_standoff
		if right_valid:
			return right_standoff
	var direction := signf(destination_rect.get_center().x - global_position.x)
	if is_zero_approx(direction):
		direction = signf(target_x - global_position.x)
	if is_zero_approx(direction):
		direction = float(_patrol_direction)
	return bounds.y if direction > 0.0 else bounds.x

func _pursuit_bounds_for_support(support: SolidPlatform) -> Vector2:
	var data := _get_support_rect(support)
	if not bool(data.get("valid", false)):
		return Vector2(global_position.x, global_position.x)
	var rect: Rect2 = data.get("rect", Rect2())
	var body := _get_collision_rect()
	var minimum_x := rect.position.x + edge_margin - body.position.x
	var maximum_x := rect.end.x - edge_margin - body.end.x
	if maximum_x < minimum_x:
		return Vector2(global_position.x, global_position.x)
	return Vector2(minimum_x, maximum_x)

func _move_toward_pursuit_x(target_x: float, delta: float, support: SolidPlatform) -> float:
	velocity = Vector2.ZERO
	_patrol_moving = false
	if delta <= 0.0 or not is_instance_valid(support):
		return 0.0
	var bounds := _pursuit_bounds_for_support(support)
	var destination_x := clampf(target_x, bounds.x, bounds.y)
	var dx := destination_x - global_position.x
	if absf(dx) <= MOVEMENT_EPSILON:
		_update_visuals()
		return 0.0
	var direction := signf(dx)
	if absf(dx) > PURSUIT_DIRECTION_DEADZONE:
		_patrol_direction = int(direction)
	var requested_dx := direction * minf(absf(dx), PURSUIT_SPEED * _elite_speed_multiplier * delta)
	var collision: KinematicCollision2D = move_and_collide(Vector2(requested_dx, 0.0), true, 0.0)
	var safe_dx := requested_dx
	if collision != null:
		safe_dx = collision.get_travel().x
	if signf(safe_dx) != signf(requested_dx):
		safe_dx = 0.0
	safe_dx = signf(requested_dx) * minf(absf(safe_dx), absf(requested_dx))
	if absf(safe_dx) >= MOVEMENT_EPSILON:
		global_position.x += safe_dx
		_patrol_moving = true
		velocity.x = safe_dx / delta
	_update_visuals()
	return safe_dx
func _sync_shockwave_progress() -> void:
	if not is_instance_valid(_attack_visual) or not _attack_visual.has_method("set_shockwave_progress"):
		return
	var progress := 0.0
	if _attack_state == AttackState.ACTIVE:
		var active_progress := 1.0 - _state_remaining / maxf(active_window, 0.05)
		progress = active_progress * (SHOCKWAVE_VISUAL_DURATION - SHOCKWAVE_RECOVERY_TAIL) \
			/ SHOCKWAVE_VISUAL_DURATION
	elif _attack_state == AttackState.RECOVERY:
		var tail_elapsed := clampf(
			SHOCKWAVE_RECOVERY_TAIL - _shockwave_tail_remaining,
			0.0,
			SHOCKWAVE_RECOVERY_TAIL
		)
		progress = (SHOCKWAVE_VISUAL_DURATION - SHOCKWAVE_RECOVERY_TAIL + tail_elapsed) \
			/ SHOCKWAVE_VISUAL_DURATION
	_attack_visual.call("set_shockwave_progress", clampf(progress, 0.0, 1.0))

func _ground_support_is_current() -> bool:
	return _bound_support != null and is_instance_valid(_bound_support) \
		and _is_valid_landing_support(_bound_support) and _support_feet_match(_bound_support)

func _support_feet_match(support: SolidPlatform) -> bool:
	var support_data := _get_support_rect(support)
	if not bool(support_data.get("valid", false)):
		return false
	var rect: Rect2 = support_data.get("rect", Rect2())
	return absf(global_position.y + _get_collision_rect().end.y - rect.position.y) <= 1.0

func _try_begin_jump() -> void:
	_jump_cooldown_remaining = JUMP_COOLDOWN
	if _jump_helper == null or not _ground_support_is_current() or _attack_state != AttackState.IDLE:
		return
	var plan: Dictionary = _jump_helper.call("plan_jump", _bound_support, _patrol_direction)
	if plan.is_empty():
		return
	_start_jump_prepare(plan)
func _start_jump_prepare(plan: Dictionary) -> void:
	if plan.is_empty() or _attack_state != AttackState.IDLE or not _ground_support_is_current():
		return
	_jump_plan = plan
	_jump_cooldown_remaining = JUMP_COOLDOWN
	_jump_facing_direction = 1 if float(_jump_plan["landing_x"]) >= global_position.x else -1
	_locomotion_state = LocomotionState.PREPARE
	_state_remaining = JUMP_PREPARE_TIME
	_patrol_moving = false
	velocity = Vector2.ZERO
	_update_visuals()
func _update_jump_prepare(delta: float) -> void:
	var detected_player := _find_melee_engagement_player(global_position + attack_center_offset)
	if detected_player != null:
		_abort_jump_prepare()
		_known_player = detected_player
		_begin_windup(detected_player)
		return
	if not _ground_support_is_current():
		_abort_jump_prepare()
		return
	_state_remaining = maxf(_state_remaining - delta, 0.0)
	if _state_remaining > 0.0:
		_update_visuals()
		return
	detected_player = _find_melee_engagement_player(global_position + attack_center_offset)
	if detected_player != null:
		_abort_jump_prepare()
		_known_player = detected_player
		_begin_windup(detected_player)
		return
	var refreshed: Dictionary = _jump_helper.call("revalidate_plan", _jump_plan, _bound_support)
	if refreshed.is_empty():
		_abort_jump_prepare()
		return
	_jump_plan = refreshed
	_jump_source = _bound_support
	var source_data := _get_support_rect(_jump_source)
	var source_rect: Rect2 = source_data.get("rect", Rect2())
	_jump_source_top = source_rect.position.y
	_jump_facing_direction = 1 if float(_jump_plan["landing_x"]) >= global_position.x else -1
	_patrol_direction = _jump_facing_direction
	_jump_escape_direction = 0
	_jump_elapsed = 0.0
	_jump_impulse_remaining = JUMP_IMPULSE_TIME
	velocity = _jump_plan["launch_velocity"]
	_locomotion_state = LocomotionState.FLIGHT
	_update_visuals()

func _abort_jump_prepare() -> void:
	_jump_plan.clear()
	_state_remaining = 0.0
	_jump_facing_direction = _patrol_direction
	_jump_cooldown_remaining = JUMP_COOLDOWN
	_locomotion_state = LocomotionState.GROUND
	velocity = Vector2.ZERO
	_patrol_moving = false
	_update_visuals()
func _start_unplanned_fall() -> void:
	if _bound_support != null and is_instance_valid(_bound_support):
		remove_collision_exception_with(_bound_support)
	_bound_support = null
	_patrol_enabled = false
	_patrol_moving = false
	_jump_plan.clear()
	_jump_source = null
	_jump_elapsed = 0.0
	_jump_escape_direction = 0
	velocity = Vector2.ZERO
	_locomotion_state = LocomotionState.FALLING

func _advance_airborne(delta: float) -> void:
	if delta <= 0.0:
		return
	_release_jump_source_if_clear()
	if _jump_elapsed >= JUMP_MAX_FLIGHT_TIME:
		if _jump_escape_direction != 0 and not _decisions_suspended and _recover_airborne_support():
			return
		velocity.x = 0.0
	var remaining := delta
	while remaining > 0.00001:
		var final_velocity := velocity + Vector2(0.0, JUMP_GRAVITY * remaining)
		var max_speed := maxf(velocity.length(), final_velocity.length())
		var step_time := minf(remaining, JUMP_MAX_SEGMENT / maxf(max_speed, 1.0))
		# End the source-support exception at the same analytic clearance used by route casts.
		if _locomotion_state == LocomotionState.FLIGHT and is_instance_valid(_jump_source) and velocity.y < 0.0:
			var feet_y := global_position.y + _get_collision_rect().end.y
			var clearance := feet_y - (_jump_source_top - JumpSolver.EXIT_CLEARANCE)
			var discriminant := velocity.y * velocity.y - 2.0 * JUMP_GRAVITY * clearance
			if clearance > 0.0 and discriminant >= 0.0:
				var clear_time := (-velocity.y - sqrt(discriminant)) / JUMP_GRAVITY
				if clear_time > 0.000001:
					step_time = minf(step_time, clear_time)
		var motion := velocity * step_time + Vector2(0.0, 0.5 * JUMP_GRAVITY * step_time * step_time)
		while motion.length() > JUMP_MAX_SEGMENT + 0.0001:
			step_time *= 0.5
			motion = velocity * step_time + Vector2(0.0, 0.5 * JUMP_GRAVITY * step_time * step_time)
		var collision := move_and_collide(motion, false, JUMP_SAFE_MARGIN)
		if collision == null:
			# The executed displacement and velocity now use the same substep duration.
			velocity += Vector2(0.0, JUMP_GRAVITY * step_time)
			remaining -= step_time
			_jump_elapsed += step_time
			if _jump_impulse_remaining > 0.0:
				_jump_impulse_remaining = maxf(_jump_impulse_remaining - step_time, 0.0)
		else:
			var impact_ratio := 1.0
			if motion.length_squared() > 0.000001:
				impact_ratio = clampf(collision.get_travel().length() / motion.length(), 0.0, 1.0)
			var impact_time := maxf(step_time * impact_ratio, minf(step_time, 0.0001))
			impact_time = minf(impact_time, step_time)
			velocity += Vector2(0.0, JUMP_GRAVITY * impact_time)
			var normal := collision.get_normal()
			var into_surface := velocity.dot(normal)
			if into_surface < 0.0:
				velocity -= normal * into_surface
			if normal.dot(Vector2.UP) >= 0.7:
				var collider := collision.get_collider()
				var landing_support := collider as SolidPlatform
				var hit_player := _is_player_collider(collider)
				if landing_support == null and not hit_player:
					landing_support = _find_support_at_feet()
				if _try_bind_landing(landing_support):
					return
				if _jump_elapsed >= JUMP_MAX_FLIGHT_TIME:
					_jump_escape_direction = _jump_facing_direction
					velocity = Vector2.ZERO
					_update_visuals()
					return
				if hit_player:
					_begin_player_top_escape(collider as PhysicsBody2D)
				else:
					var inward := _direction_to_landing_interior(landing_support)
					if inward != 0:
						_jump_escape_direction = inward
					elif _jump_escape_direction == 0:
						_jump_escape_direction = signi(velocity.x) if absf(velocity.x) > 1.0 else _jump_facing_direction
					velocity.x = float(_jump_escape_direction) * PLAYER_ESCAPE_SPEED
					velocity.y = 0.0
				# A diagonal retry at TOI zero can pin against a body top. Move sideways physically for
				# the rest of this tick, counting each part of the tick exactly once.
				_jump_elapsed += impact_time
				if _jump_impulse_remaining > 0.0:
					_jump_impulse_remaining = maxf(_jump_impulse_remaining - impact_time, 0.0)
				_advance_escape_tangent(maxf(remaining - impact_time, 0.0))
				_update_visuals()
				return
			if _jump_elapsed < JUMP_MAX_FLIGHT_TIME and _jump_escape_direction != 0 and absf(normal.x) >= 0.7:
				_jump_escape_direction *= -1
				velocity.x = float(_jump_escape_direction) * PLAYER_ESCAPE_SPEED
			remaining -= impact_time
			_jump_elapsed += impact_time
			if _jump_impulse_remaining > 0.0:
				_jump_impulse_remaining = maxf(_jump_impulse_remaining - impact_time, 0.0)
		if _jump_elapsed >= JUMP_MAX_FLIGHT_TIME:
			velocity.x = 0.0
		_release_jump_source_if_clear()
		_update_visuals()

func _advance_escape_tangent(delta: float) -> void:
	var remaining := maxf(delta, 0.0)
	if remaining <= 0.0:
		return
	if _jump_escape_direction == 0:
		_jump_escape_direction = signi(velocity.x) if absf(velocity.x) > 1.0 else _jump_facing_direction
	velocity.x = float(_jump_escape_direction) * PLAYER_ESCAPE_SPEED
	velocity.y = 0.0
	while remaining > 0.00001:
		var step_time := minf(remaining, JUMP_MAX_SEGMENT / PLAYER_ESCAPE_SPEED)
		var tangent_motion := Vector2(velocity.x * step_time, 0.0)
		var collision := move_and_collide(tangent_motion, false, JUMP_SAFE_MARGIN)
		if collision != null and Vector2(velocity.x, 0.0).dot(collision.get_normal()) < -0.0001:
			_jump_escape_direction *= -1
			velocity.x = float(_jump_escape_direction) * PLAYER_ESCAPE_SPEED
		remaining -= step_time
		_jump_elapsed += step_time
		if _jump_impulse_remaining > 0.0:
			_jump_impulse_remaining = maxf(_jump_impulse_remaining - step_time, 0.0)
		if _jump_elapsed >= JUMP_MAX_FLIGHT_TIME:
			velocity.x = 0.0
		_release_jump_source_if_clear()
	_update_visuals()
func _release_jump_source_if_clear() -> void:
	if _locomotion_state != LocomotionState.FLIGHT or not is_instance_valid(_jump_source):
		return
	var feet_y := global_position.y + _get_collision_rect().end.y
	if feet_y <= _jump_source_top - JumpSolver.EXIT_CLEARANCE or velocity.y >= 0.0:
		remove_collision_exception_with(_jump_source)
		_jump_source = null
func _is_player_collider(collider: Object) -> bool:
	return collider is PhysicsBody2D and (collider as PhysicsBody2D).is_in_group("player")

func _begin_player_top_escape(player_body: PhysicsBody2D) -> void:
	if _jump_escape_direction == 0:
		var away := global_position.x - player_body.global_position.x
		_jump_escape_direction = signi(away) if absf(away) > 1.0 else _jump_facing_direction
	velocity.x = float(_jump_escape_direction) * PLAYER_ESCAPE_SPEED
	if velocity.y > 0.0:
		velocity.y = 0.0

func _find_support_at_feet() -> SolidPlatform:
	var body := _get_collision_rect()
	for support in _collect_pursuit_supports():
		if not _support_feet_match(support):
			continue
		var rect: Rect2 = _get_support_rect(support).get("rect", Rect2())
		if global_position.x + body.end.x > rect.position.x \
			and global_position.x + body.position.x < rect.end.x:
			return support
	return null

func _direction_to_landing_interior(support: SolidPlatform) -> int:
	if not is_instance_valid(support) or not _support_feet_match(support):
		return 0
	var rect: Rect2 = _get_support_rect(support).get("rect", Rect2())
	var bounds := _patrol_bounds_for_support(rect, _get_collision_rect(), 0.0)
	if bounds.x > bounds.y:
		return 0
	var target_x := clampf(global_position.x, bounds.x, bounds.y)
	if absf(target_x - global_position.x) <= 0.01:
		return 0
	return 1 if target_x > global_position.x else -1

func _recover_airborne_support() -> bool:
	var origin := global_position
	var body := _get_collision_rect()
	var best_support: SolidPlatform
	var best_position := origin
	var best_distance := INF
	for support in _collect_pursuit_supports():
		var rect: Rect2 = _get_support_rect(support).get("rect", Rect2())
		var bounds := _patrol_bounds_for_support(rect, body, 0.0)
		if bounds.x > bounds.y:
			continue
		var target := Vector2(clampf(origin.x, bounds.x, bounds.y), rect.position.y - body.end.y - JUMP_SAFE_MARGIN)
		# Try the nearest free point and space on either side of an occupied landing.
		for offset: float in [0.0, -body.size.x, body.size.x]:
			var candidate := Vector2(clampf(target.x + offset, bounds.x, bounds.y), target.y)
			var distance := origin.distance_squared_to(candidate)
			if distance >= best_distance:
				continue
			var footprint := _make_body_sweep(candidate.x, candidate.x, body, candidate.y)
			if _is_world_rect_clear(footprint, support):
				best_support = support
				best_position = candidate
				best_distance = distance
	if best_support == null:
		return false
	global_position = best_position
	if _try_bind_landing(best_support):
		return true
	global_position = origin
	return false

func _try_bind_landing(support: SolidPlatform) -> bool:
	if support == null or not is_instance_valid(support) or support.get_parent() != get_parent() or not _is_compatible_support(support):
		return false
	var data := _get_support_rect(support)
	if not bool(data.get("valid", false)):
		return false
	var support_rect: Rect2 = data.get("rect", Rect2())
	var body := _get_collision_rect()
	var feet_y := global_position.y + body.end.y
	if absf(feet_y - support_rect.position.y) > 1.0:
		return false
	if global_position.x + body.position.x < support_rect.position.x - 0.01 \
		or global_position.x + body.end.x > support_rect.end.x + 0.01:
		return false
	if _decisions_suspended:
		if _bound_support != null and is_instance_valid(_bound_support):
			remove_collision_exception_with(_bound_support)
		_bound_support = null
		_patrol_enabled = false
		_jump_plan.clear()
		_jump_source = null
		_jump_landing_remaining = 0.0
		_locomotion_state = LocomotionState.LANDING
		velocity = Vector2.ZERO
		_patrol_moving = false
		_clear_pursuit_route()
		return true
	if not _is_valid_landing_support(support):
		return false
	var landing_x := global_position.x
	# A closed floor hatch may share the floor's top without blocking this pose.
	# Leave a small foot inset for the overlap/sweep queries, after validating contact.
	body.size.y = maxf(body.size.y - JUMP_SAFE_MARGIN, 1.0)
	var stationary := _make_body_sweep(landing_x, landing_x, body, global_position.y)
	if not _is_world_rect_clear(stationary, support):
		return false
	var preferred_bounds := _patrol_bounds_for_support(support_rect, body, edge_margin)
	# Keep the connected ground interval around the landing point. A blocker elsewhere
	# on the same support should only shorten this interval.
	var left_motion := minf(preferred_bounds.x - landing_x, 0.0)
	var right_motion := maxf(preferred_bounds.y - landing_x, 0.0)
	var minimum_x := landing_x + _clear_landing_motion_x(left_motion)
	var maximum_x := landing_x + _clear_landing_motion_x(right_motion)
	_patrol_direction = _jump_facing_direction
	_bind_patrol_support(support, minimum_x, maximum_x, true)
	_clear_pursuit_route()
	_jump_source = null
	_jump_plan.clear()
	_jump_landing_remaining = JUMP_LANDING_TIME
	_jump_cooldown_remaining = JUMP_COOLDOWN
	_jump_elapsed = 0.0
	_jump_escape_direction = 0
	_locomotion_state = LocomotionState.LANDING
	velocity = Vector2.ZERO
	_patrol_moving = false
	_update_visuals()
	return true
func _clear_landing_motion_x(motion_x: float) -> float:
	if is_zero_approx(motion_x):
		return 0.0
	# _is_world_rect_clear configured this query at the actual landing pose.
	_patrol_query.motion = Vector2(motion_x, 0.0)
	var fractions := get_world_2d().direct_space_state.cast_motion(_patrol_query)
	_patrol_query.motion = Vector2.ZERO
	return motion_x * fractions[0] if not fractions.is_empty() else 0.0

func _is_valid_landing_support(support: SolidPlatform) -> bool:
	return support != null and is_instance_valid(support) \
		and support.get_parent() == get_parent() and _node_is_inside_current_scene(support) \
		and _is_compatible_support(support)
func _configure_physics_queries() -> void:
	_area_shape = CircleShape2D.new()
	_area_shape.radius = _effective_attack_radius()
	_area_query = PhysicsShapeQueryParameters2D.new()
	_area_query.shape = _area_shape
	_area_query.collision_mask = PLAYER_MASK
	_area_query.collide_with_bodies = true
	_area_query.collide_with_areas = false
	_area_query.margin = 0.0
	_area_query.exclude = [get_rid()]

	_line_of_sight_query = PhysicsRayQueryParameters2D.new()
	_line_of_sight_query.collision_mask = WORLD_MASK
	_line_of_sight_query.collide_with_bodies = true
	_line_of_sight_query.collide_with_areas = false
	_line_of_sight_query.exclude = [get_rid()]

	_patrol_query_shape = RectangleShape2D.new()
	_patrol_query = PhysicsShapeQueryParameters2D.new()
	_patrol_query.shape = _patrol_query_shape
	_patrol_query.collision_mask = JumpSolver.QUERY_MASK
	_patrol_query.collide_with_bodies = true
	_patrol_query.collide_with_areas = false
	_patrol_query.margin = 0.0

func _effective_attack_radius() -> float:
	return clampf(attack_radius, 16.0, 400.0)

func _find_melee_engagement_player(
	area_center: Vector2,
	allow_stuck_fallback: bool = false
) -> PhysicsBody2D:
	var player := _find_player_in_attack_area(area_center)
	if player == null or allow_stuck_fallback:
		return player
	var preferred_distance := minf(PREFERRED_MELEE_DISTANCE, _effective_attack_radius())
	if area_center.distance_to(_get_player_collider_center(player)) <= preferred_distance \
		and not _player_is_retreating_out_of_reach(player, area_center):
		return player
	return null

func _player_is_retreating_out_of_reach(player: PhysicsBody2D, attack_center: Vector2) -> bool:
	var moving_player := player as CharacterBody2D
	if moving_player == null:
		return false
	var offset := _get_player_collider_center(player) - attack_center
	var prediction_time := clampf(_effective_windup_duration(), MELEE_LEAD_TIME, 0.42)
	var lead := clampf(moving_player.velocity.x * prediction_time, -MELEE_LEAD_LIMIT, MELEE_LEAD_LIMIT)
	if offset.x * lead <= 0.0:
		return false
	var predicted := offset + Vector2(lead, 0.0)
	return predicted.length() > minf(_effective_attack_radius(), PREFERRED_MELEE_DISTANCE + 12.0)

func _find_player_in_attack_area(area_center: Vector2) -> PhysicsBody2D:
	if _area_query == null or _area_shape == null:
		return null
	_area_shape.radius = _effective_attack_radius()
	_area_query.transform = Transform2D(0.0, area_center)
	var overlaps: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(
		_area_query,
		MAX_QUERY_RESULTS
	)
	for overlap in overlaps:
		var collider: Variant = overlap.get("collider")
		if not collider is PhysicsBody2D:
			continue
		var player_body := collider as PhysicsBody2D
		if not _is_alive_player(player_body):
			continue
		if _has_clear_line_of_sight(player_body, area_center):
			return player_body
	return null

func _is_alive_player(candidate: PhysicsBody2D) -> bool:
	if not is_instance_valid(candidate):
		return false
	if not candidate.is_in_group("player") or candidate.get_parent() != get_parent() or not candidate.has_method("take_damage"):
		return false
	var dead_value: Variant = candidate.get("is_dead")
	if typeof(dead_value) != TYPE_BOOL or bool(dead_value):
		return false
	return _node_is_inside_current_scene(candidate)

func _is_known_player_defeated() -> bool:
	if _known_player == null or not is_instance_valid(_known_player):
		return false
	var dead_value: Variant = _known_player.get("is_dead")
	return typeof(dead_value) == TYPE_BOOL and bool(dead_value)

func _has_clear_line_of_sight(player_body: PhysicsBody2D, area_center: Vector2) -> bool:
	_line_of_sight_query.from = area_center
	_line_of_sight_query.to = _get_player_collider_center(player_body)
	var obstruction: Dictionary = get_world_2d().direct_space_state.intersect_ray(
		_line_of_sight_query
	)
	return obstruction.is_empty()

func _get_player_collider_center(player_body: PhysicsBody2D) -> Vector2:
	var player_shape := player_body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if player_shape != null and not player_shape.disabled:
		return player_shape.global_position
	return player_body.global_position

func _begin_windup(player_body: PhysicsBody2D) -> void:
	_shockwave_tail_remaining = 0.0
	_pursuit_stuck_remaining = 0.0
	velocity = Vector2.ZERO
	_patrol_moving = false
	_locked_player = player_body
	_damaged_player_ids.clear()
	_attack_state = AttackState.WINDUP
	_state_remaining = _effective_windup_duration()
	_recovery_fade_remaining = 0.0
	_body_sprite.pause()
	_locked_attack_center = global_position + attack_center_offset
	_select_attack_frame(&"windup", _state_remaining, _effective_windup_duration())
	_update_attack_area_visual()

func _update_windup(delta: float) -> void:
	var effective_duration := _effective_windup_duration()
	var before_step := _state_remaining
	_state_remaining = maxf(_state_remaining - delta, 0.0)
	if _state_remaining <= 0.0:
		var overshoot := maxf(delta - before_step, 0.0)
		_enter_active()
		_apply_attack_area()
		if overshoot >= maxf(active_window, 0.05):
			_enter_recovery()
		else:
			_state_remaining = maxf(active_window, 0.05) - overshoot
			_select_attack_frame(&"active", _state_remaining, maxf(active_window, 0.05))
		return
	_select_attack_frame(&"windup", _state_remaining, effective_duration)
	_update_attack_area_visual()

func _enter_active() -> void:
	_attack_state = AttackState.ACTIVE
	GameAudio.play_world(&"enemy_melee", global_position, 1200.0, 0.0, self)
	_state_remaining = maxf(active_window, 0.05)
	_shockwave_tail_remaining = 0.0
	var feet_origin := Vector2(global_position.x, global_position.y + _get_collision_rect().end.y)
	if is_instance_valid(_attack_dust) and _attack_dust.has_method("burst"):
		_attack_dust.call("burst", feet_origin)
	_select_attack_frame(&"active", _state_remaining, _state_remaining)
	_update_attack_area_visual()
	_update_visuals()

func _update_active(delta: float) -> void:
	_apply_attack_area()
	var effective_duration := maxf(active_window, 0.05)
	_state_remaining = maxf(_state_remaining - delta, 0.0)
	if _state_remaining <= 0.0:
		_enter_recovery()
		return
	_select_attack_frame(&"active", _state_remaining, effective_duration)

func _apply_attack_area() -> void:
	if _defeated_emitted or _attack_state != AttackState.ACTIVE:
		return
	var overlaps: Array[Dictionary] = _find_overlaps_at_locked_center()
	for overlap in overlaps:
		var collider: Variant = overlap.get("collider")
		if not collider is PhysicsBody2D:
			continue
		var player_body := collider as PhysicsBody2D
		if not _is_alive_player(player_body):
			continue
		var player_id := player_body.get_instance_id()
		if _damaged_player_ids.has(player_id):
			continue
		if not _has_clear_line_of_sight(player_body, _locked_attack_center):
			continue
		_damaged_player_ids[player_id] = true
		var damage_result: Variant = player_body.call(
			"take_damage",
			maxi(attack_damage, 1),
			self
		)
		if typeof(damage_result) == TYPE_BOOL and bool(damage_result):
			_set_attack_visual(&"impact", 1.0)

func _find_overlaps_at_locked_center() -> Array[Dictionary]:
	_area_shape.radius = _effective_attack_radius()
	_area_query.transform = Transform2D(0.0, _locked_attack_center)
	return get_world_2d().direct_space_state.intersect_shape(
		_area_query,
		MAX_QUERY_RESULTS
	)

func _enter_recovery() -> void:
	var active_just_ended := _attack_state == AttackState.ACTIVE
	_attack_state = AttackState.RECOVERY
	_state_remaining = _effective_recovery_duration()
	_recovery_fade_remaining = maxf(recovery_fade_duration, 0.0)
	_shockwave_tail_remaining = SHOCKWAVE_RECOVERY_TAIL if active_just_ended else 0.0
	_select_attack_frame(&"recovery", _state_remaining, _state_remaining)
	_update_attack_area_visual()
	_update_visuals()

func _update_recovery(delta: float) -> void:
	var effective_duration := _effective_recovery_duration()
	_state_remaining = maxf(_state_remaining - delta, 0.0)
	_recovery_fade_remaining = maxf(_recovery_fade_remaining - delta, 0.0)
	_shockwave_tail_remaining = maxf(_shockwave_tail_remaining - delta, 0.0)
	_update_attack_area_visual()
	if _state_remaining <= 0.0:
		_set_attack_visual(&"hidden", 0.0)
		_attack_state = AttackState.IDLE
		_state_remaining = 0.0
		_recovery_fade_remaining = 0.0
		_locked_player = null
		_locked_attack_center = Vector2.ZERO
		_damaged_player_ids.clear()
		_update_visuals()
		return
	_select_attack_frame(&"recovery", _state_remaining, effective_duration)

func _effective_windup_duration() -> float:
	var duration := maxf(windup_duration, 0.05)
	if _elite_speed_multiplier > 1.0:
		duration = maxf(duration / _elite_speed_multiplier, ELITE_MINIMUM_WINDUP_SECONDS)
	return duration

func _effective_recovery_duration() -> float:
	var duration := maxf(recovery_duration, 0.05)
	if _elite_speed_multiplier > 1.0:
		duration = maxf(duration / _elite_speed_multiplier, ELITE_MINIMUM_RECOVERY_SECONDS)
	return duration

func _select_attack_frame(animation_name: StringName, remaining: float, effective_duration: float) -> void:
	if _body_sprite.sprite_frames == null or not _body_sprite.sprite_frames.has_animation(animation_name):
		return
	var frames := _body_sprite.sprite_frames.get_frame_count(animation_name)
	if frames <= 0:
		return
	if _body_sprite.animation != animation_name:
		_body_sprite.animation = animation_name
	_body_sprite.pause()
	var normalized_progress := clampf(1.0 - remaining / maxf(effective_duration, 0.0001), 0.0, 1.0)
	var total_weight := 0.0
	for frame_index in frames:
		total_weight += _body_sprite.sprite_frames.get_frame_duration(animation_name, frame_index)
	var elapsed := normalized_progress * total_weight
	var cumulative := 0.0
	var selected_frame := frames - 1
	for frame_index in frames:
		cumulative += _body_sprite.sprite_frames.get_frame_duration(animation_name, frame_index)
		if elapsed < cumulative:
			selected_frame = frame_index
			break
	_body_sprite.pause()
	_body_sprite.frame = selected_frame

func _update_attack_area_visual() -> void:
	match _attack_state:
		AttackState.WINDUP:
			var windup_progress := 1.0 - clampf(
				_state_remaining / _effective_windup_duration(),
				0.0,
				1.0
			)
			_set_attack_visual(&"windup", 0.58 + windup_progress * 0.34)
		AttackState.ACTIVE:
			_set_attack_visual(&"active", 1.0)
		AttackState.RECOVERY:
			var fade_alpha := 0.0
			if recovery_fade_duration > 0.0:
				fade_alpha = _recovery_fade_remaining / recovery_fade_duration
			_set_attack_visual(&"recovery", clampf(fade_alpha, 0.0, 1.0))
		_:
			_set_attack_visual(&"hidden", 0.0)

func _set_attack_visual(phase: StringName, alpha: float) -> void:
	if not is_instance_valid(_attack_visual) or not _attack_visual.has_method("set_area_state"):
		return
	_attack_visual.call(
		"set_area_state",
		_effective_attack_radius(),
		attack_center_offset if _attack_state == AttackState.IDLE else _locked_attack_center - global_position,
		phase,
		alpha
	)

func _update_hit_flash(delta: float) -> void:
	if _flash_remaining <= 0.0:
		return
	_flash_remaining = maxf(_flash_remaining - maxf(delta, 0.0), 0.0)
	_update_visuals()

func _update_visuals() -> void:
	if not is_instance_valid(_body_sprite) or not is_instance_valid(_health_fill):
		return
	match _locomotion_state:
		LocomotionState.PREPARE:
			_select_jump_animation(&"jump_crouch")
			_body_sprite.flip_h = _jump_facing_direction < 0
		LocomotionState.FLIGHT, LocomotionState.FALLING:
			if _jump_impulse_remaining > 0.0:
				_select_jump_animation(&"jump_impulse")
			elif velocity.y < -80.0:
				_select_jump_animation(&"jump_ascent")
			elif absf(velocity.y) <= 80.0:
				_select_jump_animation(&"jump_apex")
			else:
				_select_jump_animation(&"jump_fall")
			_body_sprite.flip_h = _jump_facing_direction < 0
		LocomotionState.LANDING:
			_select_jump_animation(&"jump_land")
			_body_sprite.flip_h = _jump_facing_direction < 0
		LocomotionState.GROUND:
			if _attack_state == AttackState.IDLE:
				var locomotion_clip: StringName = &"walk" if _patrol_moving else &"idle"
				if _body_sprite.animation != locomotion_clip:
					_body_sprite.play(locomotion_clip)
			_body_sprite.flip_h = _patrol_direction < 0
	var hit_flash := _body_sprite.material as ShaderMaterial
	if hit_flash != null:
		hit_flash.set_shader_parameter("flash_amount", 1.0 if _flash_remaining > 0.0 else 0.0)
	var health_ratio := clampf(float(health) / float(maxi(max_health, 1)), 0.0, 1.0)
	_health_fill.scale.x = health_ratio

func _select_jump_animation(animation_name: StringName) -> void:
	if _body_sprite.sprite_frames == null or not _body_sprite.sprite_frames.has_animation(animation_name):
		return
	if _body_sprite.animation != animation_name:
		_body_sprite.animation = animation_name
	_body_sprite.pause()
	_body_sprite.frame = 0
func _cancel_attack() -> void:
	if is_instance_valid(_attack_dust) and _attack_dust.has_method("clear"):
		_attack_dust.call("clear")
	_set_attack_visual(&"hidden", 0.0)
	_attack_state = AttackState.IDLE
	_state_remaining = 0.0
	_recovery_fade_remaining = 0.0
	_shockwave_tail_remaining = 0.0
	_locked_player = null
	_locked_attack_center = Vector2.ZERO
	_damaged_player_ids.clear()
	_update_visuals()

func _is_inside_current_scene() -> bool:
	return _node_is_inside_current_scene(self)

func _node_is_inside_current_scene(node: Node) -> bool:
	if not is_instance_valid(node):
		return false
	var scene_root := get_tree().current_scene
	return is_instance_valid(scene_root) and (scene_root == node or scene_root.is_ancestor_of(node))

func _patrol_preconditions_hold() -> bool:
	if not _patrol_enabled:
		return false
	if _defeated_emitted or health <= 0 or _placement_pending or not _is_inside_current_scene():
		return false
	if _bound_support == null or not is_instance_valid(_bound_support) \
		or not _bound_support.is_inside_tree() or not _is_compatible_support(_bound_support):
		_disable_patrol_with_warning("o suporte vinculado deixou de ser válido")
		return false
	return true

func _advance_patrol(delta: float) -> void:
	velocity = Vector2.ZERO
	if _patrol_pause_remaining > 0.0:
		_patrol_pause_remaining = maxf(_patrol_pause_remaining - delta, 0.0)
		_patrol_moving = false
		_update_visuals()
		return
	var distance_to_bound := _patrol_max_x - global_position.x if _patrol_direction > 0 else global_position.x - _patrol_min_x
	if distance_to_bound <= MOVEMENT_EPSILON:
		_turn_patrol_around()
		return
	var requested_dx := float(_patrol_direction) * minf(
		PATROL_SPEED * _elite_speed_multiplier * delta, distance_to_bound
	)
	if absf(requested_dx) < MOVEMENT_EPSILON:
		_patrol_moving = false
		_update_visuals()
		return

	var collision: KinematicCollision2D = move_and_collide(Vector2(requested_dx, 0.0), true, 0.0)
	var travel_x := requested_dx
	if collision != null:
		travel_x = collision.get_travel().x
	if signf(travel_x) != signf(requested_dx):
		travel_x = 0.0
	travel_x = signf(requested_dx) * minf(absf(travel_x), absf(requested_dx))
	var candidate_x := global_position.x + travel_x
	var clamped_x := clampf(candidate_x, _patrol_min_x, _patrol_max_x)
	var safe_dx := clamped_x - global_position.x
	var postcondition_valid := (
		candidate_x >= _patrol_min_x - MOVEMENT_EPSILON
		and candidate_x <= _patrol_max_x + MOVEMENT_EPSILON
		and signf(safe_dx) == signf(requested_dx)
		and absf(safe_dx) <= absf(requested_dx) + MOVEMENT_EPSILON
	)
	if not postcondition_valid:
		safe_dx = 0.0
	if absf(safe_dx) >= MOVEMENT_EPSILON:
		global_position.x += safe_dx
	var hit_bound := absf(_patrol_max_x - global_position.x) <= MOVEMENT_EPSILON if _patrol_direction > 0 else absf(global_position.x - _patrol_min_x) <= MOVEMENT_EPSILON
	var blocked := collision != null or absf(safe_dx - requested_dx) >= MOVEMENT_EPSILON
	if hit_bound or blocked:
		_turn_patrol_around()
		return
	_patrol_moving = absf(safe_dx) >= MOVEMENT_EPSILON
	_update_visuals()

func _turn_patrol_around() -> void:
	_patrol_moving = false
	_patrol_direction *= -1
	_patrol_pause_remaining = PATROL_PAUSE
	_update_visuals()

func _stop_patrol() -> void:
	_patrol_moving = false
	if _locomotion_state != LocomotionState.FLIGHT and _locomotion_state != LocomotionState.FALLING:
		velocity = Vector2.ZERO
	if _attack_state == AttackState.IDLE:
		_update_visuals()
func _bind_patrol_support(support: SolidPlatform, minimum_x: float, maximum_x: float, enable_patrol: bool) -> void:
	var previous_support := _bound_support
	var valid_support := support != null and is_instance_valid(support) and _is_compatible_support(support)
	if previous_support != null and is_instance_valid(previous_support) \
		and (not valid_support or previous_support != support):
		remove_collision_exception_with(previous_support)
	_patrol_enabled = false
	_patrol_moving = false
	if not valid_support:
		_bound_support = null
		_warn_patrol_once("suporte ausente ou incompatível; o alvo permanecerá estacionário")
		return
	_bound_support = support
	_patrol_min_x = minf(minimum_x, maximum_x)
	_patrol_max_x = maxf(minimum_x, maximum_x)
	# Reafirma a exceção após pousos, inclusive quando voltamos ao mesmo suporte.
	add_collision_exception_with(support)
	if enable_patrol and _patrol_max_x - _patrol_min_x >= MIN_PATROL_DISTANCE:
		_patrol_enabled = true
		_patrol_direction = _jump_facing_direction if _locomotion_state == LocomotionState.FLIGHT else 1
		_patrol_pause_remaining = 0.0
		_body_sprite.flip_h = _patrol_direction < 0
	else:
		_warn_patrol_once("nenhum percurso livre e útil de 8 px; o alvo permanecerá estacionário")
func _is_compatible_support(support: SolidPlatform) -> bool:
	if not is_instance_valid(support) or not support.is_inside_tree():
		return false
	if absf(support.global_rotation) > 0.001 or not support.global_scale.is_equal_approx(Vector2.ONE):
		return false
	var shape_count := 0
	for child in support.get_children():
		var collision := child as CollisionShape2D
		if collision == null:
			continue
		shape_count += 1
		if collision.disabled or not collision.shape is RectangleShape2D:
			return false
		if collision.position.length() > 0.01 or absf(collision.rotation) > 0.001 or not collision.scale.is_equal_approx(Vector2.ONE):
			return false
	return shape_count == 1

func _disable_patrol_with_warning(message: String) -> void:
	_patrol_enabled = false
	_patrol_moving = false
	velocity = Vector2.ZERO
	if _bound_support != null and is_instance_valid(_bound_support):
		remove_collision_exception_with(_bound_support)
	_bound_support = null
	_warn_patrol_once(message)
	if _attack_state == AttackState.IDLE:
		_update_visuals()

func _warn_patrol_once(message: String) -> void:
	if _patrol_warning_emitted:
		return
	_patrol_warning_emitted = true
	push_warning("%s: %s." % [name, message])

## Retângulo da colisão em coordenadas locais (relativo à origem do inimigo).
func _get_collision_rect() -> Rect2:
	for child in get_children():
		var collision := child as CollisionShape2D
		if collision != null and not collision.disabled and collision.shape != null:
			var rect := collision.shape.get_rect()
			rect.position += collision.position
			return rect
	# Sem CollisionShape2D: assume que a origem está no centro da base.
	return Rect2(-16.0, -32.0, 32.0, 32.0)

func _get_support_rect(support: SolidPlatform) -> Dictionary:
	if not _is_compatible_support(support):
		return {"valid": false}
	for child in support.get_children():
		var collision := child as CollisionShape2D
		if collision == null:
			continue
		var rectangle := collision.shape as RectangleShape2D
		var top_left := collision.global_position - rectangle.size * 0.5
		return {"valid": true, "rect": Rect2(top_left, rectangle.size)}
	return {"valid": false}

func _patrol_bounds_for_support(support_rect: Rect2, body_rect: Rect2, margin: float) -> Vector2:
	return Vector2(
		support_rect.position.x + margin - body_rect.position.x,
		support_rect.end.x - margin - body_rect.end.x
	)

func _make_body_sweep(minimum_x: float, maximum_x: float, body_rect: Rect2, body_global_y: float) -> Rect2:
	return Rect2(
		Vector2(minimum_x + body_rect.position.x, body_global_y + body_rect.position.y),
		Vector2(maximum_x - minimum_x + body_rect.size.x, body_rect.size.y)
	)

func _is_world_rect_clear(bounds: Rect2, support: SolidPlatform) -> bool:
	if _patrol_query == null or _patrol_query_shape == null or support == null or not is_instance_valid(support):
		return false
	_patrol_query_shape.size = bounds.size
	_patrol_query.transform = Transform2D(0.0, bounds.get_center())
	_patrol_query.exclude = [get_rid(), support.get_rid()]
	var blockers := get_world_2d().direct_space_state.intersect_shape(_patrol_query, MAX_QUERY_RESULTS)
	return blockers.is_empty()

func _find_first_safe_stationary_x(minimum_x: float, maximum_x: float, body_rect: Rect2, body_global_y: float, support: SolidPlatform) -> Dictionary:
	var span := maxf(maximum_x - minimum_x, 0.0)
	var sample_count := maxi(1, int(ceil(span / 8.0)))
	for sample_index in range(sample_count + 1):
		var x := lerpf(minimum_x, maximum_x, float(sample_index) / float(sample_count))
		var bounds := _make_body_sweep(x, x, body_rect, body_global_y)
		if _is_world_rect_clear(bounds, support):
			return {"valid": true, "x": x}
	return {"valid": false}

func _place_on_platform() -> void:
	if not _placement_pending:
		return
	var body := _get_collision_rect()
	var needed_width := body.size.x + edge_margin * 2.0

	# Prefere plataformas livres; o Floor só entra se não sobrar nenhuma,
	# e plataformas já ocupadas por outro inimigo ficam por último.
	var free: Array[SolidPlatform] = []
	var floors: Array[SolidPlatform] = []
	var taken: Array[SolidPlatform] = []
	for node in get_tree().get_nodes_in_group(&"solid_platform"):
		var candidate := node as SolidPlatform
		if candidate == null or candidate.size.x < needed_width or not _is_compatible_support(candidate):
			continue
		if candidate.name == &"Floor":
			floors.append(candidate)
		elif candidate.has_meta(CLAIMED_META):
			taken.append(candidate)
		else:
			free.append(candidate)

	var pool: Array[SolidPlatform] = free
	if pool.is_empty():
		pool = floors
	if pool.is_empty():
		pool = taken
	if pool.is_empty():
		_placement_pending = false
		_disable_patrol_with_warning("nenhuma plataforma compatível; o alvo permanecerá estacionário")
		return

	var rng := RandomNumberGenerator.new()
	if SolidPlatform.room_seed == 0:
		rng.randomize()
	else:
		rng.seed = hash([SolidPlatform.room_seed, get_index(), "training_target"])

	var platform := pool[rng.randi_range(0, pool.size() - 1)]
	platform.set_meta(CLAIMED_META, true)
	var support_data := _get_support_rect(platform)
	var support_rect: Rect2 = support_data.get("rect", Rect2())
	var patrol_bounds := _patrol_bounds_for_support(support_rect, body, edge_margin)
	var minimum_x := patrol_bounds.x
	var maximum_x := patrol_bounds.y
	var platform_top := support_rect.position.y
	var body_global_y := platform_top - body.end.y
	var sweep := _make_body_sweep(minimum_x, maximum_x, body, body_global_y)
	var has_useful_route := maximum_x - minimum_x >= MIN_PATROL_DISTANCE
	var sweep_is_clear := has_useful_route and _is_world_rect_clear(sweep, platform)
	if sweep_is_clear:
		global_position = Vector2(rng.randf_range(minimum_x, maximum_x), body_global_y)
		_bind_patrol_support(platform, minimum_x, maximum_x, true)
	else:
		var stationary := _find_first_safe_stationary_x(minimum_x, maximum_x, body, body_global_y, platform)
		if bool(stationary.get("valid", false)):
			global_position = Vector2(float(stationary.get("x", minimum_x)), body_global_y)
			_bind_patrol_support(platform, minimum_x, maximum_x, false)
			_warn_patrol_once("sweep bloqueado ou curto; usando posição estacionária segura")
		else:
			_bind_patrol_support(null, global_position.x, global_position.x, false)
			_warn_patrol_once("nenhum spawn seguro; mantendo a posição original")
	_placement_pending = false
	_update_visuals()
