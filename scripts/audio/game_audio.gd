extends Node

const CombatFeedbackScript = preload("res://scripts/feedback/combat_feedback.gd")
const UI_ACTION_EVENTS: Array[StringName] = [
	&"menu_confirm", &"menu_back", &"choice", &"reward", &"purchase", &"ui_error",
	&"dialogue", &"door", &"elevator", &"room_clear", &"run_complete", &"player_defeat",
]
const VOICE_PRIORITIES: Dictionary = {
	&"player_hurt": 1, &"enemy_melee": 1, &"boss_phase": 2, &"purge": 2,
	&"door": 1, &"elevator": 1, &"room_clear": 1, &"run_complete": 2, &"player_defeat": 2,
	&"reward": 1, &"purchase": 1, &"ui_error": 1, &"choice": 1,
}

const MAX_WORLD_VOICES: int = 4
const MAX_UI_VOICES: int = 3
const SOUND_DEFINITIONS: Dictionary = {
	&"step": {"path": "res://assets/audio/sfx/feedback/footstep.wav", "volume_db": -18.0, "cooldown": 0.22},
	&"jump": {"path": "res://assets/audio/sfx/feedback/jump.wav", "volume_db": -18.0, "cooldown": 0.10},
	&"land": {"path": "res://assets/audio/sfx/feedback/land.wav", "volume_db": -17.0, "cooldown": 0.12},
	&"dash": {"path": "res://assets/audio/sfx/feedback/dash.wav", "volume_db": -15.0, "cooldown": 0.10},
	&"racket_swing": {"path": "res://assets/audio/sfx/feedback/racket-swing.wav", "volume_db": -17.0, "cooldown": 0.16},
	&"player_hurt": {"path": "res://assets/audio/sfx/feedback/player-hurt.wav", "volume_db": -9.0, "cooldown": 0.18},
	&"player_defeat": {"path": "res://assets/audio/sfx/feedback/player-defeat.wav", "volume_db": -8.0, "cooldown": 0.6},
	&"enemy_fire": {"path": "res://assets/audio/sfx/feedback/enemy-fire.wav", "volume_db": -22.0, "cooldown": 0.12},
	&"enemy_melee": {"path": "res://assets/audio/sfx/feedback/enemy-melee.wav", "volume_db": -16.0, "cooldown": 0.25},
	&"purge": {"path": "res://assets/audio/sfx/feedback/purge-release.wav", "volume_db": -14.0, "cooldown": 0.45},
	&"boss_phase": {"path": "res://assets/audio/sfx/feedback/boss-phase.wav", "volume_db": -14.0, "cooldown": 1.0},
	&"scrap": {"path": "res://assets/audio/sfx/feedback/scrap-pickup.wav", "volume_db": -18.0, "cooldown": 0.08},
	&"door": {"path": "res://assets/audio/sfx/feedback/door-open.wav", "volume_db": -14.0, "cooldown": 0.35},
	&"elevator": {"path": "res://assets/audio/sfx/feedback/elevator-board.wav", "volume_db": -14.0, "cooldown": 0.8},
	&"room_clear": {"path": "res://assets/audio/sfx/feedback/room-clear.wav", "volume_db": -12.0, "cooldown": 0.8},
	&"run_complete": {"path": "res://assets/audio/sfx/feedback/run-complete.wav", "volume_db": -11.0, "cooldown": 1.0},
	&"reward": {"path": "res://assets/audio/sfx/feedback/reward-choice.wav", "volume_db": -12.0, "cooldown": 0.12},
	&"purchase": {"path": "res://assets/audio/sfx/feedback/purchase.wav", "volume_db": -14.0, "cooldown": 0.12},
	&"ui_error": {"path": "res://assets/audio/sfx/feedback/ui-error.wav", "volume_db": -14.0, "cooldown": 0.12},
	&"dialogue": {"path": "res://assets/audio/sfx/feedback/dialogue-tick.wav", "volume_db": -26.0, "cooldown": 0.08},
	&"choice": {"path": "res://assets/audio/sfx/feedback/choice.wav", "volume_db": -17.0, "cooldown": 0.08},
	&"menu_move": {"path": "res://assets/audio/sfx/feedback/menu-move.wav", "volume_db": -23.0, "cooldown": 0.07},
	&"menu_confirm": {"path": "res://assets/audio/sfx/feedback/menu-confirm.wav", "volume_db": -16.0, "cooldown": 0.07},
	&"menu_back": {"path": "res://assets/audio/sfx/feedback/menu-back.wav", "volume_db": -18.0, "cooldown": 0.08},
}

var _stream_cache: Dictionary = {}
var _missing_effect_warnings: Dictionary = {}
var _last_played_msec: Dictionary = {}
var _last_focus_msec: int = -1000
var _last_ui_action_msec: int = -1000
var _world_voices: Array[Node] = []
var _ui_voices: Array[Node] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_on_control_focus_entered)

