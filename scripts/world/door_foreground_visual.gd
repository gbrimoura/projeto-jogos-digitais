@tool
extends Node2D

const SHADOW := Color("#302D2A")
const METAL_DARK := Color("#5B5249")
const METAL := Color("#756957")
const METAL_LIGHT := Color("#90816A")
const COPPER := Color("#70432C")
const AMBER := Color("#B78342")

var _show_shop_badge: bool = false
var _show_boss_badge: bool = false
var _badge_door_direction: Vector2i = Vector2i.ZERO

@export var flip_h: bool = false:
	set(value):
		flip_h = value
		queue_redraw()

@export var is_open: bool = false:
	set(value):
		is_open = value
		queue_redraw()

@export var aperture_size: Vector2 = Vector2(64.0, 128.0):
	set(value):
		aperture_size = Vector2(maxf(value.x, 64.0), maxf(value.y, 64.0))
		queue_redraw()

func _enter_tree() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func set_aperture_open(value: bool) -> void:
	is_open = value

func set_shop_badge(value: bool, direction: Vector2i) -> void:
	_show_shop_badge = value
	if value:
		_show_boss_badge = false
		_badge_door_direction = direction
	queue_redraw()

func set_boss_badge(value: bool, direction: Vector2i) -> void:
	_show_boss_badge = value
	if value:
		_show_shop_badge = false
		_badge_door_direction = direction
	queue_redraw()

func _draw() -> void:
	if flip_h:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))

	var half := aperture_size * 0.5
	var cap := minf(8.0, half.y)
	draw_rect(Rect2(-half.x, -half.y, 4.0, aperture_size.y), SHADOW)
	draw_rect(Rect2(half.x - 4.0, -half.y, 4.0, aperture_size.y), SHADOW)
	draw_rect(Rect2(-half.x, -half.y, aperture_size.x, 4.0), METAL_DARK)
	draw_rect(Rect2(-half.x + 4.0, -half.y + 2.0, aperture_size.x - 8.0, 2.0), METAL_LIGHT)
	draw_rect(Rect2(-half.x, half.y - cap, aperture_size.x, cap), METAL_DARK)
	draw_rect(Rect2(-half.x + 4.0, half.y - cap, aperture_size.x - 8.0, 2.0), METAL_LIGHT)
	draw_rect(Rect2(-half.x + 4.0, -half.y + 4.0, 2.0, aperture_size.y - 4.0 - cap), COPPER)
	draw_rect(Rect2(half.x - 6.0, -half.y + 4.0, 2.0, aperture_size.y - 4.0 - cap), METAL_DARK)

	if not is_open:
		var bar_count := maxi(3, floori(aperture_size.x / 18.0))
		var inner_width := aperture_size.x - 24.0
		for index in bar_count:
			var fraction := (float(index) + 0.5) / float(bar_count)
			var bar_x := snappedf(-inner_width * 0.5 + inner_width * fraction, 2.0)
			draw_rect(Rect2(bar_x - 2.0, -half.y + 10.0, 4.0, aperture_size.y - 20.0), METAL)
			draw_rect(Rect2(bar_x - 1.0, -half.y + 10.0, 1.0, aperture_size.y - 20.0), METAL_LIGHT)
		var rail_y := snappedf(-half.y + aperture_size.y * 0.33, 2.0)
		draw_rect(Rect2(-half.x + 10.0, rail_y, aperture_size.x - 20.0, 4.0), METAL_DARK)
		var second_rail_y := snappedf(rail_y + aperture_size.y * 0.36, 2.0)
		draw_rect(Rect2(-half.x + 10.0, second_rail_y, aperture_size.x - 20.0, 4.0), METAL_DARK)
		draw_rect(Rect2(half.x - 14.0, -8.0, 6.0, 16.0), METAL_DARK)
		draw_rect(Rect2(half.x - 12.0, -6.0, 2.0, 12.0), METAL_LIGHT)
		draw_rect(Rect2(half.x - 14.0, -2.0, 6.0, 4.0), COPPER)
		draw_rect(Rect2(half.x - 12.0, -2.0, 2.0, 4.0), AMBER)
	else:
		var rivet_y_values: Array[float] = [-half.y + 8.0, half.y - 10.0]
		for rivet_y in rivet_y_values:
			draw_rect(Rect2(-half.x + 6.0, rivet_y, 2.0, 2.0), AMBER)
			draw_rect(Rect2(half.x - 8.0, rivet_y, 2.0, 2.0), METAL_LIGHT)

	if flip_h:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _show_shop_badge:
		_draw_shop_badge(half, cap)
	elif _show_boss_badge:
		_draw_boss_badge(half, cap)

