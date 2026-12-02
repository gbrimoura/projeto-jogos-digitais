extends PanelContainer

signal closed

const UpgradeCatalog = preload("res://scripts/progression/upgrade_catalog.gd")
const ShopItemCatalog = preload("res://scripts/progression/shop_item_catalog.gd")
const WorkshopSave = preload("res://scripts/progression/workshop_save.gd")

var _close_button: Button
var _scroll: ScrollContainer
var _content: VBoxContainer

func _ready() -> void:
	name = "UpgradeIndex"
	position = Vector2(232.0, 24.0)
	size = Vector2(332.0, 276.0)
	custom_minimum_size = size
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#0C1B29")
	panel_style.border_color = Color("#D2A75C")
	panel_style.set_border_width_all(2)
	panel_style.content_margin_left = 10.0
	panel_style.content_margin_right = 10.0
	panel_style.content_margin_top = 8.0
	panel_style.content_margin_bottom = 8.0
	add_theme_stylebox_override("panel", panel_style)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := _label("ÍNDICE DE UPGRADES", 14, Color("#D2A75C"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_close_button = Button.new()
	_close_button.text = "FECHAR  [ESC]"
	_close_button.custom_minimum_size = Vector2(82.0, 24.0)
	_close_button.pressed.connect(_request_close)
	header.add_child(_close_button)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size.y = 224.0
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.focus_mode = Control.FOCUS_ALL
	layout.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	_scroll.add_child(_content)
	_populate()

func show_index() -> void:
	show()
	if is_instance_valid(_close_button):
		_close_button.grab_focus()

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _populate() -> void:
	_append_section("CARTAS DA RUN")
	for definition: UpgradeDefinitionResource in UpgradeCatalog.definitions():
		var cap: int = UpgradeCatalog.max_rank_for(definition.upgrade_id)
		var detail: String = definition.description.strip_edges()
		var effect: String = UpgradeCatalog.effect_summary(definition.upgrade_id, 0, 1)
		if not effect.is_empty():
			if not detail.is_empty():
				detail += "\n"
			detail += "N1 · " + effect
		if not definition.required_upgrades.is_empty():
			var requirements: Array[String] = []
			for required_id in definition.required_upgrades:
				var required: UpgradeDefinitionResource = UpgradeCatalog.definition_for(StringName(required_id))
				requirements.append(required.title if required != null else String(required_id))
			detail += "\nRequer " + ", ".join(requirements)
		_append_entry("%s  ·  N1–N%d" % [definition.title, cap], detail)

	_append_section("ITENS DA LOJA")
	for item_id: StringName in ShopItemCatalog.known_item_ids():
		var detail: String = ShopItemCatalog.description(item_id)
		var topics: PackedStringArray = ShopItemCatalog.topics(item_id)
		if not topics.is_empty():
			detail += "\n" + " · ".join(topics)
		_append_entry("%s  ·  até N%d" % [ShopItemCatalog.display_name(item_id), ShopItemCatalog.max_level_for(item_id)], detail)

	_append_section("MELHORIAS PERMANENTES")
	_append_entry("REFORÇO DE ESTRUTURA  ·  N1–N2", "+1 de vida inicial e máxima por nível. Custos %d e %d marcas." % [WorkshopSave.price_for(0), WorkshopSave.price_for(1)])
	_append_entry("BOLSA DE SUCATA  ·  N1–N2", "+2 de sucata inicial por nível. Custos %d e %d marcas." % [WorkshopSave.price_for(0), WorkshopSave.price_for(1)])

func _append_section(text: String) -> void:
	var label := _label(text, 12, Color("#D2A75C"))
	_content.add_child(label)

func _append_entry(title_text: String, detail_text: String) -> void:
	var entry := VBoxContainer.new()
	entry.add_theme_constant_override("separation", 2)
	_content.add_child(entry)
	entry.add_child(_label(title_text, 11, Color("#F2E9D6")))
	if not detail_text.is_empty():
		entry.add_child(_label(detail_text, 10, Color("#AEBBC0")))
	var divider := ColorRect.new()
	divider.color = Color("#405962")
	divider.custom_minimum_size.y = 1.0
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(divider)

func _input(event: InputEvent) -> void:
	if not visible or event is not InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var line_step: int = 32
	var page_step: int = maxi(int(_scroll.size.y) - line_step, line_step)
	match key_event.keycode:
		KEY_DOWN:
			_scroll.scroll_vertical += line_step
		KEY_UP:
			_scroll.scroll_vertical -= line_step
		KEY_PAGEDOWN:
			_scroll.scroll_vertical += page_step
		KEY_PAGEUP:
			_scroll.scroll_vertical -= page_step
		KEY_HOME:
			_scroll.scroll_vertical = 0
		KEY_END:
			_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
		_:
			return
	get_viewport().set_input_as_handled()
func _request_close() -> void:
	hide()
	closed.emit()