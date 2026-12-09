class_name RegenteCobre
extends CharacterBody2D

## Chefe do segundo andar. Blindado enquanto houver relé energizado; com os três
## relés desarmados entra em sobrecarga e aceita dano. Regras propostas em
## docs/specs/2026-12-09-segundo-andar/spec.md.

signal defeated
signal overload_started(duration: float)
signal overload_ended

enum State {
	IDLE,
	BEAM_WARNING,
	BEAM_ACTIVE,
	CLAW_WARNING,
	SPARK_WARNING,
	RECOVERY,
	OVERLOAD,
	PHASE_TRANSITION,
}

const CombatFeedbackScript = preload("res://scripts/feedback/combat_feedback.gd")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/hostile_rivet.tscn")
const ATLAS: Texture2D = preload("res://assets/floor2/sprites/regente-de-cobre.png")
const FRAME_SIZE: int = 96
const ROW_IDLE: int = 0
const ROW_WALK: int = 1
const ROW_TELEGRAPH: int = 2
const ROW_HIT: int = 3

const BASE_HEALTH: int = 72
const PHASE_TWO_THRESHOLD: int = 36
const HIT_COOLDOWN: float = 0.13
const MAX_DAMAGE_PER_OVERLOAD: int = 12
const OVERLOAD_DURATION: float = 3.2
const OVERLOAD_DURATION_PHASE_TWO: float = 2.6
const REARM_WARNING: float = 0.8
const PHASE_TWO_AUTO_REARM: float = 7.0
const PHASE_TRANSITION_DURATION: float = 1.0

const BEAM_WARNING_DURATION: float = 0.9
const BEAM_WARNING_DURATION_PHASE_TWO: float = 0.7
const BEAM_ACTIVE_DURATION: float = 0.3
const BEAM_HALF_WIDTH: float = 9.0
const BEAM_REACH: float = 1500.0
const CLAW_WARNING_DURATION: float = 0.7
const WAVE_SPEED: float = 420.0
const WAVE_HEIGHT: float = 40.0
## Meia-largura ativa da onda; o desenho cobre a mesma faixa.
const WAVE_HALF_WIDTH: float = 14.0
const REQUIRED_RELAYS: int = 3
const WAVE_START_OFFSET: float = 44.0
const SPARK_WARNING_DURATION: float = 0.6
const SPARK_ANGLES: Array[float] = [-0.2, 0.0, 0.2]
const SPARK_SPEED: float = 380.0
const SPARK_LIFETIME: float = 3.0
const RECOVERY_DURATION: float = 0.7
const RECOVERY_DURATION_PHASE_TWO: float = 0.5
const IDLE_BEFORE_ATTACK: float = 1.0
const IDLE_BEFORE_ATTACK_PHASE_TWO: float = 0.7

const WALK_LEFT_LIMIT: float = 420.0
const WALK_RIGHT_LIMIT: float = 732.0
const WALK_SPEED: float = 60.0
const PLAYER_KEEP_AWAY: float = 120.0
const ARENA_LEFT: float = 64.0
const ARENA_RIGHT: float = 1088.0
## A coroa de isoladores fica perto do topo do quadro de 96 px em escala 2×.
const CROWN_OFFSET: Vector2 = Vector2(0.0, -168.0)
const CORE_OFFSET: Vector2 = Vector2(0.0, -84.0)
const HINT_DURATION: float = 4.5
const SHIELD_HINT_DURATION: float = 1.6

@export var display_name: String = "REGENTE DE COBRE"
var max_health: int = BASE_HEALTH
@export_range(1, 5, 1) var attack_damage: int = 1

@onready var _body_sprite: AnimatedSprite2D = $Visuals/BossSprite

var health: int = BASE_HEALTH
var enemy_level: int = 1

var _state: State = State.IDLE
var _state_remaining: float = 1.4
var _phase_two: bool = false
var _defeated_emitted: bool = false
var _player: Player
var _relays: Array[SubstationRelay] = []
var _attack_index: int = 0
var _hit_cooldown_remaining: float = 0.0
var _overload_damage_taken: int = 0
var _flash_remaining: float = 0.0
var _beam_start: Vector2 = Vector2.ZERO
var _beam_end: Vector2 = Vector2.ZERO
var _beam_damage_applied: bool = false
var _waves: Array[Dictionary] = []
var _owned_sparks: Array[HostileRivet] = []
var _spark_aim: Vector2 = Vector2.LEFT
var _walk_direction: float = -1.0
var _floor_y: float = 560.0
var _hint_remaining: float = HINT_DURATION
var _hint_text: String = "DESARME OS 3 RELÉS"
## Arena sem os três relés: falha de configuração; o chefe fica sem blindagem para não travar a run.
var _relays_missing: bool = false


