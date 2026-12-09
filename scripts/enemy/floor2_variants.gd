extends RefCounted

## Variantes do segundo andar (Subestação de Relés). A Sentinela de Relé reaproveita a
## IA do Tranca-Lata e o Arco-Volta a do Cospe-Rebite; ver
## docs/specs/2026-12-09-segundo-andar/spec.md. Aplicar antes de configure_level.

const HoverBobScript = preload("res://scripts/enemy/hover_bob.gd")
const SENTINELA_ATLAS: Texture2D = preload("res://assets/floor2/sprites/sentinela-de-rele.png")
const ARCO_VOLTA_ATLAS: Texture2D = preload("res://assets/floor2/sprites/arco-volta.png")

const FRAME_SIZE: int = 64
## Origem da arte (32, 62) com escala 2×: pés 60 px abaixo do centro do quadro.
const FEET_BELOW_FRAME_CENTER: float = 60.0
## O Tranca-Lata tem origem no centro de uma caixa de 96 px; os pés ficam em +48.
const TRANCA_FEET_Y: float = 48.0
const ROW_IDLE: int = 0
const ROW_WALK: int = 1
const ROW_TELEGRAPH: int = 2
const ROW_HIT: int = 3

const SENTINELA_NAME: String = "Sentinela de Relé"
const SENTINELA_ATTACK_RADIUS: float = 150.0
const ARCO_VOLTA_NAME: String = "Arco-Volta"
const ARCO_VOLTA_RIVET_SPEED: float = 460.0
const ARCO_VOLTA_WINDUP: float = 0.58

static var _sentinela_frames: SpriteFrames
static var _arco_volta_frames: SpriteFrames
static var _sentinela_portrait: AtlasTexture
static var _arco_volta_portrait: AtlasTexture

static func apply_to_room(room: Node) -> void:
	if room == null:
		return
	for child: Node in room.get_children():
		if child is TrainingTarget:
			apply_sentinela(child as TrainingTarget)
		elif child is RivetWorker:
			apply_arco_volta(child as RivetWorker)

static func apply_sentinela(target: TrainingTarget) -> bool:
	if target == null or target.is_inside_tree() or target.has_meta(&"floor2_variant"):
		return false
	target.display_name = SENTINELA_NAME
	target.attack_radius = maxf(target.attack_radius, SENTINELA_ATTACK_RADIUS)
	var sprite := target.get_node_or_null("Visuals/BodySprite") as AnimatedSprite2D
	if sprite != null:
		sprite.sprite_frames = sentinela_frames()
		sprite.animation = &"idle"
		sprite.centered = true
		sprite.position = Vector2(0.0, TRANCA_FEET_Y - FEET_BELOW_FRAME_CENTER)
	target.set_meta(&"floor2_variant", &"sentinela_de_rele")
	target.set_meta(&"hud_portrait", sentinela_portrait())
	return true

static func apply_arco_volta(worker: RivetWorker) -> bool:
	if worker == null or worker.is_inside_tree() or worker.has_meta(&"floor2_variant"):
		return false
	worker.display_name = ARCO_VOLTA_NAME
	worker.rivet_speed = maxf(worker.rivet_speed, ARCO_VOLTA_RIVET_SPEED)
	worker.windup_duration = minf(worker.windup_duration, ARCO_VOLTA_WINDUP)
	var sprite := worker.get_node_or_null("Visuals/BodySprite") as AnimatedSprite2D
	if sprite != null:
		sprite.sprite_frames = arco_volta_frames()
		sprite.animation = &"idle"
		sprite.centered = true
		# A origem do Cospe-Rebite fica nos pés; o drone já vem desenhado suspenso.
		sprite.position = Vector2(0.0, -FEET_BELOW_FRAME_CENTER)
	var bob := Node.new()
	bob.name = "HoverBob"
	bob.set_script(HoverBobScript)
	worker.add_child(bob)
	worker.set_meta(&"floor2_variant", &"arco_volta")
	worker.set_meta(&"hud_portrait", arco_volta_portrait())
	return true

