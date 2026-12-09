class_name DialogueCutscene
extends CanvasLayer

signal finished(cutscene_id: StringName)

const DESIGN_SIZE: Vector2 = Vector2(576.0, 324.0)
const TYPEWRITER_SPEED: float = 38.0
const REGENTE_ATLAS_PATH: String = "res://assets/floor2/sprites/regente-de-cobre.png"
const PECUNIA_BODY_PATH: String = "res://assets/narrative/run_cutscenes/pecunia-stage.png"
const PECUNIA_PORTRAIT_PATH: String = "res://assets/narrative/run_cutscenes/pecunia-portrait.png"

@onready var _root: Control = $Root
@onready var _stage: Control = $Root/Stage
@onready var _background: Sprite2D = $Root/Stage/Background
@onready var _ampere: Sprite2D = $Root/Stage/Ampere
@onready var _faisca: Sprite2D = $Root/Stage/Faisca
@onready var _interlocutor: Sprite2D = $Root/Stage/Interlocutor
@onready var _radio: Node2D = $Root/Stage/Radio
@onready var _radio_portrait: Sprite2D = $Root/Stage/Radio/Portrait
@onready var _radio_static_a: ColorRect = $Root/Stage/Radio/StaticA
@onready var _radio_static_b: ColorRect = $Root/Stage/Radio/StaticB
@onready var _pecunia: Node2D = $Root/Stage/Pecunia
@onready var _pecunia_sprite: Sprite2D = $Root/Stage/Pecunia/Sprite
@onready var _dialogue_panel: Panel = $Root/Stage/DialoguePanel
@onready var _portrait: Sprite2D = $Root/Stage/DialoguePanel/Portrait
@onready var _speaker_label: Label = $Root/Stage/DialoguePanel/Speaker
@onready var _progress_label: Label = $Root/Stage/DialoguePanel/Progress
@onready var _dialogue_label: Label = $Root/Stage/DialoguePanel/Dialogue
@onready var _skip_button: Button = $Root/Stage/SkipButton
@onready var _intro_top_bar: ColorRect = $Root/Stage/IntroTopBar
@onready var _intro_bottom_bar: ColorRect = $Root/Stage/IntroBottomBar
@onready var _intro_title_card: Panel = $Root/Stage/IntroTitleCard
@onready var _intro_name: Label = $Root/Stage/IntroTitleCard/Name
@onready var _intro_epithet: Label = $Root/Stage/IntroTitleCard/Epithet

var _cutscene_data: Dictionary = {}
var _cutscene_id: StringName = &""
var _lines: Array = []
var _line_index: int = -1
var _line_text: String = ""
var _typed_characters: int = 0
var _typewriter_accumulator: float = 0.0
var _finishing: bool = false
var _finished_emitted: bool = false
var _elapsed: float = 0.0
var _intro_playing: bool = false
var _intro_started_elapsed: float = 0.0
var _intro_actor_key: StringName = &""
var _intro_target_position: Vector2 = Vector2(455.0, 184.0)
var _intro_tween: Tween
var _intro_shake_tween: Tween
var _intro_impact_played: bool = false
var _stage_base_position: Vector2 = Vector2.ZERO


func is_intro_playing() -> bool:
	return _intro_playing and not _finishing


func configure(cutscene_id: StringName, definition: Dictionary) -> void:
	_cutscene_id = cutscene_id
	_cutscene_data = definition.duplicate(true)
	var raw_lines: Variant = _cutscene_data.get("lines", [])
	if typeof(raw_lines) == TYPE_ARRAY:
		_lines = raw_lines as Array


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 350
	_root.process_mode = Node.PROCESS_MODE_ALWAYS
	_stage.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(_on_skip_button_pressed)
	_dialogue_panel.gui_input.connect(_on_dialogue_panel_gui_input)
	_root.gui_input.connect(_on_root_gui_input)
	_style_skip_button()
	_configure_background()
	_configure_stage_actors()
	_layout_stage()
	_root.resized.connect(_layout_stage)
	_skip_button.text = "PULAR CENA · ESC"
	var intro_variant: Variant = _cutscene_data.get("boss_intro", {})
	if typeof(intro_variant) == TYPE_DICTIONARY and not (intro_variant as Dictionary).is_empty():
		_start_boss_intro()
	else:
		_intro_top_bar.visible = false
		_intro_bottom_bar.visible = false
		_intro_title_card.visible = false
		_show_line(0)
	if bool(_cutscene_data.get("approach", false)) and not _intro_playing:
		_animate_approach()


