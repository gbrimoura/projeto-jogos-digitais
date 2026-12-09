@tool
extends Node2D

const SOURCE_TILE_SIZE: float = 32.0
const WORLD_SCALE: float = 2.0
const WORLD_TILE_SIZE: float = SOURCE_TILE_SIZE * WORLD_SCALE
const MIN_REMAINDER: float = 0.001
const FACTORY_TILESET: TileSet = preload("res://resources/environment/factory_tileset_v2.tres")
## Atlas 7×4 da Subestação: linha 0 borda, linhas 1–2 face, linha 3 acabamento;
## colunas 0 e 6 são tampas e 1–5 miolos.
const SUBSTATION_ATLAS: Texture2D = preload("res://assets/floor2/environment/estrutura.png")
const SUBSTATION_RIGHT_COLUMN: int = 6
const SUBSTATION_PLATFORM_SOURCE_HEIGHT: float = 12.0

enum SurfaceStyle { PLATFORM, BLOCK }

@export var surface_seed: int = 0
@export var substation_theme: bool = false:
	set(value):
		substation_theme = value
		if is_inside_tree():
			queue_redraw()
@export var surface_index: int = 0

@export var surface_size: Vector2 = Vector2(220.0, 24.0):
	set(value):
		surface_size = Vector2(maxf(value.x, 0.0), maxf(value.y, 0.0))
		if is_inside_tree():
			queue_redraw()

@export_enum("Platform", "Block") var surface_style: int = SurfaceStyle.PLATFORM:
	set(value):
		surface_style = clampi(value, SurfaceStyle.PLATFORM, SurfaceStyle.BLOCK)
		if is_inside_tree():
			queue_redraw()

@export var opening_center_x: float = 0.0:
	set(value):
		opening_center_x = value
		queue_redraw()
@export var opening_width: float = 0.0:
	set(value):
		opening_width = maxf(value, 0.0)
		queue_redraw()
@export var opening_enabled: bool = false:
	set(value):
		opening_enabled = value
		queue_redraw()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func set_distribution(seed: int, index: int) -> void:
	surface_seed = seed
	surface_index = maxi(index, 0)
	queue_redraw()
func _draw() -> void:
	if surface_size.x <= 0.0 or surface_size.y <= 0.0:
		return
	var atlas: Texture2D = SUBSTATION_ATLAS
	if not substation_theme:
		var atlas_source: TileSetAtlasSource = FACTORY_TILESET.get_source(0) as TileSetAtlasSource
		if atlas_source == null:
			return
		atlas = atlas_source.texture
	if atlas == null:
		return
	if not opening_enabled or opening_width <= 0.0:
		_draw_interval(atlas, 0.0, surface_size.x)
		return
	var half_width := surface_size.x * 0.5
	var left_edge := clampf(opening_center_x - opening_width * 0.5, -half_width, half_width)
	var right_edge := clampf(opening_center_x + opening_width * 0.5, -half_width, half_width)
	var left_width := left_edge + half_width
	var right_width := half_width - right_edge
	if left_width > MIN_REMAINDER:
		_draw_interval(atlas, -half_width + left_width * 0.5, left_width)
	if right_width > MIN_REMAINDER:
		_draw_interval(atlas, right_edge + right_width * 0.5, right_width)

func _draw_interval(atlas: Texture2D, center_x: float, width: float) -> void:
	draw_set_transform(Vector2(center_x, 0.0), 0.0, Vector2.ONE)
	if surface_style == SurfaceStyle.BLOCK:
		_draw_block(atlas, width, surface_size.y)
	else:
		_draw_platform(atlas, width, surface_size.y)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _right_column() -> int:
	return SUBSTATION_RIGHT_COLUMN if substation_theme else 2

func _draw_platform(atlas: Texture2D, width: float, height: float) -> void:
	var source_height: float = minf(SOURCE_TILE_SIZE, height / WORLD_SCALE)
	if substation_theme:
		# A faixa superior de 12 px da borda serve de plataforma fina.
		var lip_height: float = minf(source_height, SUBSTATION_PLATFORM_SOURCE_HEIGHT)
		_draw_triplet(atlas, 0.0, lip_height, -height * 0.5, width, 0, 1, _right_column())
		if source_height > lip_height:
			var trim_height: float = source_height - lip_height
			# Acabamento inferior alinhado à base da linha 3, como em _draw_block.
			_draw_triplet(
				atlas, 96.0 + SOURCE_TILE_SIZE - trim_height, trim_height, -height * 0.5 + lip_height * WORLD_SCALE,
				width, 0, 1, _right_column()
			)
		return
	_draw_triplet(atlas, 96.0, source_height, -height * 0.5, width, 0, 1, 2)