func play_ui(event_name: StringName) -> void:
	_play(event_name, false, Vector2.ZERO, 1200.0, 0.0, null)

func play_world(
	event_name: StringName,
	world_position: Vector2,
	max_distance: float = 1200.0,
	volume_offset_db: float = 0.0,
	emitter: Node = null
) -> void:
	_play(event_name, true, world_position, max_distance, volume_offset_db, emitter)

func _play(
	event_name: StringName,
	positional: bool,
	position: Vector2,
	max_distance: float,
	volume_offset_db: float,
	emitter: Node
) -> void:
	var definition: Dictionary = SOUND_DEFINITIONS.get(event_name, {})
	if definition.is_empty():
		return
	var now := Time.get_ticks_msec()
	var last := int(_last_played_msec.get(event_name, -1000000))
	if now - last < int(float(definition["cooldown"]) * 1000.0):
		return
	var voices: Array[Node] = _world_voices if positional else _ui_voices
	var limit := MAX_WORLD_VOICES if positional else MAX_UI_VOICES
	var priority := int(VOICE_PRIORITIES.get(event_name, 0))
	var victim: Node
	if voices.size() >= limit:
		var lowest_priority := priority
		for voice in voices:
			var voice_priority := int(voice.get_meta("game_audio_priority"))
			if voice_priority < lowest_priority:
				lowest_priority = voice_priority
				victim = voice
		if victim == null:
			return
	var stream: AudioStream = _load_effect(event_name, String(definition["path"]))
	if stream == null:
		return
	var voice_parent: Node = self
	if positional:
		var scene_root := get_tree().current_scene
		if scene_root == null:
			return
		voice_parent = scene_root if emitter == null else CombatFeedbackScript.resolve_scope(scene_root, emitter)
		if voice_parent == null:
			return
	var player: Node
	if positional:
		var world_player := AudioStreamPlayer2D.new()
		world_player.max_distance = maxf(max_distance, 64.0)
		world_player.attenuation = 1.0
		world_player.process_mode = Node.PROCESS_MODE_ALWAYS
		world_player.stream = stream
		world_player.bus = &"Master"
		world_player.volume_db = float(definition["volume_db"]) + volume_offset_db
		player = world_player
	else:
		var ui_player := AudioStreamPlayer.new()
		ui_player.stream = stream
		ui_player.bus = &"Master"
		ui_player.volume_db = float(definition["volume_db"]) + volume_offset_db
		player = ui_player
	voice_parent.add_child(player)
	if not player.is_inside_tree():
		player.free()
		return
	if positional:
		(player as AudioStreamPlayer2D).global_position = position
	if is_instance_valid(victim):
		victim.call("stop")
		_release_voice(victim, voices)
	player.set_meta("game_audio_priority", priority)
	player.connect("finished", _release_voice.bind(player, voices), CONNECT_ONE_SHOT)
	player.tree_exited.connect(_release_voice.bind(player, voices), CONNECT_ONE_SHOT)
	_last_played_msec[event_name] = now
	if UI_ACTION_EVENTS.has(event_name):
		_last_ui_action_msec = now
	voices.append(player)
	player.call("play")

func _release_voice(player: Node, voices: Array[Node]) -> void:
	if not is_instance_valid(player) or not voices.has(player):
		return
	voices.erase(player)
	player.queue_free()

func _load_effect(event_name: StringName, path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	var stream: AudioStream
	if ResourceLoader.exists(path, "AudioStreamWAV"):
		stream = ResourceLoader.load(path, "AudioStreamWAV") as AudioStream
	if stream == null and FileAccess.file_exists(path):
		stream = AudioStreamWAV.load_from_file(path)
	if stream == null:
		if not _missing_effect_warnings.has(path):
			_missing_effect_warnings[path] = true
			push_warning("Efeito de áudio ausente ou inválido (%s): %s" % [event_name, path])
		return null
	_stream_cache[path] = stream
	return stream

func _on_control_focus_entered(control: Control) -> void:
	if not is_instance_valid(control) or not control.has_focus():
		return
	if not (Input.is_action_pressed(&"ui_up") or Input.is_action_pressed(&"ui_down")
		or Input.is_action_pressed(&"ui_left") or Input.is_action_pressed(&"ui_right")
		or Input.is_action_pressed(&"ui_focus_next") or Input.is_action_pressed(&"ui_focus_prev")):
		return
	var now := Time.get_ticks_msec()
	if now - _last_ui_action_msec < 160:
		return
	if now - _last_focus_msec < 90:
		return
	_last_focus_msec = now
	play_ui(&"menu_move")