func _exit_tree() -> void:
	if _intro_tween != null and _intro_tween.is_running():
		_intro_tween.kill()
	if _intro_shake_tween != null and _intro_shake_tween.is_running():
		_intro_shake_tween.kill()
	_emit_finished()


func _process(delta: float) -> void:
	_elapsed += delta
	if _intro_playing:
		_update_intro_actor_frame()
		return
	_faisca.position.y = 178.0 + sin(_elapsed * 2.6) * 2.0
	if _radio.visible:
		var static_phase: int = int(floor(_elapsed * 11.0)) % 4
		_radio_static_a.visible = static_phase == 1 or static_phase == 3
		_radio_static_b.visible = static_phase == 0 or static_phase == 2
		_radio_static_a.position.x = float((static_phase * 5) % 11) - 9.0
		_radio_static_b.position.x = 2.0 - float((static_phase * 3) % 9)
	if _typed_characters >= _line_text.length() or _line_text.is_empty() or _line_index < 0:
		return
	_typewriter_accumulator += delta * TYPEWRITER_SPEED
	while _typewriter_accumulator >= 1.0 and _typed_characters < _line_text.length():
		_typewriter_accumulator -= 1.0
		var next_character: String = _line_text.substr(_typed_characters, 1)
		_typed_characters += 1
		_dialogue_label.visible_characters = _typed_characters
		if not next_character.strip_edges().is_empty():
			GameAudio.play_ui(&"dialogue")


func _configure_background() -> void:
	_background.centered = false
	_background.position = Vector2.ZERO
	_background.scale = Vector2.ONE
	var background_path: String = String(_cutscene_data.get("background", ""))
	if not background_path.is_empty():
		_background.texture = load(background_path) as Texture2D


