class_name SubstationRelay
extends StaticBody2D

## Relé de isolador da arena do Regente de Cobre. Um acerto da bola ou de uma faísca
## devolvida desarma o relé; o Regente decide quando ele volta a energizar.

signal tripped(relay: SubstationRelay)
signal energized(relay: SubstationRelay)

enum RelayState { ENERGIZED, TRIPPED, ARMING, OFFLINE }

const DETAILS_ATLAS: Texture2D = preload("res://assets/floor2/environment/detalhes.png")
## Banco de isoladores (linha 0, coluna 0 de detalhes.png).
const ISOLATOR_REGION: Rect2 = Rect2(0, 0, 32, 32)
const LAMP_OFFSET: Vector2 = Vector2(0.0, -40.0)
## Aviso de rearme automático; ocupa o fim do prazo pedido pelo Regente.
const AUTO_REARM_WARNING: float = 0.6

var state: RelayState = RelayState.ENERGIZED
var _arming_remaining: float = 0.0
var _auto_rearm_remaining: float = 0.0
var _trip_flash_remaining: float = 0.0

func _ready() -> void:
	add_to_group("damageable")
	add_to_group("substation_relay")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func is_energized() -> bool:
	return state == RelayState.ENERGIZED

func is_tripped() -> bool:
	return state == RelayState.TRIPPED

func take_damage(amount: int, source: Node = null) -> bool:
	if state != RelayState.ENERGIZED or amount <= 0:
		return false
	var from_ball := source is RicochetBall
	var from_returned_spark := source != null and source.is_in_group("player")
	if not from_ball and not from_returned_spark:
		return false
	state = RelayState.TRIPPED
	_auto_rearm_remaining = 0.0
	_trip_flash_remaining = 0.22
	# O som de acerto aceito fica com a bola ou a faísca, como nos demais alvos.
	tripped.emit(self)
	queue_redraw()
	return true

## Reenergiza depois de um aviso visível; durante o aviso o relé não aceita acertos.
func begin_arming(duration: float) -> void:
	if state == RelayState.OFFLINE:
		return
	state = RelayState.ARMING
	_auto_rearm_remaining = 0.0
	_arming_remaining = maxf(duration, 0.0)
	if _arming_remaining <= 0.0:
		_finish_arming()
	queue_redraw()

## Fase 2: um relé desarmado volta a energizar `seconds` depois, contando o aviso.
func schedule_auto_rearm(seconds: float) -> void:
	if state != RelayState.TRIPPED:
		return
	if seconds <= AUTO_REARM_WARNING:
		begin_arming(seconds)
		return
	_auto_rearm_remaining = seconds - AUTO_REARM_WARNING

func has_auto_rearm() -> bool:
	return _auto_rearm_remaining > 0.0

func cancel_auto_rearm() -> void:
	_auto_rearm_remaining = 0.0

func shutdown() -> void:
	state = RelayState.OFFLINE
	_arming_remaining = 0.0
	_auto_rearm_remaining = 0.0
	# Desligado, o relé deixa de ser alvo e de bloquear o jogador.
	remove_from_group("damageable")
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null:
		shape.set_deferred("disabled", true)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if _trip_flash_remaining > 0.0:
		_trip_flash_remaining = maxf(_trip_flash_remaining - delta, 0.0)
	match state:
		RelayState.ARMING:
			_arming_remaining = maxf(_arming_remaining - delta, 0.0)
			if _arming_remaining <= 0.0:
				_finish_arming()
		RelayState.TRIPPED:
			if _auto_rearm_remaining > 0.0:
				_auto_rearm_remaining = maxf(_auto_rearm_remaining - delta, 0.0)
				if _auto_rearm_remaining <= 0.0:
					begin_arming(AUTO_REARM_WARNING)
	queue_redraw()

func _finish_arming() -> void:
	state = RelayState.ENERGIZED
	_arming_remaining = 0.0
	energized.emit(self)

func _draw() -> void:
	draw_texture_rect_region(DETAILS_ATLAS, Rect2(Vector2(-32.0, -32.0), Vector2(64.0, 64.0)), ISOLATOR_REGION)
	var pulse := (sin(float(Time.get_ticks_msec()) * 0.012) + 1.0) * 0.5
	match state:
		RelayState.ENERGIZED:
			draw_circle(LAMP_OFFSET, 7.0, Color(1.0, 0.62, 0.22, 0.95))
			draw_arc(Vector2.ZERO, 30.0 + pulse * 3.0, 0.0, TAU, 28, Color(1.0, 0.7, 0.3, lerpf(0.35, 0.7, pulse)), 2.0)
		RelayState.ARMING:
			var blink := int(Time.get_ticks_msec() / 90) % 2 == 0
			draw_circle(LAMP_OFFSET, 7.0, Color(1.0, 0.85, 0.4, 0.95) if blink else Color(0.25, 0.2, 0.16, 0.9))
			draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 28, Color(1.0, 0.85, 0.45, 0.55 if blink else 0.15), 2.0)
		RelayState.TRIPPED:
			draw_circle(LAMP_OFFSET, 7.0, Color(0.24, 0.28, 0.32, 0.95))
			if _trip_flash_remaining > 0.0:
				draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 28, Color(0.85, 0.95, 1.0, _trip_flash_remaining / 0.22), 3.0)
		RelayState.OFFLINE:
			draw_circle(LAMP_OFFSET, 7.0, Color(0.14, 0.16, 0.18, 0.95))