func configure_level(level: int, _level_config: EnemyLevelConfigResource) -> bool:
	if is_inside_tree() or level < 1:
		return false
	# Vida autoral fixa, como o Supervisor; o nível só aparece no HUD.
	enemy_level = level
	return true


func _ready() -> void:
	health = maxi(max_health, 1)
	_floor_y = global_position.y
	add_to_group("damageable")
	add_to_group("combat_enemy")
	add_to_group("boss_enemy")
	_body_sprite.sprite_frames = _build_frames()
	_body_sprite.play(&"idle")
	var portrait := AtlasTexture.new()
	portrait.atlas = ATLAS
	portrait.region = Rect2(18, 12, 60, 60)
	portrait.filter_clip = true
	set_meta(&"hud_portrait", portrait)
	_player = get_parent().get_node_or_null("Player") as Player
	_collect_relays()
	queue_redraw()


func _exit_tree() -> void:
	_cancel_owned_sparks()


func _collect_relays() -> void:
	_relays.clear()
	var room := get_parent()
	if room == null:
		return
	for child: Node in room.get_children():
		var relay := child as SubstationRelay
		if relay == null:
			continue
		_relays.append(relay)
		if not relay.tripped.is_connected(_on_relay_tripped):
			relay.tripped.connect(_on_relay_tripped)
	if _relays.size() != REQUIRED_RELAYS:
		push_error("RegenteCobre: a arena precisa de %d relés irmãos; encontrou %d." % [REQUIRED_RELAYS, _relays.size()])
		_relays_missing = _relays.is_empty()
		if _relays_missing:
			_hint_text = "ERRO: ARENA SEM RELÉS"


func is_shielded() -> bool:
	return _state != State.OVERLOAD and not _relays_missing


func get_relay_count() -> int:
	return _relays.size()


func _process(delta: float) -> void:
	_hint_remaining = maxf(_hint_remaining - delta, 0.0)
	if _flash_remaining > 0.0:
		_flash_remaining = maxf(_flash_remaining - delta, 0.0)
	if is_instance_valid(_body_sprite):
		_body_sprite.modulate = Color(1.0, 0.72, 0.58) if _flash_remaining > 0.0 else Color.WHITE
		if _state == State.PHASE_TRANSITION:
			_body_sprite.rotation = sin(float(Time.get_ticks_msec()) * 0.02) * 0.04
		else:
			_body_sprite.rotation = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _defeated_emitted:
		return
	if not is_instance_valid(_player):
		_player = get_parent().get_node_or_null("Player") as Player
	_hit_cooldown_remaining = maxf(_hit_cooldown_remaining - delta, 0.0)
	_update_waves(delta)

	match _state:
		State.IDLE:
			_state_remaining -= delta
			_walk(delta)
			if _state_remaining <= 0.0:
				_begin_next_attack()
		State.BEAM_WARNING:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				_state = State.BEAM_ACTIVE
				_state_remaining = BEAM_ACTIVE_DURATION
				_beam_damage_applied = false
				GameAudio.play_world(&"purge", global_position, 1500.0, 0.0, self)
		State.BEAM_ACTIVE:
			_state_remaining -= delta
			_apply_beam_damage()
			if _state_remaining <= 0.0:
				_finish_attack()
		State.CLAW_WARNING:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				_release_claw_waves()
				_finish_attack()
		State.SPARK_WARNING:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				_fire_sparks()
				_finish_attack()
		State.RECOVERY:
			_state_remaining -= delta
			_walk(delta)
			if _state_remaining <= 0.0:
				_state = State.IDLE
				_state_remaining = IDLE_BEFORE_ATTACK_PHASE_TWO if _phase_two else IDLE_BEFORE_ATTACK
		State.OVERLOAD:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				_end_overload()
		State.PHASE_TRANSITION:
			_state_remaining -= delta
			if _state_remaining <= 0.0:
				_state = State.IDLE
				_state_remaining = 0.5
				_reconcile_relays()
	_update_animation()