func _start_boss_intro() -> void:
	var intro_data: Dictionary = _cutscene_data.get("boss_intro", {}) as Dictionary
	_intro_playing = true
	_intro_started_elapsed = _elapsed
	_intro_actor_key = StringName(_cutscene_data.get("right_actor", &""))
	_intro_target_position = _interlocutor.position
	_intro_impact_played = false
	_line_index = -1

	_intro_name.text = String(intro_data.get("name", ""))
	_intro_epithet.text = String(intro_data.get("epithet", ""))
	_skip_button.text = "INTRO → DIÁLOGO · ESC"
	_intro_title_card.visible = true
	_intro_title_card.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_intro_title_card.scale = Vector2(0.82, 0.82)
	_dialogue_panel.visible = false
	_ampere.visible = false
	_faisca.visible = false
	_radio.visible = false
	_pecunia.visible = false
	_interlocutor.visible = true
	_interlocutor.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var entrance_offset: float = 140.0 if _intro_actor_key == &"supervisor" else -150.0
	_interlocutor.position = _intro_target_position + Vector2(0.0, entrance_offset)
	_intro_top_bar.position = Vector2(0.0, -30.0)
	_intro_bottom_bar.position = Vector2(0.0, 324.0)
	_intro_top_bar.visible = true
	_intro_bottom_bar.visible = true

	_intro_tween = create_tween()
	_intro_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_intro_tween.tween_property(_intro_top_bar, "position:y", 0.0, 0.18) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tween.parallel().tween_property(_intro_bottom_bar, "position:y", 294.0, 0.18) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(_interlocutor, "position", _intro_target_position, 0.58) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.parallel().tween_property(_interlocutor, "modulate", Color.WHITE, 0.24) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_callback(_play_intro_impact)
	_intro_tween.tween_interval(0.08)
	_intro_tween.tween_property(_intro_title_card, "modulate:a", 1.0, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.parallel().tween_property(_intro_title_card, "scale", Vector2.ONE, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_interval(0.92)
	_intro_tween.tween_property(_intro_title_card, "modulate:a", 0.0, 0.14) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_intro_tween.parallel().tween_property(_intro_title_card, "scale", Vector2(1.04, 1.04), 0.14) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_intro_tween.tween_callback(_prepare_dialogue_transition)
	_intro_tween.tween_property(_intro_top_bar, "position:y", -30.0, 0.18) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_intro_tween.parallel().tween_property(_intro_bottom_bar, "position:y", 324.0, 0.18) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_intro_tween.tween_property(_dialogue_panel, "modulate:a", 1.0, 0.20) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_intro_tween.parallel().tween_property(_ampere, "modulate:a", 1.0, 0.20)
	_intro_tween.parallel().tween_property(_faisca, "modulate:a", 1.0, 0.20)
	_intro_tween.parallel().tween_property(_radio, "modulate:a", 1.0, 0.20)
	_intro_tween.tween_callback(_complete_boss_intro)


func _play_intro_impact() -> void:
	if _finishing or not _intro_playing or _intro_impact_played:
		return
	_intro_impact_played = true
	GameAudio.play_ui(&"boss_phase")
	_intro_shake_tween = create_tween()
	_intro_shake_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_intro_shake_tween.tween_property(_stage, "position", _stage_base_position + Vector2(-2.0, 1.0), 0.035)
	_intro_shake_tween.tween_property(_stage, "position", _stage_base_position + Vector2(2.0, -1.0), 0.04)
	_intro_shake_tween.tween_property(_stage, "position", _stage_base_position + Vector2(-1.0, 0.0), 0.04)
	_intro_shake_tween.tween_property(_stage, "position", _stage_base_position, 0.04)


func _prepare_dialogue_transition() -> void:
	if _finishing:
		return
	_intro_title_card.visible = false
	_dialogue_panel.visible = true
	_dialogue_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_ampere.visible = true
	_ampere.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_faisca.visible = true
	_faisca.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_radio.visible = _intro_actor_key == &"iris" or bool(_cutscene_data.get("show_iris_radio", false))
	_radio.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_interlocutor.visible = true
	_interlocutor.modulate = Color.WHITE


func _complete_boss_intro() -> void:
	if _finishing:
		return
	_intro_playing = false
	_intro_top_bar.visible = false
	_intro_bottom_bar.visible = false
	_intro_title_card.visible = false
	_stage.position = _stage_base_position
	_dialogue_panel.modulate = Color.WHITE
	_ampere.modulate = Color.WHITE
	_faisca.modulate = Color.WHITE
	_radio.modulate = Color.WHITE
	_interlocutor.modulate = Color.WHITE
	_interlocutor.frame = 0
	_skip_button.text = "PULAR CENA · ESC"
	_show_line(0)


func _begin_dialogue_from_intro() -> void:
	if not _intro_playing or _finishing:
		return
	_intro_playing = false
	if _intro_tween != null and _intro_tween.is_running():
		_intro_tween.kill()
	if _intro_shake_tween != null and _intro_shake_tween.is_running():
		_intro_shake_tween.kill()
	_stage.position = _stage_base_position
	_intro_top_bar.visible = false
	_intro_bottom_bar.visible = false
	_intro_title_card.visible = false
	_dialogue_panel.visible = true
	_dialogue_panel.modulate = Color.WHITE
	_ampere.visible = true
	_ampere.modulate = Color.WHITE
	_faisca.visible = true
	_faisca.modulate = Color.WHITE
	_radio.visible = _intro_actor_key == &"iris" or bool(_cutscene_data.get("show_iris_radio", false))
	_radio.modulate = Color.WHITE
	_interlocutor.visible = true
	_interlocutor.position = _intro_target_position
	_interlocutor.modulate = Color.WHITE
	_interlocutor.frame = 0
	_skip_button.text = "PULAR CENA · ESC"
	_show_line(0)


func _update_intro_actor_frame() -> void:
	var intro_elapsed: float = _elapsed - _intro_started_elapsed
	if _intro_actor_key == &"supervisor":
		if intro_elapsed < 0.20:
			_interlocutor.frame = 7
		elif intro_elapsed < 0.45:
			_interlocutor.frame = 5
		elif intro_elapsed < 0.72:
			_interlocutor.frame = 6
		else:
			_interlocutor.frame = int(floor((intro_elapsed - 0.72) / 0.28)) % 2
	elif _intro_actor_key == &"regente":
		if intro_elapsed < 0.20:
			_interlocutor.frame = 8
		elif intro_elapsed < 0.40:
			_interlocutor.frame = 9
		elif intro_elapsed < 0.61:
			_interlocutor.frame = 10
		elif intro_elapsed < 0.82:
			_interlocutor.frame = 11
		else:
			_interlocutor.frame = int(floor((intro_elapsed - 0.82) / 0.30)) % 2
	elif _intro_actor_key == &"pendergast":
		var frames: Array[int] = [4, 5, 6, 7, 8, 9]
		var frame_times: Array[float] = [0.18, 0.32, 0.43, 0.55, 0.72, 0.90]
		var pose_index := 0
		for index in range(frame_times.size()):
			if intro_elapsed >= frame_times[index]:
				pose_index = index
		_interlocutor.frame = frames[pose_index]


func _input(event: InputEvent) -> void:
	if _finishing:
		return
	var key_event := event as InputEventKey
	if key_event != null and (not key_event.pressed or key_event.echo):
		return
	var is_escape := key_event != null \
		and (key_event.keycode == KEY_ESCAPE or key_event.physical_keycode == KEY_ESCAPE)
	if event.is_action_pressed(&"ui_cancel") or is_escape:
		get_viewport().set_input_as_handled()
		if _intro_playing:
			_begin_dialogue_from_intro()
		else:
			_finish_scene()
		return
	var is_keyboard_advance := key_event != null \
		and (key_event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E] \
		or key_event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E])
	if event.is_action_pressed(&"ui_accept") or is_keyboard_advance:
		get_viewport().set_input_as_handled()
		_advance_dialogue()


