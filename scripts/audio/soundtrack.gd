extends Node

const FALLBACK_TRACK_PATH: String = "res://assets/audio/music/first-floor-loop.ogg"
const TRACK_PATHS: Dictionary = {
	&"main_menu": "res://assets/audio/music/main-menu.ogg",
	&"iris_yard": "res://assets/audio/music/iris-yard.ogg",
	&"first_floor": "res://assets/audio/music/first-floor.ogg",
	&"supervisor": "res://assets/audio/music/supervisor.ogg",
	&"substation": "res://assets/floor2/audio/pulso-dos-reles.ogg",
	&"regente": "res://assets/floor2/audio/regente-de-cobre.ogg",
	&"pendergast": "res://assets/boss/pendergast/audio/pendergast.ogg",
	&"pendergast_climax": "res://assets/boss/pendergast/audio/pendergast-final.ogg",
}
const TRACK_LEVELS_DB: Dictionary = {
	&"main_menu": -16.0,
	&"iris_yard": -18.0,
	&"first_floor": -23.0,
	&"supervisor": -26.0,
	# Nível provisório; o mix com os efeitos de combate segue pendente.
	&"substation": -23.0,
	&"regente": -25.0,
	&"pendergast": -25.0,
	# Test value: match the base level; intensity comes from the denser arrangement.
	&"pendergast_climax": -25.0,
}
const SUBSTATION_FLOOR: int = 2
const CROSSFADE_SECONDS: float = 1.1
const SILENCE_DB: float = -60.0
const TRACK_SCAN_INTERVAL: float = 0.3
const FALLBACK_GAIN_OFFSET_DB: float = 4.0

var _players: Array[AudioStreamPlayer] = []
var _active_index: int = -1
var _active_path: String = ""
var _active_target_db: float = -23.0
var _last_context: StringName = &""
var _scan_elapsed: float = 0.0
var _crossfade: Tween
var _stream_cache: Dictionary = {}
var _warned_missing_fallback: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index in 2:
		var player := AudioStreamPlayer.new()
		player.name = "MusicPlayer%d" % index
		player.bus = &"Master"
		player.volume_db = SILENCE_DB
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_players.append(player)
	get_tree().scene_changed.connect(_on_scene_changed)
	_request_context_track()

func _process(delta: float) -> void:
	_scan_elapsed += delta
	if _scan_elapsed < TRACK_SCAN_INTERVAL:
		return
	_scan_elapsed = 0.0
	_request_context_track()

func _on_scene_changed() -> void:
	_request_context_track()

func _request_context_track() -> void:
	var context := _resolve_context()
	if context.is_empty():
		return
	if context == _last_context:
		return
	_last_context = context
	var preferred_path: String = String(TRACK_PATHS.get(context, FALLBACK_TRACK_PATH))
	var resolved_path := preferred_path
	var stream := _load_loop(resolved_path)
	if stream == null and preferred_path != FALLBACK_TRACK_PATH:
		resolved_path = FALLBACK_TRACK_PATH
		stream = _load_loop(resolved_path)
	if stream == null:
		if not _warned_missing_fallback:
			_warned_missing_fallback = true
			push_warning("Trilha ausente ou inválida; mantendo a música atual: %s" % resolved_path)
		return
	var target_db := float(TRACK_LEVELS_DB.get(context, -23.0))
	if resolved_path == FALLBACK_TRACK_PATH:
		target_db += FALLBACK_GAIN_OFFSET_DB
	if _active_index >= 0 and resolved_path == _active_path:
		_set_active_level(target_db)
		return
	_crossfade_to(resolved_path, stream, target_db)

func _resolve_context() -> StringName:
	var scene := get_tree().current_scene
	if scene == null:
		return &""
	var scene_path := String(scene.scene_file_path).to_lower()
	if scene_path.ends_with("/main_menu.tscn"):
		return &"main_menu"
	if scene_path.ends_with("/lobby.tscn"):
		return &"iris_yard"
	if scene_path.ends_with("/intro_cutscene.tscn"):
		return &"iris_yard"
	var substation := scene.has_method("get_music_floor") \
		and int(scene.call("get_music_floor")) == SUBSTATION_FLOOR
	if scene.has_method("is_boss_music_context") and bool(scene.call("is_boss_music_context")):
		if scene.has_method("get_boss_music_context"):
			var boss_context: StringName = StringName(scene.call("get_boss_music_context"))
			if TRACK_PATHS.has(boss_context):
				return boss_context
		return &"regente" if substation else &"supervisor"
	for boss in get_tree().get_nodes_in_group(&"boss_enemy"):
		if scene.is_ancestor_of(boss) and not boss.is_queued_for_deletion():
			if boss is Pendergast:
				return &"pendergast_climax" if (boss as Pendergast).phase >= 3 else &"pendergast"
			return &"regente" if substation else &"supervisor"
	return &"substation" if substation else &"first_floor"

func _load_loop(path: String) -> AudioStreamOggVorbis:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStreamOggVorbis
	var source: AudioStreamOggVorbis
	if ResourceLoader.exists(path, "AudioStreamOggVorbis"):
		source = ResourceLoader.load(path, "AudioStreamOggVorbis") as AudioStreamOggVorbis
	if source == null and FileAccess.file_exists(path):
		source = AudioStreamOggVorbis.load_from_file(path)
	if source == null:
		return null
	var loop_stream := source.duplicate() as AudioStreamOggVorbis
	if loop_stream == null:
		return null
	loop_stream.loop = true
	_stream_cache[path] = loop_stream
	return loop_stream

func _crossfade_to(path: String, stream: AudioStreamOggVorbis, target_db: float) -> void:
	var first_track := _active_index < 0
	var next_index := 0 if first_track else 1 - _active_index
	var incoming := _players[next_index]
	if incoming.stream != stream or not incoming.playing:
		incoming.stop()
		incoming.stream = stream
		incoming.volume_db = target_db if first_track else SILENCE_DB
		incoming.play()
	_active_index = next_index
	_active_path = path
	_active_target_db = target_db
	if not first_track:
		_fade_to_active_level()

func _set_active_level(target_db: float) -> void:
	if _active_index < 0 or is_equal_approx(_active_target_db, target_db):
		return
	_active_target_db = target_db
	_fade_to_active_level()

func _fade_to_active_level() -> void:
	if _crossfade != null and _crossfade.is_running():
		_crossfade.kill()
	var active := _players[_active_index]
	var inactive := _players[1 - _active_index]
	_crossfade = create_tween()
	_crossfade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_crossfade.tween_property(active, "volume_linear", db_to_linear(_active_target_db), CROSSFADE_SECONDS)
	if inactive.playing:
		_crossfade.parallel().tween_property(inactive, "volume_linear", db_to_linear(SILENCE_DB), CROSSFADE_SECONDS)
		_crossfade.finished.connect(_stop_inactive_player, CONNECT_ONE_SHOT)

func _stop_inactive_player() -> void:
	if _active_index < 0:
		return
	var inactive := _players[1 - _active_index]
	inactive.stop()
	inactive.stream = null
	inactive.volume_db = SILENCE_DB