func take_damage(amount: int, source: Node = null) -> bool:
	if _defeated_emitted or health <= 0 or amount <= 0 or _state == State.PHASE_TRANSITION:
		return false
	var from_ball := source is RicochetBall
	var from_returned_spark := source != null and source.is_in_group("player")
	if not from_ball and not from_returned_spark:
		return false
	if _state != State.OVERLOAD and not _relays_missing:
		_on_shield_hit(source)
		return false
	if _hit_cooldown_remaining > 0.0:
		return false
	var budget := MAX_DAMAGE_PER_OVERLOAD - _overload_damage_taken
	if _relays_missing:
		budget = amount
	if budget <= 0:
		# Teto da sobrecarga atingido: o acerto é recusado com som de blindagem.
		_on_shield_hit(source)
		return false
	var accepted := mini(amount, budget)
	_hit_cooldown_remaining = HIT_COOLDOWN
	_flash_remaining = 0.12
	_overload_damage_taken += accepted
	health = maxi(health - accepted, 0)
	if not _phase_two and health <= PHASE_TWO_THRESHOLD:
		health = PHASE_TWO_THRESHOLD
		_start_phase_two()
	elif health <= 0:
		_finish_defeat()
	return true


func _on_shield_hit(source: Node) -> void:
	_hint_text = "BLINDADO — DESARME OS RELÉS"
	_hint_remaining = maxf(_hint_remaining, SHIELD_HINT_DURATION)
	var tree := get_tree()
	if tree == null:
		return
	var source_node := source as Node2D
	var impact_position := source_node.global_position if source_node != null else global_position
	CombatFeedbackScript.play_sfx(
		tree.current_scene, impact_position, CombatFeedbackScript.SoundKind.SHIELD_BLOCK, self
	)


func _on_relay_tripped(relay: SubstationRelay) -> void:
	if _defeated_emitted or _state == State.OVERLOAD or _state == State.PHASE_TRANSITION:
		return
	if _all_relays_tripped():
		_begin_overload()
		return
	if _phase_two and is_instance_valid(relay):
		relay.schedule_auto_rearm(PHASE_TWO_AUTO_REARM)


func _all_relays_tripped() -> bool:
	if _relays.is_empty():
		return false
	for relay in _relays:
		# Relé removido não conta como desarmado: a arena exige os três.
		if not is_instance_valid(relay) or not relay.is_tripped():
			return false
	return true


## Ao sair da transição de fase, recupera desarmes que o Regente não pôde tratar.
func _reconcile_relays() -> void:
	if _defeated_emitted:
		return
	if _all_relays_tripped():
		_begin_overload()
		return
	if not _phase_two:
		return
	for relay in _relays:
		if is_instance_valid(relay) and relay.is_tripped() and not relay.has_auto_rearm():
			relay.schedule_auto_rearm(PHASE_TWO_AUTO_REARM)


func _begin_overload() -> void:
	# Ataques em aviso são cancelados; ondas e faíscas já lançadas seguem seu curso.
	_state = State.OVERLOAD
	_state_remaining = OVERLOAD_DURATION_PHASE_TWO if _phase_two else OVERLOAD_DURATION
	_overload_damage_taken = 0
	_hit_cooldown_remaining = 0.0
	velocity = Vector2.ZERO
	for relay in _relays:
		if is_instance_valid(relay):
			relay.cancel_auto_rearm()
	_hint_text = "SOBRECARGA!"
	_hint_remaining = 1.4
	GameAudio.play_world(&"boss_phase", global_position, 1500.0, 0.0, self)
	overload_started.emit(_state_remaining)


func _end_overload() -> void:
	_rearm_relays()
	_state = State.RECOVERY
	_state_remaining = RECOVERY_DURATION_PHASE_TWO if _phase_two else RECOVERY_DURATION
	overload_ended.emit()


func _rearm_relays(warning: float = REARM_WARNING) -> void:
	for relay in _relays:
		if is_instance_valid(relay):
			relay.begin_arming(warning)