func _badge_center(half: Vector2, cap: float) -> Vector2:
	var center := Vector2(0.0, half.y - cap + 3.0 if _badge_door_direction == Vector2i.UP else -half.y + 2.0)
	if _badge_door_direction.x != 0:
		center = Vector2(-float(_badge_door_direction.x) * (half.x - 4.0), -half.y + 18.0)
	return center

func _draw_badge_plate(top_left: Vector2) -> void:
	draw_rect(Rect2(top_left, Vector2(24, 18)), Color("#1d2429"))
	draw_rect(Rect2(top_left, Vector2(24, 18)), METAL_LIGHT, false, 1.0)

func _draw_badge_rivets(top_left: Vector2) -> void:
	for x in [2, 20]:
		draw_rect(Rect2(top_left + Vector2(x, 8), Vector2(2, 2)), METAL_LIGHT)

func _draw_shop_badge(half: Vector2, cap: float) -> void:
	# Bolt the plate onto the room-facing rail. The ceiling hatch uses its bottom rail.
	var center := _badge_center(half, cap)
	var top_left := (center - Vector2(12, 9)).round()
	_draw_badge_plate(top_left)
	var brass := Color("#f0be73")
	draw_rect(Rect2(top_left + Vector2(9, 3), Vector2(6, 2)), brass)
	draw_rect(Rect2(top_left + Vector2(8, 5), Vector2(2, 2)), brass)
	draw_rect(Rect2(top_left + Vector2(14, 5), Vector2(2, 2)), brass)
	draw_rect(Rect2(top_left + Vector2(6, 7), Vector2(12, 2)), brass)
	draw_rect(Rect2(top_left + Vector2(7, 9), Vector2(10, 5)), brass)
	for x in [9, 12, 15]:
		draw_rect(Rect2(top_left + Vector2(x, 10), Vector2(1, 3)), COPPER)
	_draw_badge_rivets(top_left)

func _draw_boss_badge(half: Vector2, cap: float) -> void:
	# Use the store plate's room-facing mounting point and latched metal frame.
	var center := _badge_center(half, cap)
	var top_left := (center - Vector2(12, 9)).round()
	_draw_badge_plate(top_left)
	var brass := Color("#f0be73")
	draw_rect(Rect2(top_left + Vector2(9, 3), Vector2(6, 2)), brass)
	draw_rect(Rect2(top_left + Vector2(7, 5), Vector2(10, 2)), brass)
	draw_rect(Rect2(top_left + Vector2(6, 7), Vector2(12, 4)), brass)
	draw_rect(Rect2(top_left + Vector2(7, 11), Vector2(10, 2)), brass)
	draw_rect(Rect2(top_left + Vector2(8, 13), Vector2(8, 2)), brass)
	draw_rect(Rect2(top_left + Vector2(9, 15), Vector2(6, 1)), brass)
	var socket := Color("#1d2429")
	draw_rect(Rect2(top_left + Vector2(8, 8), Vector2(3, 3)), socket)
	draw_rect(Rect2(top_left + Vector2(13, 8), Vector2(3, 3)), socket)
	draw_rect(Rect2(top_left + Vector2(11, 11), Vector2(2, 1)), COPPER)
	draw_rect(Rect2(top_left + Vector2(12, 12), Vector2(1, 1)), COPPER)
	draw_rect(Rect2(top_left + Vector2(9, 13), Vector2(6, 2)), socket)
	for x in [10, 13]:
		draw_rect(Rect2(top_left + Vector2(x, 13), Vector2(1, 1)), brass)
	_draw_badge_rivets(top_left)
