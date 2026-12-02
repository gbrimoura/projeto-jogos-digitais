class_name PixelBitmapText
extends "res://scripts/ui/hud/bitmap_text.gd"

@export_range(1, 4, 1) var pixel_scale: int = 1:
	set(value):
		pixel_scale = maxi(value, 1)
		update_minimum_size()
		queue_redraw()
@export var outline_color: Color = Color("#0C1720"):
	set(value):
		outline_color = value
		queue_redraw()
@export_range(0, 2, 1) var outline_size: int = 0:
	set(value):
		outline_size = maxi(value, 0)
		update_minimum_size()
		queue_redraw()

static func create_label(
	value: String, color: Color, scale_pixels: int = 1, centered: bool = false,
	right_aligned: bool = false
) -> Control:
	var label := PixelBitmapText.new()
	label.set_pixel_text(value)
	label.font_color = color
	label.pixel_scale = scale_pixels
	label.center_text = centered
	label.right_align = right_aligned
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _ready() -> void:
	super._ready()
	update_minimum_size()

func set_pixel_text(value: String) -> void:
	text = value
	update_minimum_size()
	queue_redraw()

func is_bitmap_ready() -> bool:
	if _font_atlas == null or _glyphs.is_empty() or _advance <= 0 or _line_height <= 0:
		return false
	for source_line: String in text.replace("—", "-").replace("–", "-").split("\n"):
		var normalized_line := _normalize_line(source_line)
		for index: int in range(normalized_line.length()):
			if not _glyphs.has(normalized_line.substr(index, 1)):
				return false
	return true

func _get_minimum_size() -> Vector2:
	var max_chars := 0
	for source_line: String in text.replace("—", "-").replace("–", "-").split("\n"):
		max_chars = maxi(max_chars, _normalize_line(source_line).length())
	return Vector2(
		float(max_chars * _advance * pixel_scale + outline_size * 2),
		float(_line_height * maxi(max_lines, 1) * pixel_scale + outline_size * 2)
	)

func _draw() -> void:
	if _font_atlas == null or _glyphs.is_empty() or _advance <= 0 or _line_height <= 0:
		return
	var lines := _make_pixel_lines()
	if outline_size > 0 and outline_color.a > 0.0:
		for offset_y: int in range(-outline_size, outline_size + 1):
			for offset_x: int in range(-outline_size, outline_size + 1):
				if offset_x == 0 and offset_y == 0:
					continue
				_draw_lines(lines, outline_color, Vector2(offset_x, offset_y))
	_draw_lines(lines, font_color, Vector2.ZERO)

func _make_pixel_lines() -> Array[String]:
	var result: Array[String] = []
	var content_width := maxf(size.x - float(outline_size * 2), 0.0)
	var max_chars := int(floor(content_width / float(_advance * pixel_scale)))
	if max_chars <= 0:
		return result
	var source_lines: PackedStringArray = text.replace("—", "-").replace("–", "-").split("\n")
	for source_line: String in source_lines:
		var line := _normalize_line(source_line)
		if line.length() > max_chars:
			line = line.substr(0, max_chars)
			if max_chars > 1 and not line.ends_with("-"):
				line = line.substr(0, max_chars - 1) + "-"
		result.append(line)
		if result.size() >= max_lines:
			break
	return result

func _draw_lines(lines: Array[String], color: Color, offset: Vector2) -> void:
	for line_index: int in range(lines.size()):
		var line: String = lines[line_index]
		var line_width := float(line.length() * _advance * pixel_scale)
		var content_width := maxf(size.x - float(outline_size * 2), 0.0)
		var line_x := 0.0
		if center_text:
			line_x = floorf((content_width - line_width) * 0.5)
		elif right_align:
			line_x = floorf(content_width - line_width)
		for char_index: int in range(line.length()):
			var character: String = line.substr(char_index, 1)
			var glyph_variant: Variant = _glyphs.get(character, null)
			if glyph_variant == null:
				if not _warned_missing_glyph:
					push_warning("Fonte bitmap do HUD sem glifo para: %s" % character)
					_warned_missing_glyph = true
				glyph_variant = _glyphs.get(" ", {})
			if typeof(glyph_variant) != TYPE_DICTIONARY:
				continue
			var glyph_data: Dictionary = glyph_variant as Dictionary
			var source_rect: Rect2i = glyph_data.get("rect", Rect2i())
			var source := Rect2(Vector2(source_rect.position), Vector2(source_rect.size))
			var destination := Rect2(
				Vector2(
					line_x + float(char_index * _advance * pixel_scale) + float(outline_size),
					float(line_index * _line_height * pixel_scale + outline_size)
				) + offset,
				Vector2(source_rect.size * pixel_scale)
			)
			draw_texture_rect_region(_font_atlas, destination, source, color)