func _start_phase_two() -> void:
	var was_overloaded := _state == State.OVERLOAD
	_phase_two = true
	_state = State.PHASE_TRANSITION
	_state_remaining = PHASE_TRANSITION_DURATION
	_overload_damage_taken = 0
	_cancel_owned_sparks()
	# O aviso cobre toda a transição: nenhum relé energiza enquanto o chefe ignora desarmes.
	_rearm_relays(maxf(REARM_WARNING, PHASE_TRANSITION_DURATION))
	if was_overloaded:
		overload_ended.emit()
	_hint_text = "OS RELÉS VOLTAM SOZINHOS"
	_hint_remaining = 2.2
	GameAudio.play_world(&"boss_phase", global_position, 1500.0, 0.0, self)


func _finish_defeat() -> void:
	if _defeated_emitted:
		return
	var was_overloaded := _state == State.OVERLOAD
	_defeated_emitted = true
	_waves.clear()
	_cancel_owned_sparks()
	for relay in _relays:
		if is_instance_valid(relay):
			relay.shutdown()
	if was_overloaded:
		overload_ended.emit()
	defeated.emit()
	queue_free()


func _begin_next_attack() -> void:
	var cycle: Array[State] = [State.BEAM_WARNING, State.CLAW_WARNING]
	if _phase_two:
		cycle = [State.BEAM_WARNING, State.SPARK_WARNING, State.CLAW_WARNING]
	var next_state: State = cycle[_attack_index % cycle.size()]
	_attack_index += 1
	velocity = Vector2.ZERO
	match next_state:
		State.BEAM_WARNING:
			_begin_beam_warning()
		State.CLAW_WARNING:
			_state = State.CLAW_WARNING
			_state_remaining = CLAW_WARNING_DURATION
		State.SPARK_WARNING:
			_spark_aim = _aim_toward_player(global_position + CORE_OFFSET)
			_state = State.SPARK_WARNING
			_state_remaining = SPARK_WARNING_DURATION


func _begin_beam_warning() -> void:
	_beam_start = global_position + CROWN_OFFSET
	var target := _nearest_energized_relay_to_player()
	if target != null:
		_beam_end = target.global_position
	else:
		_beam_end = _beam_start + _aim_toward_player(_beam_start) * BEAM_REACH
	_state = State.BEAM_WARNING
	_state_remaining = BEAM_WARNING_DURATION_PHASE_TWO if _phase_two else BEAM_WARNING_DURATION


func _nearest_energized_relay_to_player() -> SubstationRelay:
	var best: SubstationRelay = null
	var best_distance := INF
	var reference := _player.global_position if is_instance_valid(_player) else global_position
	for relay in _relays:
		if not is_instance_valid(relay) or not relay.is_energized():
			continue
		var distance := reference.distance_to(relay.global_position)
		if distance < best_distance:
			best_distance = distance
			best = relay
	return best


func _aim_toward_player(origin: Vector2) -> Vector2:
	if not is_instance_valid(_player):
		return Vector2.LEFT
	var direction := (_player.global_position + Vector2(0.0, -38.0) - origin).normalized()
	return Vector2.LEFT if direction.is_zero_approx() else direction


func _apply_beam_damage() -> void:
	if _beam_damage_applied:
		return
	var player_rect := _player_rect()
	if player_rect.size == Vector2.ZERO:
		return
	if _beam_overlaps_rect(player_rect):
		_beam_damage_applied = true
		_player.take_damage(attack_damage, self)


## Teste contínuo (eixos separadores) entre o retângulo do jogador e a faixa desenhada
## do feixe: retângulo orientado de pontas retas com meia-largura BEAM_HALF_WIDTH.
func _beam_overlaps_rect(rect: Rect2) -> bool:
	var axis := _beam_end - _beam_start
	var length := axis.length()
	if length <= 0.001:
		return false
	var direction := axis / length
	var normal := Vector2(-direction.y, direction.x)
	var beam_center := (_beam_start + _beam_end) * 0.5
	var beam_extents := Vector2(length * 0.5, BEAM_HALF_WIDTH)
	var rect_center := rect.get_center()
	var rect_extents := rect.size * 0.5
	var offset := rect_center - beam_center
	var beam_axes := [direction, normal]
	for world_axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var beam_radius := absf(direction.dot(world_axis)) * beam_extents.x + absf(normal.dot(world_axis)) * beam_extents.y
		var rect_radius := absf(world_axis.x) * rect_extents.x + absf(world_axis.y) * rect_extents.y
		if absf(offset.dot(world_axis)) > beam_radius + rect_radius:
			return false
	for index in 2:
		var beam_axis: Vector2 = beam_axes[index]
		var rect_radius := absf(beam_axis.x) * rect_extents.x + absf(beam_axis.y) * rect_extents.y
		if absf(offset.dot(beam_axis)) > beam_extents[index] + rect_radius:
			return false
	return true