func _on_root_gui_input(event: InputEvent) -> void:
	if not _intro_playing or not event is InputEventMouseButton:
		return
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
		_root.accept_event()
		_begin_dialogue_from_intro()


func _on_dialogue_panel_gui_input(event: InputEvent) -> void:
	if _finishing or not event is InputEventMouseButton:
		return
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
		_dialogue_panel.accept_event()
		_advance_dialogue()


func _layout_stage() -> void:
	var fit: float = minf(_root.size.x / DESIGN_SIZE.x, _root.size.y / DESIGN_SIZE.y)
	if fit <= 0.0:
		return
	_stage.scale = Vector2.ONE * fit
	_stage.position = ((_root.size - DESIGN_SIZE * fit) * 0.5).floor()
	_stage_base_position = _stage.position


func _configure_stage_actors() -> void:
	_ampere.texture = load("res://assets/narrative/intro/rework/ampere.png") as Texture2D
	_ampere.hframes = 7
	_ampere.vframes = 1
	_ampere.frame = 6
	_ampere.centered = false
	_ampere.offset = Vector2(-48.0, -81.0)
	_ampere.position = Vector2(88.0, 224.0)
	_ampere.scale = Vector2.ONE * 1.05

	_faisca.texture = load("res://assets/narrative/tutorial/faisca-portrait.png") as Texture2D
	_faisca.centered = true
	_faisca.position = Vector2(150.0, 178.0)
	_faisca.scale = Vector2.ONE * 0.78

	var actor_key: StringName = StringName(_cutscene_data.get("right_actor", &""))
	_intro_actor_key = actor_key
	_interlocutor.centered = true
	_interlocutor.position = Vector2(455.0, 184.0)
	_interlocutor.scale = Vector2.ONE
	_interlocutor.hframes = 1
	_interlocutor.vframes = 1
	_pecunia.visible = false
	_interlocutor.visible = true
	_radio.visible = actor_key == &"iris" or bool(_cutscene_data.get("show_iris_radio", false))
	match actor_key:
		&"supervisor":
			_interlocutor.texture = load("res://assets/enemy/supervisor/boiler-frames.png") as Texture2D
			_interlocutor.hframes = 8
			_interlocutor.vframes = 2
			_interlocutor.frame = 0
			_interlocutor.scale = Vector2.ONE * 1.25
			_interlocutor.position = Vector2(455.0, 179.0)
		&"iris":
			_interlocutor.visible = false
		&"regente":
			_interlocutor.texture = load(REGENTE_ATLAS_PATH) as Texture2D
			_interlocutor.hframes = 4
			_interlocutor.vframes = 4
			_interlocutor.frame = 0
			_interlocutor.scale = Vector2.ONE * 1.05
			_interlocutor.position = Vector2(455.0, 176.0)
		&"pendergast":
			_interlocutor.texture = load("res://assets/boss/pendergast/pendergast.png") as Texture2D
			_interlocutor.hframes = 13
			_interlocutor.vframes = 3
			_interlocutor.frame = 0
			_interlocutor.scale = Vector2.ONE * 1.45
			_interlocutor.position = Vector2(455.0, 180.0)
		&"pecunia":
			_interlocutor.visible = false
			_pecunia.visible = true
			_pecunia_sprite.texture = load(PECUNIA_BODY_PATH) as Texture2D
			_pecunia_sprite.centered = false
			_pecunia_sprite.offset = Vector2(-32.0, -96.0)
			_pecunia_sprite.scale = Vector2.ONE

	var iris_portrait: Texture2D = load("res://assets/narrative/iris_workshop/iris-portrait.png") as Texture2D
	_radio_portrait.texture = iris_portrait
	_radio_portrait.centered = true
	_radio_portrait.position = Vector2(0.0, -16.0)
	if iris_portrait != null:
		var portrait_scale: float = 22.0 / float(maxi(iris_portrait.get_width(), 1))
		_radio_portrait.scale = Vector2.ONE * portrait_scale


