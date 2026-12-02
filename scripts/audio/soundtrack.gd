extends AudioStreamPlayer

const FIRST_FLOOR_LOOP_PATH: String = "res://assets/audio/music/first-floor-loop.ogg"
const MUSIC_VOLUME_DB: float = -12.0

func _ready() -> void:
	bus = &"Master"
	volume_db = MUSIC_VOLUME_DB
	process_mode = Node.PROCESS_MODE_ALWAYS
	var source_stream: AudioStreamOggVorbis
	if ResourceLoader.exists(FIRST_FLOOR_LOOP_PATH, "AudioStreamOggVorbis"):
		source_stream = ResourceLoader.load(
			FIRST_FLOOR_LOOP_PATH, "AudioStreamOggVorbis"
		) as AudioStreamOggVorbis
	if source_stream == null and FileAccess.file_exists(FIRST_FLOOR_LOOP_PATH):
		source_stream = AudioStreamOggVorbis.load_from_file(FIRST_FLOOR_LOOP_PATH)
	if source_stream == null:
		push_warning("Trilha ausente ou inválida; a música ficará desativada: %s" % FIRST_FLOOR_LOOP_PATH)
		return
	var loop_stream := source_stream.duplicate() as AudioStreamOggVorbis
	if loop_stream == null:
		push_warning("Não foi possível duplicar a trilha: %s" % FIRST_FLOOR_LOOP_PATH)
		return
	loop_stream.loop = true
	stream = loop_stream
	play()
