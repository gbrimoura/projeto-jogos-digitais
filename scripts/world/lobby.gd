extends Node2D

const IrisWorkshop = preload("res://scripts/world/iris_workshop.gd")
const RoomTransition = preload("res://scripts/world/room_transition.gd")
const LobbyVisual = preload("res://scripts/world/lobby_visual.gd")
const LobbyTutorialScript = preload("res://scripts/narrative/lobby_tutorial.gd")
const LOBBY_PLAYER_GRADE_SHADER: Shader = preload("res://scripts/world/lobby_player_grade.gdshader")
const BOARDING_DURATION: float = 0.48
const BOARDING_DISTANCE: float = 36.0
const DESIGN_SIZE: Vector2 = Vector2(1152.0, 648.0)
const ELEVATOR_INTERIOR: Rect2 = LobbyVisual.ELEVATOR_OPENING_RECT
const RUN_ROOT_PATH: String = "res://run_root.tscn"
const SESSION_INTRO_META: StringName = &"intro_completed_this_session"
const SESSION_TUTORIAL_META: StringName = &"lobby_tutorial_completed_this_session"

@onready var _player: CharacterBody2D = get_node("Player") as CharacterBody2D
@onready var _ball_container: Node2D = get_node("BallContainer") as Node2D
@onready var _camera: Camera2D = get_node("LobbyCamera") as Camera2D
@onready var _world_visual: Node2D = get_node("EnvironmentVisual") as Node2D
@onready var _door_visual: Node2D = get_node("ElevatorDoorForeground") as Node2D
@onready var _fade_rect: ColorRect = get_node("LobbyUI/Fade") as ColorRect
@onready var _status: Control = get_node("LobbyUI/ElevatorStatus") as Control

@onready var _interact_prompt: Panel = $ElevatorInteractPrompt
@onready var _boarding_sprite: Sprite2D = $BoardingSprite

var _workshop: IrisWorkshop
var _lobby_tutorial: LobbyTutorialScript
var _travel_in_progress: bool = false
var _must_exit_cabin_before_retry: bool = false
var _player_process_mode_before_travel: int = Node.PROCESS_MODE_INHERIT
var _ball_container_process_mode_before_travel: int = Node.PROCESS_MODE_INHERIT

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	_workshop = IrisWorkshop.new()
	add_child(_workshop)
	RoomTransition.clear_pending_snapshot()
	var player_sprite: AnimatedSprite2D = get_node_or_null("Player/PlayerVisual/AnimatedSprite2D") as AnimatedSprite2D
	if player_sprite != null:
		var body_material: ShaderMaterial = player_sprite.material as ShaderMaterial
		if body_material != null:
			body_material.shader = LOBBY_PLAYER_GRADE_SHADER
	_fade_rect.color = Color(0.0431373, 0.0627451, 0.0901961, 0.0)
	_set_status("", false)
	var tutorial_dummy := get_node_or_null("TutorialDummy") as PhysicsBody2D
	if tutorial_dummy != null:
		_player.add_collision_exception_with(tutorial_dummy)
	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.size_changed.connect(Callable(self, "_update_camera_fit"))
	_update_camera_fit()
	_start_lobby_tutorial_if_needed()

func _physics_process(_delta: float) -> void:
	if _travel_in_progress:
		return
	_workshop.update_near(_player, is_instance_valid(_player) and not bool(_player.get("is_dead")))
	var player_bounds := _player_world_aabb()
	if _must_exit_cabin_before_retry and _rect_has_area(player_bounds) \
		and not _boarding_zone().intersects(player_bounds):
		_must_exit_cabin_before_retry = false
		_set_status("", false)
	_interact_prompt.visible = _can_board(player_bounds)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and _workshop.can_open():
		get_viewport().set_input_as_handled()
		_reset_lobby_combat_transients()
		_workshop.open_workshop()
	elif event.is_action_pressed(&"interact") and _can_board(_player_world_aabb()):
		get_viewport().set_input_as_handled()
		_begin_elevator_travel()

func _boarding_zone() -> Rect2:
	return ELEVATOR_INTERIOR.grow_individual(BOARDING_DISTANCE, 0.0, BOARDING_DISTANCE, 0.0)