static func sentinela_frames() -> SpriteFrames:
	if _sentinela_frames == null:
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		_add(frames, SENTINELA_ATLAS, &"idle", true, [[ROW_IDLE, 0], [ROW_IDLE, 1], [ROW_IDLE, 2], [ROW_IDLE, 3]], 0.18)
		_add(frames, SENTINELA_ATLAS, &"walk", true, [[ROW_WALK, 0], [ROW_WALK, 1], [ROW_WALK, 2], [ROW_WALK, 3]], 0.11)
		_add(frames, SENTINELA_ATLAS, &"windup", false, [[ROW_TELEGRAPH, 0], [ROW_TELEGRAPH, 1], [ROW_TELEGRAPH, 2]], 0.2)
		_add(frames, SENTINELA_ATLAS, &"active", false, [[ROW_TELEGRAPH, 3]], 0.14)
		_add(frames, SENTINELA_ATLAS, &"recovery", false, [[ROW_HIT, 1], [ROW_HIT, 2], [ROW_HIT, 3]], 0.3)
		_add(frames, SENTINELA_ATLAS, &"impact", true, [[ROW_HIT, 0]], 0.12)
		_add(frames, SENTINELA_ATLAS, &"disabled", true, [[ROW_HIT, 3]], 0.3)
		_add(frames, SENTINELA_ATLAS, &"jump_crouch", false, [[ROW_WALK, 0]], 0.1)
		_add(frames, SENTINELA_ATLAS, &"jump_impulse", false, [[ROW_WALK, 1]], 0.1)
		_add(frames, SENTINELA_ATLAS, &"jump_ascent", false, [[ROW_IDLE, 1]], 0.1)
		_add(frames, SENTINELA_ATLAS, &"jump_apex", false, [[ROW_IDLE, 2]], 0.1)
		_add(frames, SENTINELA_ATLAS, &"jump_fall", false, [[ROW_IDLE, 3]], 0.1)
		_add(frames, SENTINELA_ATLAS, &"jump_land", false, [[ROW_WALK, 2]], 0.1)
		_sentinela_frames = frames
	return _sentinela_frames

static func arco_volta_frames() -> SpriteFrames:
	if _arco_volta_frames == null:
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		_add(frames, ARCO_VOLTA_ATLAS, &"idle", true, [[ROW_IDLE, 0], [ROW_IDLE, 1], [ROW_IDLE, 2], [ROW_IDLE, 3]], 0.16)
		_add(frames, ARCO_VOLTA_ATLAS, &"walk", true, [[ROW_WALK, 0], [ROW_WALK, 1], [ROW_WALK, 2], [ROW_WALK, 3]], 0.1)
		_add(frames, ARCO_VOLTA_ATLAS, &"aim", true, [[ROW_TELEGRAPH, 0], [ROW_TELEGRAPH, 1], [ROW_TELEGRAPH, 2]], 0.18)
		_add(frames, ARCO_VOLTA_ATLAS, &"fire", true, [[ROW_TELEGRAPH, 3]], 0.12)
		_add(frames, ARCO_VOLTA_ATLAS, &"recovery", true, [[ROW_HIT, 0], [ROW_HIT, 1]], 0.2)
		_arco_volta_frames = frames
	return _arco_volta_frames

static func sentinela_portrait() -> AtlasTexture:
	if _sentinela_portrait == null:
		_sentinela_portrait = _portrait(SENTINELA_ATLAS, Rect2(10, 18, 44, 44))
	return _sentinela_portrait

static func arco_volta_portrait() -> AtlasTexture:
	if _arco_volta_portrait == null:
		_arco_volta_portrait = _portrait(ARCO_VOLTA_ATLAS, Rect2(8, 8, 48, 48))
	return _arco_volta_portrait

static func _portrait(atlas: Texture2D, region: Rect2) -> AtlasTexture:
	var portrait := AtlasTexture.new()
	portrait.atlas = atlas
	portrait.region = region
	portrait.filter_clip = true
	return portrait

static func _add(
	frames: SpriteFrames, atlas: Texture2D, animation: StringName, loop: bool,
	cells: Array, frame_seconds: float
) -> void:
	frames.add_animation(animation)
	frames.set_animation_loop(animation, loop)
	frames.set_animation_speed(animation, 1.0)
	for cell: Array in cells:
		var region := AtlasTexture.new()
		region.atlas = atlas
		region.region = Rect2(int(cell[1]) * FRAME_SIZE, int(cell[0]) * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
		region.filter_clip = true
		frames.add_frame(animation, region, frame_seconds)