func _regente_portrait_texture() -> AtlasTexture:
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = load(REGENTE_ATLAS_PATH) as Texture2D
	atlas.region = Rect2(18.0, 12.0, 60.0, 60.0)
	atlas.filter_clip = true
	return atlas


func _show_line(index: int) -> void:
	if _lines.is_empty() or index < 0 or index >= _lines.size():
		_finish_scene()
		return
	_line_index = index
	var line_variant: Variant = _lines[_line_index]
	if typeof(line_variant) != TYPE_DICTIONARY:
		_finish_scene()
		return
	var line: Dictionary = line_variant
	_line_text = String(line.get("text", ""))
	_typed_characters = 0
	_typewriter_accumulator = 0.0
	_speaker_label.text = String(line.get("speaker", ""))
	_dialogue_label.text = _line_text
	_dialogue_label.visible_characters = 0
	_progress_label.text = "%02d / %02d" % [_line_index + 1, _lines.size()]
	_set_dialogue_portrait(line)
	_set_speaker_tint(StringName(line.get("speaker_key", &"")))


func _set_dialogue_portrait(line: Dictionary) -> void:
	var portrait_key: String = String(line.get("portrait", ""))
	var portrait_texture: Texture2D
	_portrait.hframes = 1
	_portrait.vframes = 1
	_portrait.frame = 0
	_portrait.scale = Vector2.ONE
	_portrait.centered = false
	_portrait.position = Vector2(8.0, 8.0)
	if portrait_key == "pecunia":
		portrait_texture = load(PECUNIA_PORTRAIT_PATH) as Texture2D
	elif portrait_key == "regente_hud":
		portrait_texture = _regente_portrait_texture()
		_portrait.scale = Vector2.ONE * 0.8
	elif portrait_key == "ampere":
		portrait_texture = load("res://assets/narrative/intro/rework/ampere.png") as Texture2D
		_portrait.hframes = 7
		_portrait.frame = 6
		_portrait.scale = Vector2(0.55, 0.55)
		_portrait.position = Vector2(8.0, 6.0)
	else:
		portrait_texture = load(portrait_key) as Texture2D
		if portrait_key.ends_with("iris-dialogue.png"):
			_portrait.hframes = 4
			_portrait.frame = int(line.get("portrait_frame", 0))
	_portrait.texture = portrait_texture
	_portrait.visible = portrait_texture != null


