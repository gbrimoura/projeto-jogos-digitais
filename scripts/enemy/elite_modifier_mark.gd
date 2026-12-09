extends Node2D

const PANEL: Color = Color("#17283a")
const OUTLINE: Color = Color("#e8d8b5")
const GOLD: Color = Color("#d2a75c")
const CYAN: Color = Color("#52bac7")
const RED: Color = Color("#e86b69")
const PALE: Color = Color("#f3e2bd")

var _modifier: StringName = &""
var _armor_charged: bool = true


func configure(modifier: StringName) -> void:
	_modifier = modifier
	queue_redraw()


func set_armor_charged(charged: bool) -> void:
	_armor_charged = charged
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-8.0, -8.0, 16.0, 16.0), PANEL, true)
	var accent := _accent_color()
	if _modifier == &"armored" and not _armor_charged:
		accent = Color("#66717b")
	draw_rect(Rect2(-8.0, -8.0, 16.0, 16.0), accent, false, 1.0)
	draw_rect(Rect2(-6.0, -6.0, 12.0, 12.0), OUTLINE, false, 1.0)
	match _modifier:
		&"armored":
			var shield := PackedVector2Array([
				Vector2(-4.0, -4.0), Vector2(4.0, -4.0), Vector2(4.0, 1.0),
				Vector2(0.0, 5.0), Vector2(-4.0, 1.0),
			])
			draw_colored_polygon(shield, accent)
			draw_line(Vector2(0.0, -2.0), Vector2(0.0, 2.0), PANEL, 1.0, false)
		&"accelerated":
			draw_rect(Rect2(-5.0, -4.0, 5.0, 2.0), CYAN, true)
			draw_rect(Rect2(-4.0, 0.0, 5.0, 2.0), CYAN, true)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0.0, -5.0), Vector2(5.0, 0.0), Vector2(0.0, 5.0),
				Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(-1.0, -1.0),
			]), CYAN)
		&"explosive":
			draw_rect(Rect2(-2.0, -2.0, 4.0, 4.0), RED, true)
			draw_line(Vector2(0.0, -6.0), Vector2(0.0, -3.0), PALE, 1.0, false)
			draw_line(Vector2(0.0, 3.0), Vector2(0.0, 6.0), PALE, 1.0, false)
			draw_line(Vector2(-6.0, 0.0), Vector2(-3.0, 0.0), PALE, 1.0, false)
			draw_line(Vector2(3.0, 0.0), Vector2(6.0, 0.0), PALE, 1.0, false)
			draw_line(Vector2(-4.0, -4.0), Vector2(-2.0, -2.0), PALE, 1.0, false)
			draw_line(Vector2(2.0, 2.0), Vector2(4.0, 4.0), PALE, 1.0, false)
			draw_line(Vector2(4.0, -4.0), Vector2(2.0, -2.0), PALE, 1.0, false)
			draw_line(Vector2(-2.0, 2.0), Vector2(-4.0, 4.0), PALE, 1.0, false)
		&"robust":
			draw_rect(Rect2(-2.0, -5.0, 4.0, 10.0), GOLD, true)
			draw_rect(Rect2(-5.0, -2.0, 10.0, 4.0), GOLD, true)


func _accent_color() -> Color:
	match _modifier:
		&"armored": return GOLD
		&"accelerated": return CYAN
		&"explosive": return RED
		&"robust": return PALE
	return OUTLINE