func _release_claw_waves() -> void:
	GameAudio.play_world(&"enemy_melee", global_position, 1500.0, 0.0, self)
	for direction: float in [-1.0, 1.0]:
		_waves.append({
			"x": global_position.x + direction * WAVE_START_OFFSET,
			"dir": direction,
			"hit": false,
		})


func _update_waves(delta: float) -> void:
	if _waves.is_empty():
		return
	var player_rect := _player_rect()
	var remaining: Array[Dictionary] = []
	for wave in _waves:
		var x: float = float(wave["x"]) + float(wave["dir"]) * WAVE_SPEED * delta
		wave["x"] = x
		if x < ARENA_LEFT or x > ARENA_RIGHT:
			continue
		if not bool(wave["hit"]) and player_rect.size != Vector2.ZERO:
			var wave_rect := Rect2(x - WAVE_HALF_WIDTH, _floor_y - WAVE_HEIGHT, WAVE_HALF_WIDTH * 2.0, WAVE_HEIGHT)
			if wave_rect.intersects(player_rect):
				wave["hit"] = true
				_player.take_damage(attack_damage, self)
		remaining.append(wave)
	_waves = remaining


func _fire_sparks() -> void:
	var parent := get_tree().get_first_node_in_group("hostile_projectile_container")
	if parent == null:
		parent = get_parent()
	if parent == null:
		return
	var origin := global_position + CORE_OFFSET
	for angle: float in SPARK_ANGLES:
		var spark := PROJECTILE_SCENE.instantiate() as HostileRivet
		if spark == null:
			continue
		parent.add_child(spark)
		var direction := _spark_aim.rotated(angle)
		spark.global_position = origin + direction * 70.0
		spark.launch(direction, self, SPARK_SPEED, attack_damage, SPARK_LIFETIME)
		_owned_sparks.append(spark)
		spark.finished.connect(_on_spark_finished.bind(spark), CONNECT_ONE_SHOT)


func _on_spark_finished(_reason: String, spark: HostileRivet) -> void:
	_owned_sparks.erase(spark)


func _cancel_owned_sparks() -> void:
	for spark in _owned_sparks:
		if not is_instance_valid(spark):
			continue
		spark.request_stop_sweep()
		spark.hide()
		spark.call_deferred("cancel")
	_owned_sparks.clear()


func _finish_attack() -> void:
	_state = State.RECOVERY
	_state_remaining = RECOVERY_DURATION_PHASE_TWO if _phase_two else RECOVERY_DURATION


func _walk(delta: float) -> void:
	var next_x := global_position.x + _walk_direction * WALK_SPEED * delta
	if next_x <= WALK_LEFT_LIMIT or next_x >= WALK_RIGHT_LIMIT:
		_walk_direction *= -1.0
		next_x = clampf(next_x, WALK_LEFT_LIMIT, WALK_RIGHT_LIMIT)
	# Não avança sobre o jogador no piso para não empurrá-lo contra a carcaça.
	if is_instance_valid(_player) and absf(_player.global_position.y - _floor_y) < 80.0:
		var gap_now := absf(_player.global_position.x - global_position.x)
		var gap_next := absf(_player.global_position.x - next_x)
		if gap_next < PLAYER_KEEP_AWAY and gap_next < gap_now:
			_walk_direction *= -1.0
			velocity = Vector2.ZERO
			return
	velocity = Vector2((next_x - global_position.x) / maxf(delta, 0.0001), 0.0)
	global_position.x = next_x


func _player_rect() -> Rect2:
	if not is_instance_valid(_player) or _player.is_dead:
		return Rect2()
	var collider := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collider == null or collider.shape == null or collider.disabled:
		return Rect2()
	return collider.global_transform * collider.shape.get_rect()