func _can_board(player_bounds: Rect2) -> bool:
	return not _travel_in_progress and not _workshop.is_open() and not _must_exit_cabin_before_retry \
		and is_instance_valid(_player) and not bool(_player.get("is_dead")) \
		and _player.is_on_floor() and _rect_has_area(player_bounds) \
		and _boarding_zone().encloses(player_bounds)

func _start_lobby_tutorial_if_needed() -> void:
	var tree: SceneTree = get_tree()
	if not tree.has_meta(SESSION_INTRO_META) or tree.has_meta(SESSION_TUTORIAL_META):
		return
	_lobby_tutorial = LobbyTutorialScript.new()
	_lobby_tutorial.name = "LobbyTutorial"
	add_child(_lobby_tutorial)
	_lobby_tutorial.completed.connect(_on_lobby_tutorial_completed)
	_lobby_tutorial.start(_player, get_node("LobbyUI") as CanvasLayer)

func _on_lobby_tutorial_completed() -> void:
	get_tree().set_meta(SESSION_TUTORIAL_META, true)

func _update_camera_fit() -> void:
	if _camera == null:
		return
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	var viewport_size: Vector2 = viewport.get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var horizontal_fit: float = viewport_size.x / DESIGN_SIZE.x
	var vertical_fit: float = viewport_size.y / DESIGN_SIZE.y
	var zoom_factor: float = minf(horizontal_fit, vertical_fit)
	if not is_finite(zoom_factor) or zoom_factor <= 0.0:
		zoom_factor = 1.0
	_camera.position = DESIGN_SIZE * 0.5
	_camera.zoom = Vector2(zoom_factor, zoom_factor)

func _player_world_aabb() -> Rect2:
	if _player == null or not is_instance_valid(_player):
		return Rect2()
	var collision_shape: CollisionShape2D = _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null or collision_shape.disabled or collision_shape.shape == null:
		return Rect2()
	var local_rect: Rect2 = collision_shape.shape.get_rect()
	if local_rect.size.x <= 0.0 or local_rect.size.y <= 0.0:
		return Rect2()
	var transform: Transform2D = collision_shape.global_transform
	var corners: PackedVector2Array = PackedVector2Array([
		local_rect.position,
		Vector2(local_rect.end.x, local_rect.position.y),
		local_rect.end,
		Vector2(local_rect.position.x, local_rect.end.y),
	])
	var first: Vector2 = transform * corners[0]
	var minimum_x: float = first.x
	var minimum_y: float = first.y
	var maximum_x: float = first.x
	var maximum_y: float = first.y
	for corner_index: int in range(1, corners.size()):
		var world_corner: Vector2 = transform * corners[corner_index]
		minimum_x = minf(minimum_x, world_corner.x)
		minimum_y = minf(minimum_y, world_corner.y)
		maximum_x = maxf(maximum_x, world_corner.x)
		maximum_y = maxf(maximum_y, world_corner.y)
	return Rect2(
		Vector2(minimum_x, minimum_y),
		Vector2(maximum_x - minimum_x, maximum_y - minimum_y)
	)

func _rect_has_area(rect: Rect2) -> bool:
	return rect.size.x > 0.0 and rect.size.y > 0.0

func _begin_elevator_travel() -> void:
	if not _can_board(_player_world_aabb()):
		return

	var tree: SceneTree = get_tree()
	var tutorial_started: bool = is_instance_valid(_lobby_tutorial) and _lobby_tutorial.has_started()
	if tutorial_started:
		_lobby_tutorial.set_traveling(true)

	_set_status("", false)
	_interact_prompt.hide()

	# Latch and save inherited processing before the first asynchronous cue.
	_travel_in_progress = true
	_player_process_mode_before_travel = _player.process_mode
	_ball_container_process_mode_before_travel = _ball_container.process_mode
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_ball_container.process_mode = Node.PROCESS_MODE_DISABLED
	_reset_lobby_combat_transients()
	RoomTransition.clear_pending_snapshot()

	await _play_boarding_animation()
	if not is_inside_tree():
		return
	GameAudio.play_ui(&"door")
	await _tween_door_fraction(1.0, 0.20)
	if not is_inside_tree():
		return
	GameAudio.play_ui(&"elevator")
	await _play_travel_cue()
	_set_status("ANDAR 01", true)
	await _fade_to(1.0, 0.20)

	var change_error: int = tree.change_scene_to_file(RUN_ROOT_PATH)
	if change_error == OK:
		if tutorial_started:
			tree.set_meta(SESSION_TUTORIAL_META, true)
		return
	await _recover_failed_elevator_load()
	if tutorial_started and is_instance_valid(_lobby_tutorial):
		_lobby_tutorial.set_traveling(false)