func _set_speaker_tint(speaker_key: StringName) -> void:
	var inactive_tint: Color = Color(0.52, 0.58, 0.62, 1.0)
	_ampere.modulate = Color.WHITE if speaker_key == &"ampere" else inactive_tint
	_faisca.modulate = Color.WHITE if speaker_key == &"faisca" else inactive_tint
	var right_actor: StringName = StringName(_cutscene_data.get("right_actor", &""))
	var right_active: bool = speaker_key == right_actor
	_interlocutor.modulate = Color.WHITE if right_active else inactive_tint
	_radio.modulate = Color.WHITE if speaker_key == &"iris" else inactive_tint
	_pecunia.modulate = Color.WHITE if right_active else inactive_tint
	var speaker_color: Color = Color("#c8e5e6")
	match speaker_key:
		&"faisca":
			speaker_color = Color("#9bc9f2")
		&"supervisor", &"regente", &"pecunia":
			speaker_color = Color("#f3b562")
		&"iris":
			speaker_color = Color("#82d3cd")
	_speaker_label.add_theme_color_override("font_color", speaker_color)


func _advance_dialogue() -> void:
	if _finishing:
		return
	if _intro_playing:
		_begin_dialogue_from_intro()
		return
	if _line_index < 0:
		return
	if _typed_characters < _line_text.length():
		_typed_characters = _line_text.length()
		_dialogue_label.visible_characters = -1
		return
	if _line_index >= _lines.size() - 1:
		_finish_scene()
		return
	GameAudio.play_ui(&"menu_move")
	_show_line(_line_index + 1)


func _on_skip_button_pressed() -> void:
	if _intro_playing:
		_begin_dialogue_from_intro()
	else:
		_finish_scene()


func _animate_approach() -> void:
	var approach: Tween = create_tween()
	approach.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	approach.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	approach.tween_property(_ampere, "position:x", 148.0, 0.72)
	approach.parallel().tween_property(_faisca, "position:x", 190.0, 0.72)


func _finish_scene() -> void:
	if _finishing:
		return
	_finishing = true
	_intro_playing = false
	if _intro_tween != null and _intro_tween.is_running():
		_intro_tween.kill()
	if _intro_shake_tween != null and _intro_shake_tween.is_running():
		_intro_shake_tween.kill()
	_stage.position = _stage_base_position
	_skip_button.disabled = true
	GameAudio.play_ui(&"menu_confirm")
	var close_tween: Tween = create_tween()
	close_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	close_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	close_tween.tween_property(_root, "modulate:a", 0.0, 0.10)
	await close_tween.finished
	_emit_finished()


func _emit_finished() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	finished.emit(_cutscene_id)


func _style_skip_button() -> void:
	_skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_button.add_theme_font_size_override("font_size", 8)
	_skip_button.add_theme_color_override("font_color", Color("#f5e5c7"))
	_skip_button.add_theme_color_override("font_hover_color", Color("#fff0c9"))
	_skip_button.add_theme_color_override("font_pressed_color", Color("#f0b35b"))
	var normal: StyleBoxFlat = _button_plate("#142a37", "#8a6a46")
	var hover: StyleBoxFlat = _button_plate("#23414c", "#f5cb89")
	var pressed: StyleBoxFlat = _button_plate("#0e2330", "#f0b35b")
	_skip_button.add_theme_stylebox_override("normal", normal)
	_skip_button.add_theme_stylebox_override("hover", hover)
	_skip_button.add_theme_stylebox_override("pressed", pressed)


func _button_plate(fill: String, edge: String) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(fill)
	box.border_color = Color(edge)
	box.set_border_width_all(1)
	return box