func _update_animation() -> void:
	if not is_instance_valid(_body_sprite):
		return
	var desired: StringName = &"idle"
	match _state:
		State.OVERLOAD, State.PHASE_TRANSITION:
			desired = &"hit_disabled"
		State.BEAM_WARNING, State.BEAM_ACTIVE, State.CLAW_WARNING, State.SPARK_WARNING:
			desired = &"telegraph"
		State.IDLE, State.RECOVERY:
			desired = &"walk" if not is_zero_approx(velocity.x) else &"idle"
	if _body_sprite.animation != desired:
		_body_sprite.play(desired)


func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var specs := [
		[&"idle", ROW_IDLE, true, 0.2],
		[&"walk", ROW_WALK, true, 0.16],
		[&"telegraph", ROW_TELEGRAPH, false, 0.16],
		[&"hit_disabled", ROW_HIT, true, 0.14],
	]
	for spec: Array in specs:
		var animation: StringName = spec[0]
		frames.add_animation(animation)
		frames.set_animation_loop(animation, bool(spec[2]))
		frames.set_animation_speed(animation, 1.0)
		for column in 4:
			var region := AtlasTexture.new()
			region.atlas = ATLAS
			region.region = Rect2(column * FRAME_SIZE, int(spec[1]) * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
			region.filter_clip = true
			frames.add_frame(animation, region, float(spec[3]))
	return frames


func _draw() -> void:
	var pulse := (sin(float(Time.get_ticks_msec()) * 0.014) + 1.0) * 0.5
	if _state == State.BEAM_WARNING:
		draw_line(to_local(_beam_start), to_local(_beam_end), Color(1.0, 0.6, 0.25, lerpf(0.45, 0.9, pulse)), 2.0, true)
	elif _state == State.BEAM_ACTIVE:
		draw_line(to_local(_beam_start), to_local(_beam_end), Color(0.55, 0.85, 1.0, 0.45), BEAM_HALF_WIDTH * 2.0, true)
		draw_line(to_local(_beam_start), to_local(_beam_end), Color(0.95, 0.98, 1.0, 0.95), 4.0, true)
	elif _state == State.CLAW_WARNING:
		var band := Rect2(to_local(Vector2(ARENA_LEFT, _floor_y - WAVE_HEIGHT)), Vector2(ARENA_RIGHT - ARENA_LEFT, WAVE_HEIGHT))
		draw_rect(band, Color(1.0, 0.45, 0.2, lerpf(0.08, 0.18, pulse)), true)
		draw_rect(band, Color(1.0, 0.55, 0.25, lerpf(0.5, 0.9, pulse)), false, 2.0)
	elif _state == State.SPARK_WARNING:
		var origin := CORE_OFFSET
		for angle: float in SPARK_ANGLES:
			draw_line(origin, origin + _spark_aim.rotated(angle) * 220.0, Color(1.0, 0.55, 0.25, 0.6), 2.0, true)

	for wave in _waves:
		var base := to_local(Vector2(float(wave["x"]), _floor_y))
		var points := PackedVector2Array()
		for index in 7:
			var y := -float(index) * WAVE_HEIGHT / 6.0
			var x := (WAVE_HALF_WIDTH - 1.5) * (1.0 if index % 2 == 0 else -1.0)
			points.append(base + Vector2(x, y))
		draw_polyline(points, Color(0.6, 0.88, 1.0, 0.9), 3.0, true)
		draw_polyline(points, Color(1.0, 1.0, 1.0, 0.95), 1.0, true)

	if _state == State.OVERLOAD:
		draw_arc(CORE_OFFSET, 46.0 + pulse * 4.0, 0.0, TAU, 32, Color(1.0, 0.62, 0.25, 0.85), 3.0)
	elif not _defeated_emitted:
		draw_arc(CORE_OFFSET, 92.0, 0.0, TAU, 40, Color(0.5, 0.85, 1.0, lerpf(0.12, 0.3, pulse)), 2.0)

	if _hint_remaining > 0.0:
		var font := ThemeDB.fallback_font
		var font_size := 16
		var text_width := font.get_string_size(_hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var text_position := Vector2(-text_width * 0.5, CROWN_OFFSET.y - 18.0)
		var alpha := clampf(_hint_remaining / 0.4, 0.0, 1.0)
		draw_string_outline(font, text_position, _hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0.05, 0.07, 0.1, alpha))
		draw_string(font, text_position, _hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.86, 0.6, alpha))