func _play_boarding_animation() -> void:
	var feet := to_local(_player.global_position)
	var center_x := ELEVATOR_INTERIOR.get_center().x
	var material := ShaderMaterial.new()
	material.shader = LOBBY_PLAYER_GRADE_SHADER
	_boarding_sprite.material = material
	_set_boarding_pose(0.0, feet, center_x)
	_player.hide()
	_boarding_sprite.show()

	var tween := create_tween()
	tween.tween_method(Callable(self, "_set_boarding_pose").bind(feet, center_x), 0.0, 1.0, BOARDING_DURATION)
	await tween.finished

func _set_boarding_pose(progress: float, start: Vector2, center_x: float) -> void:
	var step_fraction := smoothstep(0.0, 0.72, progress)
	var depth := smoothstep(0.32, 1.0, progress)
	var body_scale := lerpf(2.0, 1.74, depth)
	_boarding_sprite.frame = mini(floori(progress * float(_boarding_sprite.hframes)), _boarding_sprite.hframes - 1)
	_boarding_sprite.flip_h = center_x >= start.x
	_boarding_sprite.scale = Vector2.ONE * body_scale
	_boarding_sprite.position = Vector2(
		lerpf(start.x, center_x, step_fraction),
		start.y - 25.0 * body_scale - 12.0 * depth
	).round()
	_boarding_sprite.self_modulate = Color.WHITE.lerp(Color(0.62, 0.67, 0.74), depth)

func _reset_lobby_combat_transients() -> void:
	var launcher: Node = _player.get_node_or_null("BallLauncher")
	if launcher != null and launcher.has_method("reset"):
		launcher.call("reset")
	var racket: Node = _player.get_node_or_null("RacketController")
	if racket != null and racket.has_method("cancel"):
		racket.call("cancel")

func _play_travel_cue() -> void:
	for cue_index: int in range(5):
		var lights_on: bool = cue_index % 2 == 0
		_world_visual.call("set_amber_lights_on", lights_on)
		var shake: Vector2 = Vector2(2.0, 0.0) if cue_index % 2 == 0 else Vector2(-2.0, 1.0)
		_camera.offset = shake
		var timer: SceneTreeTimer = get_tree().create_timer(0.065)
		await timer.timeout
	_camera.offset = Vector2.ZERO
	_world_visual.call("set_amber_lights_on", true)

func _tween_door_fraction(target: float, duration: float) -> void:
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(
		Callable(_door_visual, "set_door_closed_fraction"),
		float(_door_visual.get("door_closed_fraction")),
		target,
		duration
	)
	await tween.finished

func _fade_to(alpha: float, duration: float) -> void:
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade_rect, "color:a", alpha, duration)
	await tween.finished

func _recover_failed_elevator_load() -> void:
	RoomTransition.clear_pending_snapshot()
	_must_exit_cabin_before_retry = true
	await _tween_door_fraction(0.0, 0.16)
	_world_visual.call("set_amber_lights_on", false)
	_camera.offset = Vector2.ZERO
	_boarding_sprite.hide()
	_player.show()
	_set_status("ERRO AO ABRIR\nAFASTE-SE E APERTE E", true)
	await _fade_to(0.0, 0.18)
	_player.process_mode = _player_process_mode_before_travel
	_ball_container.process_mode = _ball_container_process_mode_before_travel
	_travel_in_progress = false

func _set_status(message: String, visible_state: bool) -> void:
	_status.call("set_text", message)
	_status.visible = visible_state

func is_pause_menu_available() -> bool:
	return not _travel_in_progress and not _workshop.is_open() and _player != null and not bool(_player.get("is_dead"))