func _draw_block(atlas: Texture2D, width: float, height: float) -> void:
	var top_height: float = minf(WORLD_TILE_SIZE, height)
	var top_source_height: float = top_height / WORLD_SCALE
	var top_y: float = -height * 0.5
	var right_column := _right_column()
	_draw_triplet(atlas, 0.0, top_source_height, top_y, width, 0, 1, right_column)
	var remaining_height: float = height - top_height
	if remaining_height <= 0.0:
		return
	var bottom_height: float = minf(WORLD_TILE_SIZE, remaining_height)
	if remaining_height > WORLD_TILE_SIZE:
		var fill_height: float = remaining_height - WORLD_TILE_SIZE
		var fill_y: float = top_y + top_height
		var fill_row: int = 0
		while fill_height > MIN_REMAINDER:
			var slice_height: float = minf(WORLD_TILE_SIZE, fill_height)
			var fill_source_y: float = 32.0
			if substation_theme and fill_row % 2 == 1:
				fill_source_y = 64.0
			_draw_triplet(atlas, fill_source_y, slice_height / WORLD_SCALE, fill_y, width, 0, 1, right_column)
			fill_y += slice_height
			fill_height -= slice_height
			fill_row += 1
		bottom_height = WORLD_TILE_SIZE
	var bottom_source_height: float = bottom_height / WORLD_SCALE
	var bottom_row_y: float = 96.0 if substation_theme else 64.0
	var bottom_source_y: float = bottom_row_y + SOURCE_TILE_SIZE - bottom_source_height
	var bottom_y: float = height * 0.5 - bottom_height
	_draw_triplet(atlas, bottom_source_y, bottom_source_height, bottom_y, width, 0, 1, right_column)

func _draw_triplet(
	atlas: Texture2D,
	source_y: float,
	source_height: float,
	destination_y: float,
	width: float,
	left_column: int,
	middle_column: int,
	right_column: int
) -> void:
	if width <= 0.0 or source_height <= 0.0:
		return
	var half_width: float = width * 0.5
	var source_cap_width: float = minf(SOURCE_TILE_SIZE, width / (WORLD_SCALE * 2.0))
	var destination_cap_width: float = source_cap_width * WORLD_SCALE
	var destination_rect: Rect2
	var source_rect: Rect2
	if destination_cap_width > 0.0:
		destination_rect = Rect2(Vector2(-half_width, destination_y), Vector2(destination_cap_width, source_height * WORLD_SCALE))
		source_rect = Rect2(Vector2(float(left_column) * SOURCE_TILE_SIZE, source_y), Vector2(source_cap_width, source_height))
		draw_texture_rect_region(atlas, destination_rect, source_rect, Color.WHITE)
		destination_rect = Rect2(Vector2(half_width - destination_cap_width, destination_y), Vector2(destination_cap_width, source_height * WORLD_SCALE))
		source_rect = Rect2(Vector2(float(right_column) * SOURCE_TILE_SIZE + SOURCE_TILE_SIZE - source_cap_width, source_y), Vector2(source_cap_width, source_height))
		draw_texture_rect_region(atlas, destination_rect, source_rect, Color.WHITE)
	var middle_start: float = -half_width + destination_cap_width
	var middle_end: float = half_width - destination_cap_width
	var cursor: float = middle_start
	var row_index: int = clampi(int(source_y / SOURCE_TILE_SIZE), 0, 3)
	var segment_index: int = 0
	var previous_alternate: int = -1
	while cursor < middle_end - MIN_REMAINDER:
		var remaining_middle: float = middle_end - cursor
		var source_middle_width: float = minf(SOURCE_TILE_SIZE, remaining_middle / WORLD_SCALE)
		if source_middle_width <= 0.0:
			break
		var destination_middle_width: float = source_middle_width * WORLD_SCALE
		destination_rect = Rect2(Vector2(cursor, destination_y), Vector2(destination_middle_width, source_height * WORLD_SCALE))
		var selected_middle_column: int = _middle_column_for_segment(row_index, segment_index, previous_alternate, middle_column)
		source_rect = Rect2(Vector2(float(selected_middle_column) * SOURCE_TILE_SIZE, source_y), Vector2(source_middle_width, source_height))
		var alternate_base: int = 2 if substation_theme else 4
		previous_alternate = selected_middle_column - alternate_base if selected_middle_column >= alternate_base else -1
		draw_texture_rect_region(atlas, destination_rect, source_rect, Color.WHITE)
		cursor += destination_middle_width
		segment_index += 1

func _middle_column_for_segment(row_index: int, segment_index: int, previous_alternate: int, fallback_column: int) -> int:
	const PRIME: int = 2147483647
	var mixed_seed: int = surface_seed % PRIME
	if mixed_seed < 0:
		mixed_seed += PRIME
	mixed_seed = (mixed_seed * 48271 + (surface_index + 1) * 69621 + 1) % PRIME
	mixed_seed = (mixed_seed * 48271 + (row_index + 1) * 7919 + (segment_index + 1) * 104729) % PRIME
	var bucket: int = mixed_seed % 16
	if bucket < 10:
		return fallback_column
	if substation_theme:
		# Miolos alternativos 2–5 da Subestação.
		var substation_alternate: int = (bucket - 10) % 4
		if substation_alternate == previous_alternate:
			substation_alternate = (substation_alternate + 1) % 4
		return 2 + substation_alternate
	var alternate_index: int = int((bucket - 10) / 2)
	if alternate_index == previous_alternate:
		alternate_index = (alternate_index + 1) % 3
	return 4 + alternate_index


