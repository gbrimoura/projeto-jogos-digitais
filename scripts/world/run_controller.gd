extends Node2D

signal temporary_scrap_changed(total: int, delta: int)

const WorkshopSave = preload("res://scripts/progression/workshop_save.gd")
const RunBuild = preload("res://scripts/progression/run_build.gd")
const RoomTransition = preload("res://scripts/world/room_transition.gd")
const RoomRunLayout = preload("res://scripts/world/room_run_layout.gd")
const UpgradeCatalogScript = preload("res://scripts/progression/upgrade_catalog.gd")
const ShopItemCatalogScript = preload("res://scripts/progression/shop_item_catalog.gd")
const RunCutscenesScript = preload("res://scripts/narrative/run_cutscenes.gd")
const DialogueCutsceneScene: PackedScene = preload("res://scenes/narrative/dialogue_cutscene.tscn")
const DEFAULT_ENEMY_LEVEL_CONFIG: EnemyLevelConfigResource = preload("res://resources/progression/enemy_levels.tres")
const HudBitmapTextScript = preload("res://scripts/ui/hud/bitmap_text.gd")
const SHOP_REFRESH_LIMIT: int = 3
const SHOP_REFRESH_PRICE_STEP: int = 2
const LOBBY_SCENE_PATH: String = "res://scenes/lobby.tscn"
const FIRST_FLOOR_SPECIAL_ROOM_CHANCE: float = 0.25
const FIRST_FLOOR_SPECIAL_ROOM_SEED_SALT: int = 0x53504543
const SUBSTATION_BACKGROUND_FLOOR: int = 2
const SUBSTATION_BACKGROUND_VARIANT_COUNT: int = 4 # Keep in sync with main.gd's SUBSTATION_BACKGROUND_VARIANTS.
const SUBSTATION_BACKGROUND_VARIANT_SEED_SALT: int = 0x53424632
const ELITE_ROOM_SEED_SALT: int = 0x454C4954
const ELITE_MODIFIER_SEED_SALT: int = 0x454D4F44
const ELITE_MODIFIERS: Array[StringName] = [&"armored", &"accelerated", &"explosive", &"robust"]
const RUN_CUTSCENE_ACTIVE_META: StringName = &"run_dialogue_cutscene_active"

@export_range(1, 20) var floors_per_run: int = 8
@export_range(1, 10) var common_rooms_per_floor: int = 10
## Frequência de loja provisória e configurável; o GDD deixa o ritmo final pendente.
@export var shop_after_combat_rooms: Array[int] = [3, 7]
## Preço-base de protótipo, ajustável para testes; não é regra final da economia.
@export_range(0, 999, 1) var shop_base_price: int = 6
@export var shop_rank_surcharge_enabled: bool = true
## Sobretaxa provisória por nível já adquirido; o GDD deixa custos pendentes.
@export_range(0, 100, 1) var shop_rank_surcharge_per_rank: int = 2
## Sobretaxas provisorias por raridade; ajuste no Inspector enquanto a economia esta pendente.
@export_range(0, 999, 1) var shop_uncommon_surcharge: int = 2
@export_range(0, 999, 1) var shop_rare_surcharge: int = 4
@export_range(0, 999, 1) var shop_epic_surcharge: int = 7
@export_range(0, 999, 1) var shop_legendary_surcharge: int = 10
@export_range(0.0, 10.0, 0.1) var transition_delay: float = 0.0
@export var common_room_scene: PackedScene
@export var boss_room_scene: PackedScene
@export var final_boss_room_scene: PackedScene
## Arena de chefe por andar (índice 0 = andar 1). Andares sem entrada usam boss_room_scene.
@export var floor_boss_room_scenes: Array[PackedScene] = []
@export var run_seed: int = 0
@export var randomize_run_seed: bool = true
@export var enemy_level_config: EnemyLevelConfigResource = DEFAULT_ENEMY_LEVEL_CONFIG

@onready var room_container: Node2D = $RoomContainer
@onready var progress_label: Label = $HUD/ProgressLabel
@onready var status_label: Label = $HUD/StatusLabel
@onready var _fallback_hud: CanvasLayer = $HUD
@onready var _fallback_telemetry: Label = get_node_or_null("HUD/TelemetryLabel") as Label

var current_floor: int = 1
var temporary_scrap: int = 0
var current_room: int = 1
var current_stage_index: int = 1
var current_room_instance: Node
var transition_pending: bool = false
var _run_ended: bool = false
var _legitimate_run_end: bool = false
var _returning_to_lobby: bool = false
var _result_pause_owned: bool = false
var _result_overlay: CanvasLayer
var _result_return_button: Button
var _result_error_text: Control
var _damage_multiplier: float = 1.0
var _speed_multiplier: float = 1.0
var _radius_multiplier: float = 1.0
var _run_player_health: int = -1
var _run_player_max_health: int = -1
var _run_build: RunBuild = RunBuild.new()
var _active_reward_screen: Node
var _owned_reward_pause: bool = false
var _owned_transition_pause: bool = false
var _restart_in_progress: bool = false
var _transition_fade_layer: CanvasLayer
var _transition_fade_rect: ColorRect
var _resolved_run_seed: int = 0
var _floor_room_descriptors: Array[Dictionary] = []
var _last_room_family: StringName = &""
var _shop_visit_room_id: int = 0
var _shop_refresh_count: int = 0
var _shop_offer_rows: Array[Dictionary] = []
var _owned_shop_pause: bool = false
var _shop_pause_room_id: int = 0
var _kit_healed_room_id: int = 0
var _room_signal_connections: Dictionary = {}
var _pending_stage_proposal: Dictionary = {}
var _pending_stage_source: Node
var _technical_error_layer: CanvasLayer
var _technical_error_source: Node
var _technical_retry_kind: StringName = &""
var _technical_retry_proposal: Dictionary = {}
var _technical_error_pause_owned: bool = false
var _boss_reward_room_id: int = 0
var _boss_reward_name: String = ""
var _boss_reward_applied: bool = false
var _initial_floor_plan_error: String = ""
var _permanent_health_rank: int = 0
var _completed_combat_rooms: Dictionary = {}
var _shown_run_cutscenes: Dictionary = {}
var _active_run_cutscene: DialogueCutscene
var _active_run_cutscene_pause_owned: bool = false
var _active_run_cutscene_meta_owned: bool = false
var _active_run_cutscene_meta_value: Variant
var _active_run_cutscene_id: StringName = &""
var _pending_source_pause_handoff: bool = false
var _pendergast_climax_active: bool = false
var _workshop_reward: int = 0
var _workshop_reward_saved: bool = false
var _workshop_reward_staged: bool = false
var _workshop_reward_label: Control
var _workshop_retry_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("run_controller")
	var workshop_state: Dictionary = WorkshopSave.read_state()
	_permanent_health_rank = int(workshop_state.get("health", 0))
	temporary_scrap = int(workshop_state.get("scrap", 0)) * 2
	RoomTransition.clear_pending_snapshot()
	_resolved_run_seed = RoomRunLayout.resolve_seed(run_seed, randomize_run_seed)
	if common_room_scene == null:
		_present_technical_error("ERRO: cena de sala comum não definida.", {}, null, &"initial_load", true)
		return
	if boss_room_scene == null:
		_present_technical_error("ERRO: cena de chefe não definida.", {}, null, &"initial_load", true)
		return
	if not _prepare_current_floor_plan():
		_present_technical_error(_initial_floor_plan_error, {}, null, &"floor_plan", true)
		return
	_load_current_encounter()

func _exit_tree() -> void:
	_cleanup_active_run_cutscene()

func _process(_delta: float) -> void:
	_keep_active_run_cutscene_paused()
	_fallback_hud.visible = not get_tree().paused
	if not _fallback_hud.visible:
		return
	if _fallback_telemetry == null or not _fallback_telemetry.visible or not is_instance_valid(current_room_instance):
		return
	var player := current_room_instance.get_node_or_null("Player") as Player
	if player == null or not is_instance_valid(player.ball_launcher):
		return
	var text := "SUCATA %d   |   BOLA %d" % [temporary_scrap, roundi(player.ball_launcher.get_ball_speed())]
	if _fallback_telemetry.text != text:
		_fallback_telemetry.text = text

## Skip the magnetic-bag bonus for flat item rewards such as Catraca Sucata.
func register_temporary_scrap(amount: int, apply_magnetic_bonus: bool = true) -> bool:
	if amount <= 0 or _run_ended or _returning_to_lobby:
		return false
	var scrap_delta: int = amount + (_run_build.item_level_for(&"bolsa_magnetica") if apply_magnetic_bonus else 0)
	temporary_scrap += scrap_delta
	temporary_scrap_changed.emit(temporary_scrap, scrap_delta)
	return true

func is_boss_music_context() -> bool:
	return is_instance_valid(current_room_instance) and _current_room_kind() in [&"boss", &"final_boss"]

func get_boss_music_context() -> StringName:
	if _current_room_kind() == &"final_boss":
		return &"pendergast_climax" if _pendergast_climax_active else &"pendergast"
	return &"regente" if current_floor == 2 else &"supervisor"

func _on_pendergast_phase_changed(next_phase: int) -> void:
	if _current_room_kind() == &"final_boss":
		_pendergast_climax_active = next_phase >= 3

func get_music_floor() -> int:
	return current_floor

func _boss_room_scene_for_floor(floor_index: int) -> PackedScene:
	var scene_index := floor_index - 1
	if scene_index >= 0 and scene_index < floor_boss_room_scenes.size() \
		and floor_boss_room_scenes[scene_index] != null:
		return floor_boss_room_scenes[scene_index]
	return boss_room_scene

func get_resolved_run_seed() -> int:
	return _resolved_run_seed

func get_pause_minimap_data() -> Dictionary:
	if _floor_room_descriptors.is_empty():
		return {}
	return {
		"floor": current_floor,
		"floor_count": floors_per_run,
		"current_room": current_room,
		"common_rooms": common_rooms_per_floor,
		"current_stage": current_stage_index,
		"current_room_kind": _current_room_kind(),
		"rooms": _floor_room_descriptors.duplicate(true),
	}

func _prepare_current_floor_plan() -> bool:
	var result: Dictionary = RoomRunLayout.build_floor(
		_resolved_run_seed,
		current_floor,
		common_rooms_per_floor + 1,
		_last_room_family
	)
	if not bool(result.get("valid", false)):
		_initial_floor_plan_error = "ERRO: não foi possível planejar a sequência de salas: %s" % String(result.get("error", "topologia inválida"))
		return false
	_floor_room_descriptors.clear()
	var combat_and_boss_descriptors: Array = result.get("rooms", [])
	for index in range(combat_and_boss_descriptors.size()):
		var descriptor: Dictionary = combat_and_boss_descriptors[index].duplicate(true)
		descriptor["room_kind"] = &"boss" if index >= common_rooms_per_floor else &"combat"
		_floor_room_descriptors.append(descriptor)
	_assign_first_floor_encounter_profiles(_floor_room_descriptors, current_floor)
	if not _insert_shop_descriptors(_floor_room_descriptors, current_floor):
		_initial_floor_plan_error = "ERRO: não foi possível inserir a loja na rota gerada."
		return false
	_assign_elite_encounter(_floor_room_descriptors, current_floor)
	_assign_floor_background_variants(_floor_room_descriptors, current_floor)
	_last_room_family = StringName(result.get("last_family", _last_room_family))
	_initial_floor_plan_error = ""
	return true

func _assign_first_floor_encounter_profiles(descriptors: Array[Dictionary], floor_index: int) -> void:
	if floor_index != 1:
		return
	var common_nine := _find_combat_descriptor_index(descriptors, 9)
	if common_nine >= 0:
		descriptors[common_nine]["ranged_enemy_variant"] = &"shaft_guard"

	var special_rng := RandomNumberGenerator.new()
	special_rng.seed = int(hash([_resolved_run_seed, floor_index, FIRST_FLOOR_SPECIAL_ROOM_SEED_SALT]))
	if special_rng.seed == 0:
		special_rng.seed = 1
	if special_rng.randf() >= FIRST_FLOOR_SPECIAL_ROOM_CHANCE:
		return

	if special_rng.randi_range(0, 1) == 0:
		var target_room_index := _find_combat_descriptor_index(descriptors, 5)
		if target_room_index >= 0:
			descriptors[target_room_index]["room_objective"] = &"moving_targets"
	else:
		var special_combat_index := _find_combat_descriptor_index(descriptors, 8)
		if special_combat_index >= 0:
			descriptors[special_combat_index]["ranged_enemy_variant"] = &"shaft_guard_windup"

func _assign_floor_background_variants(descriptors: Array[Dictionary], floor_index: int) -> void:
	if floor_index != SUBSTATION_BACKGROUND_FLOOR:
		return
	var previous_variant: int = -1
	for index in range(descriptors.size()):
		var descriptor: Dictionary = descriptors[index]
		var room_kind := StringName(descriptor.get("room_kind", &"combat"))
		if room_kind == &"boss":
			# The fixed arena has its own background and does not participate in the sequence.
			continue
		var selected_variant: int = 0
		if room_kind != &"shop":
			var next_is_shop := index + 1 < descriptors.size() \
				and StringName(descriptors[index + 1].get("room_kind", &"")) == &"shop"
			var candidates: Array[int] = []
			for variant in range(SUBSTATION_BACKGROUND_VARIANT_COUNT):
				if variant == previous_variant or (next_is_shop and variant == 0):
					continue
				candidates.append(variant)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(hash([
				_resolved_run_seed,
				floor_index,
				index,
				SUBSTATION_BACKGROUND_VARIANT_SEED_SALT,
			]))
			if rng.seed == 0:
				rng.seed = 1
			selected_variant = candidates[rng.randi_range(0, candidates.size() - 1)]
		descriptor["background_variant"] = selected_variant
		descriptors[index] = descriptor
		previous_variant = selected_variant

func _assign_elite_encounter(descriptors: Array[Dictionary], floor_index: int) -> void:
	var eligible_indices: Array[int] = []
	for index in range(descriptors.size()):
		var descriptor: Dictionary = descriptors[index]
		if index == 0 or StringName(descriptor.get("room_kind", &"combat")) != &"combat":
			continue
		if StringName(descriptor.get("room_objective", &"")) != &"":
			continue
		eligible_indices.append(index)
	if eligible_indices.is_empty():
		# Se não há combate elegível depois da sala de entrada, este andar fica sem elite.
		return

	var choice_rng := RandomNumberGenerator.new()
	choice_rng.seed = int(hash([_resolved_run_seed, floor_index, ELITE_ROOM_SEED_SALT]))
	if choice_rng.seed == 0:
		choice_rng.seed = 1
	var chosen_index := eligible_indices[choice_rng.randi_range(0, eligible_indices.size() - 1)]
	var descriptor: Dictionary = descriptors[chosen_index]
	var modifier_rng := RandomNumberGenerator.new()
	modifier_rng.seed = int(hash([
		_resolved_run_seed,
		floor_index,
		int(descriptor.get("room_seed", 0)),
		ELITE_MODIFIER_SEED_SALT,
	]))
	if modifier_rng.seed == 0:
		modifier_rng.seed = 1
	var modifiers: Dictionary = {}
	for role: StringName in [&"melee", &"ranged", &"reinforcement_1", &"reinforcement_2"]:
		modifiers[role] = ELITE_MODIFIERS[modifier_rng.randi_range(0, ELITE_MODIFIERS.size() - 1)]
	descriptor["elite"] = true
	descriptor["elite_modifiers"] = modifiers
	descriptors[chosen_index] = descriptor

func _find_combat_descriptor_index(descriptors: Array[Dictionary], combat_ordinal: int) -> int:
	if combat_ordinal < 1:
		return -1
	var current_ordinal := 0
	for index in range(descriptors.size()):
		var room_kind := StringName(descriptors[index].get("room_kind", &"combat"))
		if room_kind == &"shop" or room_kind == &"boss":
			continue
		current_ordinal += 1
		if current_ordinal == combat_ordinal:
			return index
	return -1

func _insert_shop_descriptors(descriptors: Array[Dictionary], floor_index: int) -> bool:
	if descriptors.size() != common_rooms_per_floor + 1:
		return false
	var positions: Array[int] = shop_after_combat_rooms.duplicate()
	positions.sort()
	var previous_position: int = 0
	for after_combat in positions:
		if after_combat < 1 or after_combat > common_rooms_per_floor or after_combat == previous_position:
			return false
		previous_position = after_combat
	for after_combat in positions:
		if not _insert_shop_descriptor(descriptors, floor_index, after_combat):
			return false
	return true

func _insert_shop_descriptor(descriptors: Array[Dictionary], floor_index: int, after_combat: int) -> bool:
	if after_combat < 1:
		return false
	var combat_count := 0
	var insertion_index := -1
	for index in range(descriptors.size()):
		var kind := StringName(descriptors[index].get("room_kind", &"combat"))
		if kind == &"shop":
			continue
		if kind == &"boss":
			break
		combat_count += 1
		if combat_count == after_combat:
			insertion_index = index + 1
			break
	if insertion_index <= 0 or insertion_index >= descriptors.size():
		return false

	var previous_descriptor: Dictionary = descriptors[insertion_index - 1]
	var following_descriptor: Dictionary = descriptors[insertion_index]
	var travel_direction: Vector2i = previous_descriptor.get("exit_dir", Vector2i.ZERO)
	var directions: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	if (
		not directions.has(travel_direction)
		or following_descriptor.get("entry_dir", Vector2i.ZERO) != Vector2i(-travel_direction.x, -travel_direction.y)
	):
		return false
	var previous_coordinate: Vector2i = previous_descriptor.get("coord", Vector2i.ZERO)
	var following_coordinate: Vector2i = following_descriptor.get("coord", Vector2i.ZERO)
	if following_coordinate != previous_coordinate + travel_direction:
		return false
	var occupied_coordinates: Array[Vector2i] = [following_coordinate]
	for descriptor_index in range(descriptors.size()):
		var coordinate: Vector2i = descriptors[descriptor_index].get("coord", Vector2i.ZERO)
		if descriptor_index >= insertion_index:
			coordinate += travel_direction
		if occupied_coordinates.has(coordinate):
			return false
		occupied_coordinates.append(coordinate)
	var entry_offset: float = float(previous_descriptor.get("exit_offset", -1.0))
	if absf(float(following_descriptor.get("entry_offset", -2.0)) - entry_offset) > 0.01:
		return false
	var shop_exit_offset: float = entry_offset
	if travel_direction.x == 0:
		if entry_offset == 248.0:
			shop_exit_offset = 904.0
		elif entry_offset == 904.0:
			shop_exit_offset = 248.0
		else:
			return false
	elif absf(entry_offset - 496.0) > 0.01:
		return false

	var shop_seed: int = int(hash([_resolved_run_seed, floor_index, after_combat, 0x53484F50])) & 0x7FFFFFFF
	if shop_seed == 0:
		shop_seed = 1
	var shop_descriptor: Dictionary = previous_descriptor.duplicate(true)
	shop_descriptor["room_seed"] = shop_seed
	shop_descriptor["enemy_level"] = 1
	shop_descriptor["room_kind"] = &"shop"
	shop_descriptor["shop_after_combat"] = after_combat
	shop_descriptor["entry_dir"] = Vector2i(-travel_direction.x, -travel_direction.y)
	shop_descriptor["exit_dir"] = travel_direction
	shop_descriptor["entry_offset"] = entry_offset
	shop_descriptor["exit_offset"] = shop_exit_offset
	shop_descriptor["coord"] = following_coordinate
	shop_descriptor["family"] = _shop_family_for(
		shop_descriptor,
		shop_seed,
		StringName(previous_descriptor.get("family", &"")),
		StringName(following_descriptor.get("family", &""))
	)
	following_descriptor["entry_offset"] = shop_exit_offset
	descriptors[insertion_index] = following_descriptor
	for downstream_index in range(insertion_index, descriptors.size()):
		var downstream: Dictionary = descriptors[downstream_index]
		var coordinate: Vector2i = downstream.get("coord", Vector2i.ZERO)
		downstream["coord"] = coordinate + travel_direction
		descriptors[downstream_index] = downstream
	descriptors.insert(insertion_index, shop_descriptor)
	return true
func _shop_family_for(
	descriptor: Dictionary,
	seed_value: int,
	previous_family: StringName,
	following_family: StringName
) -> StringName:
	var entry: Vector2i = descriptor.get("entry_dir", Vector2i.ZERO)
	var exit_direction: Vector2i = descriptor.get("exit_dir", Vector2i.ZERO)
	var candidates: Array[StringName] = [&"catwalk", &"ridge", &"valley"]
	if entry == Vector2i.UP or exit_direction == Vector2i.UP:
		candidates = [&"roof_four", &"roof_five"]
	var varied_candidates: Array[StringName] = []
	for family in candidates:
		if family != previous_family and family != following_family:
			varied_candidates.append(family)
	if not varied_candidates.is_empty():
		candidates = varied_candidates
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return candidates[rng.randi_range(0, candidates.size() - 1)]
func _combat_room_index_for_stage(descriptors: Array[Dictionary], stage_index: int) -> int:
	var combat_index: int = 0
	for descriptor_index in range(mini(stage_index, descriptors.size())):
		if StringName(descriptors[descriptor_index].get("room_kind", &"combat")) != &"shop":
			combat_index += 1
	return maxi(combat_index, 1)

func _stage_proposal(floor_index: int, stage_index: int, descriptors: Array[Dictionary], last_family: StringName) -> Dictionary:
	var descriptor_index := stage_index - 1
	if descriptor_index < 0 or descriptor_index >= descriptors.size():
		return {
			"valid": false,
			"error": "ERRO: descritor da etapa %d do andar %d ausente." % [stage_index, floor_index],
			"floor": floor_index,
			"room": _combat_room_index_for_stage(descriptors, stage_index),
			"stage": stage_index,
			"descriptors": descriptors.duplicate(true),
			"last_family": last_family,
		}
	var destination_descriptor: Dictionary = descriptors[descriptor_index].duplicate(true)
	var next_index := descriptor_index + 1
	destination_descriptor["next_stage_is_shop"] = (
		next_index < descriptors.size() and descriptors[next_index].get("room_kind") == &"shop"
	)
	destination_descriptor["next_stage_is_boss"] = (
		next_index < descriptors.size()
		and StringName(descriptors[next_index].get("room_kind", &"")) in [&"boss", &"final_boss"]
	)
	var combat_room_index: int = _combat_room_index_for_stage(descriptors, stage_index)
	return {
		"valid": true,
		"floor": floor_index,
		"room": combat_room_index,
		"stage": stage_index,
		"descriptors": descriptors.duplicate(true),
		"last_family": last_family,
		"descriptor": destination_descriptor,
	}

func _current_stage_proposal() -> Dictionary:
	return _stage_proposal(current_floor, current_stage_index, _floor_room_descriptors, _last_room_family)

func _next_stage_proposal() -> Dictionary:
	if _is_final_boss():
		return {
			"valid": false,
			"error": "ERRO: o chefe final não possui uma próxima etapa.",
			"floor": current_floor,
			"room": current_room + 1,
			"stage": current_stage_index + 1,
			"descriptors": _floor_room_descriptors.duplicate(true),
			"last_family": _last_room_family,
		}
	var proposed_floor: int = current_floor
	var proposed_stage: int = current_stage_index
	var proposed_descriptors: Array[Dictionary] = _floor_room_descriptors.duplicate(true)
	var proposed_last_family: StringName = _last_room_family
	if _is_boss_room():
		if current_floor >= floors_per_run:
			if proposed_descriptors.is_empty():
				return {"valid": false, "error": "ERRO: descritor do chefe final ausente.", "floor": current_floor, "room": current_room + 1, "stage": current_stage_index + 1, "descriptors": proposed_descriptors, "last_family": proposed_last_family}
			var final_boss_descriptor: Dictionary = proposed_descriptors.back().duplicate(true)
			var final_boss_exit_side: Vector2i = final_boss_descriptor.get("exit_dir", Vector2i.RIGHT)
			var boss_coord: Vector2i = final_boss_descriptor.get("coord", Vector2i.ZERO)
			var floor_layout: Dictionary = RoomRunLayout.build_floor(
				_resolved_run_seed,
				current_floor,
				common_rooms_per_floor + 1,
				proposed_last_family
			)
			if not bool(floor_layout.get("valid", false)):
				return {
					"valid": false,
					"error": "ERRO: não foi possível recuperar a orientação horizontal do andar para o chefe final.",
					"floor": current_floor,
					"room": current_room + 1,
					"stage": current_stage_index + 1,
					"descriptors": proposed_descriptors,
					"last_family": proposed_last_family,
				}
			var final_boss_entry_dir := Vector2i(-final_boss_exit_side.x, -final_boss_exit_side.y)
			var original_exit_offset: float = float(final_boss_descriptor.get("exit_offset", 496.0))
			var preferred_horizontal: Vector2i = floor_layout.get("horizontal_direction", Vector2i.RIGHT)
			var terminal_candidates: Array[Vector2i] = [preferred_horizontal, Vector2i.UP, Vector2i.DOWN]
			var final_boss_exit_dir := Vector2i.ZERO
			for candidate: Vector2i in terminal_candidates:
				if candidate != final_boss_entry_dir:
					final_boss_exit_dir = candidate
					break
			if final_boss_exit_dir == Vector2i.ZERO:
				final_boss_exit_dir = Vector2i.LEFT if final_boss_entry_dir != Vector2i.LEFT else Vector2i.RIGHT
			var final_boss_exit_offset := 496.0
			if final_boss_exit_dir.x == 0:
				var exit_offset_rng := RandomNumberGenerator.new()
				exit_offset_rng.seed = int(hash([_resolved_run_seed, current_floor, 0x50454E46])) & 0x7FFFFFFF
				if exit_offset_rng.seed == 0:
					exit_offset_rng.seed = 1
				final_boss_exit_offset = 248.0 if exit_offset_rng.randi_range(0, 1) == 0 else 904.0
			if final_boss_exit_dir == Vector2i.DOWN and final_boss_entry_dir.x != 0:
				final_boss_exit_offset = 904.0 if final_boss_entry_dir == Vector2i.LEFT else 248.0
			final_boss_descriptor["room_kind"] = &"final_boss"
			final_boss_descriptor["elite"] = false
			final_boss_descriptor.erase("elite_modifiers")
			final_boss_descriptor["room_seed"] = int(hash([_resolved_run_seed, current_floor, 0x50454E44])) & 0x7FFFFFFF
			if int(final_boss_descriptor["room_seed"]) == 0:
				final_boss_descriptor["room_seed"] = 1
			final_boss_descriptor["enemy_level"] = maxi(int(final_boss_descriptor.get("enemy_level", 1)), 1)
			# Preserve the Regente's physical exit; a map-cell overlap can affect only the minimap.
			final_boss_descriptor["coord"] = boss_coord + final_boss_exit_side
			final_boss_descriptor["entry_dir"] = final_boss_entry_dir
			final_boss_descriptor["exit_dir"] = final_boss_exit_dir
			final_boss_descriptor["family"] = &"roof_four" if final_boss_entry_dir == Vector2i.UP or final_boss_exit_dir == Vector2i.UP else &"catwalk"
			final_boss_descriptor["entry_offset"] = 496.0 if final_boss_entry_dir.x != 0 else original_exit_offset
			final_boss_descriptor["exit_offset"] = final_boss_exit_offset
			final_boss_descriptor["next_stage_is_boss"] = false
			proposed_descriptors.append(final_boss_descriptor)
			return _stage_proposal(current_floor, proposed_descriptors.size(), proposed_descriptors, proposed_last_family)
		proposed_floor += 1
		proposed_stage = 1
		var result: Dictionary = RoomRunLayout.build_floor(
			_resolved_run_seed,
			proposed_floor,
			common_rooms_per_floor + 1,
			proposed_last_family
		)
		if not bool(result.get("valid", false)):
			return {
				"valid": false,
				"error": "ERRO: não foi possível planejar o andar %d: %s" % [proposed_floor, String(result.get("error", "topologia inválida"))],
				"floor": proposed_floor,
				"room": 1,
				"stage": proposed_stage,
				"descriptors": [],
				"last_family": proposed_last_family,
			}
		proposed_descriptors.clear()
		var combat_and_boss_descriptors: Array = result.get("rooms", [])
		for index in range(combat_and_boss_descriptors.size()):
			var descriptor: Dictionary = combat_and_boss_descriptors[index].duplicate(true)
			descriptor["room_kind"] = &"boss" if index >= common_rooms_per_floor else &"combat"
			proposed_descriptors.append(descriptor)
		if not _insert_shop_descriptors(proposed_descriptors, proposed_floor):
			return {
				"valid": false,
				"error": "ERRO: não foi possível inserir a loja na rota do próximo andar.",
				"floor": proposed_floor,
				"room": 1,
				"stage": proposed_stage,
				"descriptors": [],
				"last_family": proposed_last_family,
			}
		_assign_elite_encounter(proposed_descriptors, proposed_floor)
		_assign_floor_background_variants(proposed_descriptors, proposed_floor)
		proposed_last_family = StringName(result.get("last_family", proposed_last_family))
	else:
		proposed_stage += 1
	return _stage_proposal(proposed_floor, proposed_stage, proposed_descriptors, proposed_last_family)

func _commit_stage_proposal(proposal: Dictionary) -> void:
	current_floor = int(proposal.get("floor", current_floor))
	current_room = int(proposal.get("room", current_room))
	current_stage_index = int(proposal.get("stage", current_stage_index))
	_floor_room_descriptors.clear()
	for descriptor: Dictionary in proposal.get("descriptors", []):
		_floor_room_descriptors.append(descriptor.duplicate(true))
	_last_room_family = StringName(proposal.get("last_family", _last_room_family))

func _is_boss_room() -> bool:
	return current_room > common_rooms_per_floor or _current_room_kind() in [&"boss", &"final_boss"]

func _current_room_kind() -> StringName:
	var descriptor_index: int = current_stage_index - 1
	if descriptor_index < 0 or descriptor_index >= _floor_room_descriptors.size():
		return &"combat"
	return StringName(_floor_room_descriptors[descriptor_index].get("room_kind", &"combat"))

func _is_shop_room(room: Node) -> bool:
	return is_instance_valid(room) and room == current_room_instance and room.is_inside_tree() \
		and _current_room_kind() == &"shop"


func _is_final_boss() -> bool:
	return _current_room_kind() == &"final_boss"

func is_active_room_instance(room: Node) -> bool:
	return not _run_ended and is_instance_valid(current_room_instance) and room == current_room_instance


func is_shop_room_active(room: Node) -> bool:
	return _is_shop_room(room) and not _run_ended and not _returning_to_lobby

func is_shop_open_allowed(room: Node) -> bool:
	return is_shop_room_active(room) and not transition_pending and not _restart_in_progress \
		and not is_instance_valid(_technical_error_layer) and not is_instance_valid(_transition_fade_layer) \
		and not is_instance_valid(_active_reward_screen) and not get_tree().paused

func open_shop_for_room(room: Node) -> bool:
	if not is_shop_open_allowed(room):
		return false
	_owned_shop_pause = true
	_shop_pause_room_id = room.get_instance_id()
	get_tree().paused = true
	return true

func close_shop_for_room(room: Node, force_resume: bool = false) -> void:
	if not _owned_shop_pause:
		return
	if room != null and is_instance_valid(room) and room.get_instance_id() != _shop_pause_room_id:
		return
	var same_active_room: bool = is_instance_valid(room) and room == current_room_instance \
		and _current_room_kind() == &"shop"
	var should_resume: bool = force_resume or (same_active_room and not transition_pending and not _run_ended)
	_owned_shop_pause = false
	_shop_pause_room_id = 0
	if should_resume and get_tree().paused:
		if _hand_pause_to_active_cutscene() or _has_other_pause_owner():
			return
		get_tree().paused = false

func _close_shop_offer_for_room(room: Node, force_resume: bool = false) -> void:
	if room != null and is_instance_valid(room) and room.has_method("close_shop_offer"):
		room.call("close_shop_offer")
	close_shop_for_room(room, force_resume)

func _ensure_shop_visit(room: Node) -> void:
	if not _is_shop_room(room) or _shop_visit_room_id == room.get_instance_id():
		return
	_shop_refresh_count = 0
	_shop_offer_rows = _generate_shop_stock(room)
	_shop_visit_room_id = room.get_instance_id()

func _generate_shop_stock(room: Node, refresh_number: int = 0, attempt: int = 0) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var descriptor_index: int = current_stage_index - 1
	if descriptor_index < 0 or descriptor_index >= _floor_room_descriptors.size():
		return []
	var shop_descriptor: Dictionary = _floor_room_descriptors[descriptor_index]
	var shop_seed: int = int(shop_descriptor.get("room_seed", 0))
	if shop_seed == 0:
		return []
	if refresh_number > 0:
		shop_seed = (hash([shop_seed, refresh_number, attempt, 0x5245524F]) & 0x7FFFFFFF) + 1
	var stages_per_floor: int = common_rooms_per_floor + shop_after_combat_rooms.size() + 1
	var offer_ordinal: int = (current_floor - 1) * stages_per_floor + current_stage_index
	var room_player: Player = _find_player(room)
	if room_player == null or room_player.health == null or room_player.is_dead:
		return []
	var snapshot_variant: Variant = _run_build.to_snapshot_data()
	if typeof(snapshot_variant) != TYPE_DICTIONARY:
		return []
	var snapshot_data: Dictionary = snapshot_variant
	var ranks_variant: Variant = snapshot_data.get("counts_by_id", {})
	var item_levels_variant: Variant = snapshot_data.get("item_levels_by_id", {})
	if typeof(ranks_variant) != TYPE_DICTIONARY or typeof(item_levels_variant) != TYPE_DICTIONARY:
		return []
	var ranks_by_id: Dictionary = ranks_variant
	var item_levels_by_id: Dictionary = item_levels_variant
	var offers: Array[Dictionary] = UpgradeCatalogScript.build_offer(
		ranks_by_id,
		shop_seed,
		offer_ordinal,
		room_player.health.get_base_maximum_health(),
		false
	)
	var item_offer: Dictionary = ShopItemCatalogScript.build_offer(item_levels_by_id, shop_seed, current_floor)
	if not item_offer.is_empty():
		while offers.size() > 2:
			offers.pop_back()
	for row: Dictionary in offers:
		var definition: UpgradeDefinitionResource = row.get("definition") as UpgradeDefinitionResource
		if definition == null:
			continue
		var rank: int = int(row.get("rank_before", 0))
		var price: int = maxi(shop_base_price, 0) + _shop_item_rarity_surcharge(definition.rarity)
		if shop_rank_surcharge_enabled:
			price += maxi(rank, 0) * maxi(shop_rank_surcharge_per_rank, 0)
		rows.append({
			"kind": &"upgrade",
			"offer_id": definition.upgrade_id,
			"upgrade_id": definition.upgrade_id,
			"row": row.duplicate(true),
			"price": price,
			"purchased": false,
		})
	if not item_offer.is_empty():
		var item_id: StringName = StringName(item_offer.get("item_id", &""))
		var rarity: int = int(item_offer.get("rarity", -1))
		var item_price: int = maxi(shop_base_price, 0) + _shop_item_rarity_surcharge(rarity)
		rows.append({
			"kind": &"item",
			"offer_id": item_id,
			"item_id": item_id,
			"row": item_offer.duplicate(true),
			"price": item_price,
			"purchased": false,
		})
	return rows

func _shop_refresh_price(refresh_count: int) -> int:
	return (refresh_count + 1) * SHOP_REFRESH_PRICE_STEP if refresh_count < SHOP_REFRESH_LIMIT else -1

func _shop_state(rows: Array[Dictionary], balance: int, refresh_count: int) -> Dictionary:
	return {
		"offers": rows.duplicate(true),
		"scrap": balance,
		"refresh_price": _shop_refresh_price(refresh_count),
	}

func get_shop_offer_state(room: Node) -> Dictionary:
	if not is_shop_room_active(room):
		return {}
	_ensure_shop_visit(room)
	return _shop_state(_shop_offer_rows, temporary_scrap, _shop_refresh_count)

func _can_change_shop_stock(room: Node) -> bool:
	return (
		is_shop_room_active(room) and not transition_pending and not _restart_in_progress
		and not is_instance_valid(_technical_error_layer) and not is_instance_valid(_transition_fade_layer)
		and _shop_visit_room_id == room.get_instance_id() and _owned_shop_pause
		and _shop_pause_room_id == room.get_instance_id() and get_tree().paused
	)

func _stock_signature(rows: Array[Dictionary]) -> Array[String]:
	var keys: Array[String] = []
	for offer: Dictionary in rows:
		var row: Dictionary = offer["row"]
		keys.append("%s:%s:%d" % [offer["kind"], offer["offer_id"], int(row.get("rank_before", 0))])
	keys.sort()
	return keys

func refresh_shop_stock(room: Node, expected_price: int, present_stock: Callable) -> bool:
	if not _can_change_shop_stock(room) or not present_stock.is_valid():
		return false
	var price := _shop_refresh_price(_shop_refresh_count)
	if price < 0 or expected_price != price or temporary_scrap < price:
		return false
	var room_player := _find_player(room)
	if room_player == null or room_player.health == null or room_player.is_dead:
		return false
	var current_signature := _stock_signature(_shop_offer_rows)
	var next_count := _shop_refresh_count + 1
	for attempt in 8:
		var replacement := _generate_shop_stock(room, next_count, attempt)
		if replacement.is_empty() or _stock_signature(replacement) == current_signature:
			continue
		var preview := _shop_state(replacement, temporary_scrap - price, next_count)
		if not bool(present_stock.call(preview)):
			return false
		_shop_refresh_count = next_count
		_shop_offer_rows = replacement
		temporary_scrap -= price
		temporary_scrap_changed.emit(temporary_scrap, -price)
		return true
	return false

func _shop_item_rarity_surcharge(rarity: int) -> int:
	match rarity:
		ShopItemCatalogScript.Rarity.COMUM: return 0
		ShopItemCatalogScript.Rarity.INCOMUM: return maxi(shop_uncommon_surcharge, 0)
		ShopItemCatalogScript.Rarity.RARO: return maxi(shop_rare_surcharge, 0)
		ShopItemCatalogScript.Rarity.EPICO: return maxi(shop_epic_surcharge, 0)
		ShopItemCatalogScript.Rarity.LENDARIO: return maxi(shop_legendary_surcharge, 0)
	return 0

func purchase_shop_offer(room: Node, offer_index: int, offer_id: StringName, expected_price: int) -> bool:
	if not _can_change_shop_stock(room):
		return false
	if offer_index < 0 or offer_index >= _shop_offer_rows.size():
		return false
	var offer: Dictionary = _shop_offer_rows[offer_index]
	if (
		StringName(offer.get("offer_id", &"")) != offer_id
		or bool(offer.get("purchased", false)) or int(offer.get("price", -1)) != expected_price
	):
		return false
	var room_player: Player = _find_player(room)
	if room_player == null or room_player.health == null or room_player.is_dead:
		return false
	if expected_price < 0 or temporary_scrap < expected_price:
		return false
	var row_variant: Variant = offer.get("row", {})
	if typeof(row_variant) != TYPE_DICTIONARY:
		return false
	var row: Dictionary = row_variant
	var kind: StringName = StringName(offer.get("kind", &"upgrade"))
	var acquired_upgrade_id: StringName = &""
	var previous_upgrade_rank := 0
	if kind == &"item":
		var item_id: StringName = StringName(offer.get("item_id", &""))
		var current_level := _run_build.item_level_for(item_id)
		if (
			item_id != offer_id or not ShopItemCatalogScript.is_known_item_id(item_id)
			or current_level != int(row.get("rank_before", -1))
			or current_level >= ShopItemCatalogScript.max_level_for(item_id)
		):
			return false
		if not _run_build.add_item(item_id):
			return false
	else:
		if kind != &"upgrade":
			return false
		var upgrade_id: StringName = StringName(offer.get("upgrade_id", &""))
		var current_rank: int = _run_build.count_for(upgrade_id)
		if (
			upgrade_id != offer_id or current_rank != int(row.get("rank_before", -1))
			or not UpgradeCatalogScript.can_acquire(upgrade_id, current_rank, room_player.health.get_base_maximum_health())
			or _run_build.total_count() >= RunBuild.MAX_UPGRADES
		):
			return false
		if not _run_build.add_upgrade(upgrade_id):
			return false
		acquired_upgrade_id = upgrade_id
		previous_upgrade_rank = current_rank
	room_player.apply_run_build(_run_build, acquired_upgrade_id, previous_upgrade_rank)
	temporary_scrap -= expected_price
	offer["purchased"] = true
	_shop_offer_rows[offer_index] = offer
	temporary_scrap_changed.emit(temporary_scrap, -expected_price)
	return true

func _load_current_encounter(retry_proposal: Dictionary = {}) -> bool:
	if _run_ended:
		return false
	var proposal: Dictionary = retry_proposal.duplicate(true) if bool(retry_proposal.get("valid", false)) else _current_stage_proposal()
	if not bool(proposal.get("valid", false)):
		_present_technical_error(String(proposal.get("error", "descritor atual inválido")), proposal, null, &"initial_load", true)
		return false
	var candidate_result: Dictionary = _prepare_room_candidate(proposal)
	if not bool(candidate_result.get("valid", false)):
		_present_technical_error(String(candidate_result.get("error", "falha técnica ao preparar a sala")), proposal, null, &"initial_load", true)
		return false
	var candidate: Node = candidate_result.get("room") as Node
	room_container.add_child(candidate)
	var attached_result: Dictionary = _validate_attached_candidate(candidate)
	if not bool(attached_result.get("valid", false)):
		room_container.remove_child(candidate)
		candidate.queue_free()
		_present_technical_error(String(attached_result.get("error", "falha técnica ao validar jogador/HP")), proposal, null, &"initial_load", true)
		return false
	var candidate_player: Player = attached_result.get("player") as Player
	_commit_room_candidate(candidate, candidate_player, proposal, null)
	_dismiss_technical_error()
	_release_technical_error_pause()
	_start_current_room_cutscene_if_needed(false)
	return true

func _prepare_room_candidate(proposal: Dictionary) -> Dictionary:
	if not bool(proposal.get("valid", false)):
		return {"valid": false, "error": String(proposal.get("error", "proposta de sala inválida"))}
	var target_room: int = int(proposal.get("room", 0))
	var target_floor: int = int(proposal.get("floor", current_floor))
	var proposal_descriptor: Dictionary = proposal.get("descriptor", {})
	var is_final_boss: bool = StringName(proposal_descriptor.get("room_kind", &"")) == &"final_boss"
	var packed_scene: PackedScene = final_boss_room_scene if is_final_boss else (_boss_room_scene_for_floor(target_floor) if target_room > common_rooms_per_floor else common_room_scene)
	if packed_scene == null:
		return {"valid": false, "error": "ERRO: cena de sala destino não definida."}
	var next_room: Node = packed_scene.instantiate()
	if next_room == null:
		return {"valid": false, "error": "ERRO: não foi possível instanciar a cena destino."}
	next_room.process_mode = Node.PROCESS_MODE_DISABLED
	if not next_room.has_method("configure_run_managed"):
		next_room.free()
		return {"valid": false, "error": "ERRO: a cena de sala não oferece integração gerenciada."}
	if not next_room.has_signal("run_progression_ready"):
		next_room.free()
		return {"valid": false, "error": "ERRO: a sala não oferece o sinal run_progression_ready."}
	var descriptor: Dictionary = proposal_descriptor.duplicate(true)
	var floor_index: int = int(proposal.get("floor", current_floor))
	var room_index: int = int(proposal.get("room", current_room))
	var room_ordinal: int = 1 + (floor_index - 1) * (common_rooms_per_floor + 1) + (room_index - 1)
	descriptor["enemy_level"] = 1 if StringName(descriptor.get("room_kind", &"combat")) == &"shop" else maxi(room_ordinal, 1)
	descriptor["floor"] = maxi(floor_index, 1)
	var requested_seed: int = int(descriptor.get("room_seed", 0))
	if not bool(next_room.call("configure_run_managed", _run_build, not is_final_boss, requested_seed, descriptor, enemy_level_config)):
		var layout_error := ""
		if next_room.has_method("get_authored_layout_error"):
			layout_error = String(next_room.call("get_authored_layout_error"))
		next_room.free()
		var failure := "ERRO: não foi possível configurar a sala para esta run."
		if not layout_error.is_empty():
			failure += " Layout: " + layout_error
		return {"valid": false, "error": failure}
	return {"valid": true, "room": next_room}

func _validate_attached_candidate(candidate: Node) -> Dictionary:
	if candidate.has_method("is_authored_layout_valid") \
		and not bool(candidate.call("is_authored_layout_valid")):
		var layout_error := ""
		if candidate.has_method("get_authored_layout_error"):
			layout_error = String(candidate.call("get_authored_layout_error"))
		return {"valid": false, "error": "ERRO: a sala candidata falhou na validação ao entrar na árvore. " + layout_error}
	var candidate_player: Player = _find_player(candidate)
	if candidate_player == null or candidate_player.health == null:
		return {"valid": false, "error": "ERRO: a sala candidata não contém um jogador com PlayerHealth."}
	candidate_player.health.apply_permanent_health_bonus(_permanent_health_rank, _run_player_health < 0)
	if _run_player_health < 0:
		return {"valid": true, "player": candidate_player}
	if _run_player_health <= 0 or _run_player_max_health <= 0:
		return {"valid": false, "error": "ERRO: snapshot de HP inválido; a sala candidata foi descartada."}
	if not candidate_player.health.restore_health_for_room_transition(_run_player_health, _run_player_max_health):
		return {"valid": false, "error": "ERRO: não foi possível restaurar o HP na sala candidata."}
	return {"valid": true, "player": candidate_player}

func _commit_room_candidate(candidate: Node, candidate_player: Player, proposal: Dictionary, source: Node) -> void:
	if source != null:
		_close_shop_offer_for_room(source, false)
		_disconnect_room_player_signals(source)
	_commit_stage_proposal(proposal)
	current_room_instance = candidate
	_pendergast_climax_active = false
	var pendergast := candidate.get_node_or_null("Pendergast")
	if pendergast != null and pendergast.has_signal("phase_changed"):
		var phase_callback := Callable(self, "_on_pendergast_phase_changed")
		if not pendergast.is_connected("phase_changed", phase_callback):
			pendergast.connect("phase_changed", phase_callback)
	var candidate_combat_room := candidate.get_node_or_null("CombatRoom") as CombatRoom
	for label_name: String in ["CounterLabel", "StatusLabel", "RoomLabel", "BuildLabel"]:
		var label := candidate.get_node_or_null("CombatRoom/HUD/" + label_name) as CanvasItem
		if label != null:
			if label_name in ["CounterLabel", "StatusLabel"] and candidate_combat_room != null \
				and candidate_combat_room.is_target_objective():
				continue
			label.hide()
	_kit_healed_room_id = 0
	candidate.process_mode = Node.PROCESS_MODE_PAUSABLE
	_connect_room_player_signals(candidate, candidate_player)
	_connect_room_progression_signal(candidate)
	_connect_final_boss_clear_signal(candidate)
	_apply_run_upgrades(candidate)
	if _current_room_kind() == &"shop":
		_ensure_shop_visit(candidate)
	else:
		_shop_visit_room_id = 0
		_shop_offer_rows.clear()
	if source != null and _boss_reward_room_id == source.get_instance_id():
		_boss_reward_room_id = 0
		_boss_reward_name = ""
		_boss_reward_applied = false
	_update_hud("LOJA — SAÍDA LIBERADA" if _current_room_kind() == &"shop" else "ENCONTRO ATIVO")

func _connect_room_player_signals(room: Node, room_player: Player) -> void:
	if room == null or not is_instance_valid(room) or room_player == null or not is_instance_valid(room_player):
		return
	var room_id: int = room.get_instance_id()
	var health_callback := Callable(self, "_on_room_health_changed").bind(room)
	var died_callback := Callable(self, "_on_room_player_died").bind(room)
	if not room_player.health_changed.is_connected(health_callback):
		room_player.health_changed.connect(health_callback)
	if not room_player.died.is_connected(died_callback):
		room_player.died.connect(died_callback)
	_room_signal_connections[room_id] = {"player": room_player, "health": health_callback, "died": died_callback}
	_on_room_health_changed(room_player.current_health, room_player.maximum_health, room)

func _disconnect_room_player_signals(room: Node) -> void:
	if room == null or not is_instance_valid(room):
		return
	var room_id: int = room.get_instance_id()
	var connection_data: Dictionary = _room_signal_connections.get(room_id, {})
	var room_player: Player = connection_data.get("player") as Player
	var health_callback: Callable = connection_data.get("health", Callable())
	var died_callback: Callable = connection_data.get("died", Callable())
	if room_player != null and is_instance_valid(room_player):
		if health_callback.is_valid() and room_player.health_changed.is_connected(health_callback):
			room_player.health_changed.disconnect(health_callback)
		if died_callback.is_valid() and room_player.died.is_connected(died_callback):
			room_player.died.disconnect(died_callback)
	_room_signal_connections.erase(room_id)

func _connect_room_progression_signal(room: Node) -> void:
	if room == null or not is_instance_valid(room) or not room.has_signal("run_progression_ready"):
		return
	var progression_callback := Callable(self, "_on_room_progression_ready").bind(room)
	if not room.is_connected("run_progression_ready", progression_callback):
		room.connect("run_progression_ready", progression_callback, CONNECT_ONE_SHOT)

func _connect_final_boss_clear_signal(room: Node) -> void:
	if room == null or not is_instance_valid(room):
		return
	var combat_room := room.get_node_or_null("CombatRoom") as CombatRoom
	if combat_room == null:
		return
	var cleared_callback := Callable(self, "_on_final_boss_room_cleared").bind(room)
	if not combat_room.room_cleared.is_connected(cleared_callback):
		combat_room.room_cleared.connect(cleared_callback, CONNECT_ONE_SHOT)

func _on_final_boss_room_cleared(room: Node) -> void:
	if room != current_room_instance or _current_room_kind() != &"final_boss":
		return
	call_deferred("_notify_final_boss_progression_ready", room)

func _notify_final_boss_progression_ready(room: Node) -> void:
	if _run_ended or transition_pending or room != current_room_instance \
		or _current_room_kind() != &"final_boss" or not is_instance_valid(room):
		return
	var combat_room := room.get_node_or_null("CombatRoom") as CombatRoom
	if combat_room == null or not combat_room.room_is_cleared:
		return
	if room.has_method("_notify_run_progression_ready"):
		room.call("_notify_run_progression_ready")

func _transition_source_matches(room: Node, transition_token: int, allow_detached: bool = false) -> bool:
	if _run_ended or _restart_in_progress or room == null or not is_instance_valid(room) \
		or room != current_room_instance or not room.has_method("get_managed_transition_token"):
		return false
	if not allow_detached and not room.is_inside_tree():
		return false
	return int(room.call("get_managed_transition_token")) == transition_token

func _present_recoverable_transition_error(source: Node, transition_token: int, message: String, proposal: Dictionary) -> void:
	if _run_ended or _restart_in_progress:
		_finish_managed_transition(false)
		return
	if source == null or not is_instance_valid(source) or source != current_room_instance:
		transition_pending = true
		_present_technical_error(message, proposal, null, &"", false)
		return
	if not source.is_inside_tree():
		room_container.add_child(source)
	if not source.has_method("recover_managed_transition_failure") \
		or not bool(source.call("recover_managed_transition_failure", transition_token, message)):
		transition_pending = true
		_present_technical_error(message + " A sala concluída não pôde ser reativada com segurança.", proposal, null, &"", false)
		return
	_pending_stage_proposal = proposal.duplicate(true) if bool(proposal.get("valid", false)) else {}
	_pending_stage_source = source
	_connect_room_progression_signal(source)
	transition_pending = true
	_update_hud("ERRO TÉCNICO NA PRÓXIMA SALA")
	_present_technical_error(message, proposal, source, &"", false)

func _present_restart_only_technical_error(message: String, proposal: Dictionary) -> void:
	if _run_ended or _restart_in_progress:
		return
	transition_pending = true
	_present_technical_error(message, proposal, null, &"", false)

func _on_room_progression_ready(transition_token: int, room: Node) -> void:
	if _run_ended or transition_pending or room != current_room_instance:
		return
	if not _transition_source_matches(room, transition_token):
		return
	if _current_room_kind() in [&"combat", &"boss"]:
		_completed_combat_rooms[Vector2i(current_floor, current_stage_index)] = true
	_pending_source_pause_handoff = _room_owns_transition_pause(room)
	_close_shop_offer_for_room(room, true)
	transition_pending = true
	call_deferred("_advance_after_room", room, transition_token)

func _advance_after_room(completed_room: Node, transition_token: int) -> void:
	if not _transition_source_matches(completed_room, transition_token):
		_pending_source_pause_handoff = false
		_present_restart_only_technical_error("ERRO: a sala concluída não está mais disponível para avançar.", _next_stage_proposal())
		return

	if _is_final_boss():
		_pending_source_pause_handoff = false
		_run_ended = true
		await _play_run_cutscene(&"run_victory")
		if not is_inside_tree() or is_queued_for_deletion():
			return
		_show_victory_screen()
		return

	if transition_delay > 0.0:
		_update_hud("SALA CONCLUÍDA. PRÓXIMA ETAPA EM %.1f s." % transition_delay)
		var delay_timer: SceneTreeTimer = get_tree().create_timer(transition_delay)
		await delay_timer.timeout
	else:
		_update_hud("SALA CONCLUÍDA. PREPARANDO PRÓXIMA ETAPA.")
	if not _transition_source_matches(completed_room, transition_token):
		_pending_source_pause_handoff = false
		_present_restart_only_technical_error("ERRO: a sala concluída deixou de estar disponível após a preparação.", _next_stage_proposal())
		return
	var source_pause_owned: bool = _pending_source_pause_handoff
	_pending_source_pause_handoff = false
	if source_pause_owned:
		_owned_reward_pause = false
	var tree: SceneTree = get_tree()
	_owned_transition_pause = not tree.paused or source_pause_owned
	if tree.paused and not _owned_transition_pause \
		and not _has_other_pause_owner() and not _active_run_cutscene_pause_owned:
		_owned_transition_pause = true
	if _owned_transition_pause and not tree.paused:
		tree.paused = true
	await _fade_managed_transition_to(1.0, 0.18)
	if not _transition_source_matches(completed_room, transition_token):
		_finish_managed_transition(false)
		if not _run_ended and not _restart_in_progress:
			_present_technical_error("ERRO: a origem da transição deixou de estar disponível após o fade.", _next_stage_proposal(), null, &"", false)
		return

	var proposal: Dictionary
	if _pending_stage_source == completed_room and bool(_pending_stage_proposal.get("valid", false)):
		proposal = _pending_stage_proposal.duplicate(true)
	else:
		proposal = _next_stage_proposal()
	if not bool(proposal.get("valid", false)):
		_present_recoverable_transition_error(completed_room, transition_token, String(proposal.get("error", "falha ao preparar a próxima etapa")), proposal)
		return
	_pending_stage_proposal = proposal.duplicate(true)
	_pending_stage_source = completed_room

	var candidate_result: Dictionary = _prepare_room_candidate(proposal)
	if not bool(candidate_result.get("valid", false)):
		_present_recoverable_transition_error(completed_room, transition_token, String(candidate_result.get("error", "falha técnica ao preparar a próxima sala")), proposal)
		return
	var candidate: Node = candidate_result.get("room") as Node
	var source_player: Player = _find_player(completed_room)
	if source_player == null or source_player.health == null or source_player.is_dead:
		candidate.free()
		if source_player != null and source_player.is_dead:
			_on_room_player_died(completed_room)
			_finish_managed_transition(false)
			return
		_present_recoverable_transition_error(completed_room, transition_token, "ERRO: não foi possível confirmar o estado de HP da sala concluída.", proposal)
		return
	var completed_combat_room: CombatRoom = completed_room.get_node_or_null("CombatRoom") as CombatRoom
	var completed_room_id: int = completed_room.get_instance_id()
	if (
		_current_room_kind() != &"shop" and completed_combat_room != null
		and completed_combat_room.room_is_cleared and completed_room_id != _kit_healed_room_id
	):
		var repair_level: int = _run_build.item_level_for(&"kit_remendo")
		if repair_level > 0:
			source_player.health.heal(repair_level)
		_kit_healed_room_id = completed_room_id
	_run_player_health = source_player.health.current_health
	_run_player_max_health = source_player.health.maximum_health
	if _run_player_health <= 0 or _run_player_max_health <= 0:
		candidate.free()
		_present_recoverable_transition_error(completed_room, transition_token, "ERRO: snapshot de HP inválido na sala concluída.", proposal)
		return

	room_container.remove_child(completed_room)
	await get_tree().process_frame
	var source_is_detached: bool = is_instance_valid(completed_room) and not completed_room.is_inside_tree()
	if not source_is_detached or not _transition_source_matches(completed_room, transition_token, true):
		candidate.free()
		if is_instance_valid(completed_room) and completed_room == current_room_instance \
			and not completed_room.is_inside_tree():
			room_container.add_child(completed_room)
		if _run_ended or _restart_in_progress:
			_finish_managed_transition(false)
			return
		_finish_managed_transition(false)
		_present_technical_error("ERRO: a sala concluída deixou de ser uma origem válida durante a preparação.", proposal, null, &"", false)
		return

	room_container.add_child(candidate)
	var attached_result: Dictionary = _validate_attached_candidate(candidate)
	if not bool(attached_result.get("valid", false)):
		room_container.remove_child(candidate)
		candidate.queue_free()
		await get_tree().process_frame
		if is_instance_valid(completed_room) and completed_room == current_room_instance \
			and not completed_room.is_inside_tree():
			room_container.add_child(completed_room)
		if _run_ended or _restart_in_progress:
			_finish_managed_transition(false)
			return
		_present_recoverable_transition_error(completed_room, transition_token, String(attached_result.get("error", "falha técnica ao validar a próxima sala")), proposal)
		return
	var source_remains_detached: bool = is_instance_valid(completed_room) and not completed_room.is_inside_tree()
	if not source_remains_detached or not _transition_source_matches(completed_room, transition_token, true):
		room_container.remove_child(candidate)
		candidate.queue_free()
		await get_tree().process_frame
		if is_instance_valid(completed_room) and completed_room == current_room_instance \
			and not completed_room.is_inside_tree():
			room_container.add_child(completed_room)
		if _run_ended or _restart_in_progress:
			_finish_managed_transition(false)
			return
		_finish_managed_transition(false)
		_present_technical_error("ERRO: a origem da transição mudou antes da confirmação da sala candidata.", proposal, null, &"", false)
		return

	var candidate_player: Player = attached_result.get("player") as Player
	_commit_room_candidate(candidate, candidate_player, proposal, completed_room)
	completed_room.queue_free()
	_pending_stage_proposal.clear()
	_pending_stage_source = null
	transition_pending = false
	await _fade_managed_transition_to(0.0, 0.22)
	if _run_ended or _restart_in_progress:
		_finish_managed_transition(false)
		return
	if not is_instance_valid(current_room_instance) or not current_room_instance.is_inside_tree():
		_finish_managed_transition(false)
		_present_restart_only_technical_error("ERRO: a sala candidata deixou de estar disponível após o commit.", _current_stage_proposal())
		return
	_finish_managed_transition(true)

func _boss_reward_is_applied_for(room: Node) -> bool:
	return room != null and is_instance_valid(room) \
		and _boss_reward_applied and _boss_reward_room_id == room.get_instance_id()

func _update_hud(status_text: String) -> void:
	var stage_text: String
	if _current_room_kind() == &"final_boss":
		stage_text = "CHEFE FINAL"
	elif _current_room_kind() == &"shop":
		stage_text = "LOJA"
	elif _is_boss_room():
		stage_text = "CHEFE"
	else:
		stage_text = "SALA %d/%d" % [current_room, common_rooms_per_floor]
	if progress_label != null:
		progress_label.text = "ANDAR %02d/%02d | %s" % [
			current_floor,
			floors_per_run,
			stage_text,
		]
	if status_label != null:
		status_label.text = status_text if _is_hud_actionable_status(status_text) else ""

func _is_hud_actionable_status(status_text: String) -> bool:
	return status_text.begins_with("ERRO") or status_text.begins_with("FALHA") \
		or status_text.contains("TENTAR DE NOVO")


func _show_victory_screen() -> void:
	_legitimate_run_end = true
	_show_run_summary(true, "")

func _show_game_over_screen(message_text: String = "O robô ficou sem energia.") -> void:
	if message_text != "O robô ficou sem energia.":
		_legitimate_run_end = false
		_show_legacy_game_over_screen(message_text)
		return
	_legitimate_run_end = true
	_show_run_summary(false, "ROBO SEM ENERGIA")

func _show_run_summary(is_victory: bool, cause_text: String) -> void:
	if not _run_ended or not _legitimate_run_end or is_instance_valid(_result_overlay):
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	if not _workshop_reward_staged:
		if is_victory:
			GameAudio.play_ui(&"run_complete")
		_workshop_reward = _completed_combat_rooms.size() + (3 if is_victory else 0)
		WorkshopSave.stage_reward(tree, _workshop_reward)
		_workshop_reward_staged = true
	_try_save_workshop_reward()
	if not tree.paused:
		_result_pause_owned = true
		tree.paused = true
	elif not _has_other_pause_owner():
		_result_pause_owned = true

	var overlay: CanvasLayer = CanvasLayer.new()
	overlay.name = "RunResultOverlay"
	overlay.layer = 90
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	_result_overlay = overlay

	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.031, 0.055, 0.078, 0.96)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.name = "ResultPanel"
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var panel_width: float = minf(720.0, maxf(240.0, viewport_size.x - 32.0))
	var panel_height: float = minf(360.0, maxf(220.0, viewport_size.y - 32.0))
	panel.custom_minimum_size = Vector2(panel_width, panel_height)
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color("#0C1B29")
	panel_style.border_color = Color("#D2A75C") if is_victory else Color("#B84B42")
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(0)
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 18
	panel_style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)

	var title_text: String = "RUN CONCLUIDA" if is_victory else "FIM DA RUN"
	var title_color: Color = Color("#D2A75C") if is_victory else Color("#E86B69")
	_add_result_bitmap_text(content, "Title", title_text, title_color, 36.0)

	var position_text: String = ("CHEGOU À LOJA APÓS SALA %02d" % current_room) if _current_room_kind() == &"shop" else ("CHEGOU AO ANDAR %02d, SALA %02d" % [current_floor, current_room])
	_add_result_bitmap_text(content, "ReachedPosition", position_text, Color("#E8D8B5"), 28.0)

	var acquisition_count: int = _run_build.total_count() if _run_build != null else 0
	var health_text: String = "HP %d/%d    UPGRADES %d    SUCATA %d" % [
		maxi(_run_player_health, 0),
		maxi(_run_player_max_health, 0),
		acquisition_count,
		temporary_scrap,
	]
	_add_result_bitmap_text(content, "RunState", health_text, Color("#B6BEC3"), 24.0)
	if not cause_text.is_empty():
		_add_result_bitmap_text(content, "Cause", cause_text, Color("#E8D8B5"), 24.0)

	_workshop_reward_label = _add_result_bitmap_text(content, "WorkshopReward", _workshop_reward_text(), Color("#D2A75C"), 24.0)
	if not _workshop_reward_saved:
		var retry_button := Button.new()
		retry_button.text = "TENTAR SALVAR MARCAS NOVAMENTE"
		retry_button.pressed.connect(_retry_workshop_reward)
		content.add_child(retry_button)
		_workshop_retry_button = retry_button
	_result_error_text = _add_result_bitmap_text(content, "ReturnError", "", Color("#E86B69"), 24.0)
	_result_error_text.visible = false

	var return_button: Button = Button.new()
	return_button.name = "ReturnToLobby"
	return_button.text = ""
	return_button.custom_minimum_size = Vector2(minf(panel_width - 48.0, 360.0), 52.0)
	return_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return_button.focus_mode = Control.FOCUS_ALL
	var button_normal: StyleBoxFlat = StyleBoxFlat.new()
	button_normal.bg_color = Color("#203E50")
	button_normal.border_color = Color("#879198")
	button_normal.set_border_width_all(2)
	button_normal.set_corner_radius_all(0)
	var button_hover: StyleBoxFlat = button_normal.duplicate() as StyleBoxFlat
	button_hover.bg_color = Color("#353B3B")
	button_hover.border_color = Color("#D2A75C")
	var button_pressed: StyleBoxFlat = button_normal.duplicate() as StyleBoxFlat
	button_pressed.bg_color = Color("#142C40")
	button_pressed.border_color = Color("#E8D8B5")
	return_button.add_theme_stylebox_override("normal", button_normal)
	return_button.add_theme_stylebox_override("hover", button_hover)
	return_button.add_theme_stylebox_override("pressed", button_pressed)
	return_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	content.add_child(return_button)
	_result_return_button = return_button
	return_button.pressed.connect(_return_to_lobby)
	_add_result_bitmap_text(
		return_button,
		"Text",
		"VOLTAR AO LOBBY",
		Color("#E8D8B5"),
		24.0
	)
	if is_instance_valid(_workshop_retry_button):
		_workshop_retry_button.grab_focus()
	else:
		return_button.grab_focus()

func _add_result_bitmap_text(
	parent: Node,
	node_name: String,
	value: String,
	font_color: Color,
	minimum_height: float
) -> Control:
	var frame: Control = Control.new()
	frame.name = node_name + "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(0.0, minimum_height)
	if parent is Container:
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(frame)

	var label: Control = Control.new()
	label.name = node_name
	label.set_script(HudBitmapTextScript)
	label.set("text", value)
	label.set("font_color", font_color)
	label.set("center_text", true)
	label.set("max_lines", 1)
	label.scale = Vector2(2.0, 2.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(label)
	frame.resized.connect(Callable(self, "_layout_result_bitmap_text").bind(frame, label))
	_layout_result_bitmap_text(frame, label)
	return label

func _layout_result_bitmap_text(frame: Control, label: Control) -> void:
	if not is_instance_valid(frame) or not is_instance_valid(label):
		return
	label.size = Vector2(frame.size.x * 0.5, 12.0)
	label.position = Vector2(0.0, floorf((frame.size.y - 22.0) * 0.5))


func _try_save_workshop_reward() -> void:
	if not _workshop_reward_saved:
		_workshop_reward_saved = WorkshopSave.save_pending_rewards(get_tree())

func _workshop_reward_text() -> String:
	if _workshop_reward_saved:
		return "MARCAS RECEBIDAS %d" % _workshop_reward
	return "MARCAS PENDENTES: %d" % WorkshopSave.pending_marks(get_tree())

func _retry_workshop_reward() -> void:
	_try_save_workshop_reward()
	if is_instance_valid(_workshop_reward_label):
		_workshop_reward_label.call("set_text", _workshop_reward_text())
	if _workshop_reward_saved:
		_workshop_retry_button.hide()
		_result_return_button.grab_focus()

func _return_to_lobby() -> void:
	if not _run_ended or not _legitimate_run_end or _returning_to_lobby \
		or is_instance_valid(_technical_error_layer) or not is_instance_valid(_result_overlay):
		return
	_returning_to_lobby = true
	if is_instance_valid(_result_return_button):
		_result_return_button.disabled = true
	if is_instance_valid(_result_error_text):
		_result_error_text.visible = false

	var source_room: Node = current_room_instance
	var source_process_mode: int = Node.PROCESS_MODE_INHERIT
	var source_process_mode_saved: bool = false
	if source_room != null and is_instance_valid(source_room):
		source_process_mode = source_room.process_mode
		source_room.process_mode = Node.PROCESS_MODE_DISABLED
		source_process_mode_saved = true

	RoomTransition.clear_pending_snapshot()
	await _fade_managed_transition_to(1.0, 0.18)

	if not _run_ended or not _legitimate_run_end or is_instance_valid(_technical_error_layer):
		if source_process_mode_saved and is_instance_valid(source_room):
			source_room.process_mode = source_process_mode
		_returning_to_lobby = false
		if is_instance_valid(_result_return_button):
			_result_return_button.disabled = false
		_hide_managed_transition_fade()
		return

	var tree: SceneTree = get_tree()
	if tree == null:
		_restore_failed_lobby_return(source_room, source_process_mode, source_process_mode_saved, false, false)
		return
	var pause_before_change: bool = tree.paused
	var released_result_pause: bool = _result_pause_owned and tree.paused
	if released_result_pause:
		tree.paused = false
	RoomTransition.clear_pending_snapshot()
	var change_error: int = tree.change_scene_to_file(LOBBY_SCENE_PATH)
	if change_error == OK:
		_result_pause_owned = false
		return
	_restore_failed_lobby_return(
		source_room,
		source_process_mode,
		source_process_mode_saved,
		released_result_pause,
		pause_before_change
	)

func _restore_failed_lobby_return(
	source_room: Node,
	source_process_mode: int,
	source_process_mode_saved: bool,
	restore_pause: bool,
	pause_before_change: bool
) -> void:
	if source_process_mode_saved and source_room != null and is_instance_valid(source_room):
		source_room.process_mode = source_process_mode
	var tree: SceneTree = get_tree()
	if restore_pause and tree != null:
		tree.paused = pause_before_change
	_returning_to_lobby = false
	if is_instance_valid(_result_return_button):
		_result_return_button.disabled = false
	if is_instance_valid(_result_error_text):
		_result_error_text.call("set_text", "FALHA AO ABRIR O LOBBY")
		_result_error_text.visible = true
	_hide_managed_transition_fade()

func _show_legacy_game_over_screen(message_text: String) -> void:
	var tree := get_tree()
	if tree != null:
		if not tree.paused:
			_result_pause_owned = true
			tree.paused = true
		elif not _has_other_pause_owner():
			_result_pause_owned = true
	var overlay: CanvasLayer = CanvasLayer.new()
	overlay.name = "GameOverOverlay"
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.02, 0.04, 0.08, 0.94)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(backdrop)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(620.0, 280.0)
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color("#101c2c")
	panel_style.border_color = Color("#e86b69")
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 32
	panel_style.content_margin_right = 32
	panel_style.content_margin_top = 28
	panel_style.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	panel.add_child(content)
	var title: Label = Label.new()
	title.text = "RUN ENCERRADA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("#e86b69"))
	content.add_child(title)
	var message: Label = Label.new()
	message.text = message_text
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 20)
	content.add_child(message)
	var restart_button: Button = Button.new()
	restart_button.text = "TENTAR NOVAMENTE"
	restart_button.custom_minimum_size = Vector2(260.0, 54.0)
	restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_button.pressed.connect(_restart_run)
	content.add_child(restart_button)
	get_tree().paused = true


func _ensure_transition_fade() -> void:
	if is_instance_valid(_transition_fade_layer) and is_instance_valid(_transition_fade_rect):
		return
	_transition_fade_layer = CanvasLayer.new()
	_transition_fade_layer.name = "ManagedRoomTransitionFade"
	_transition_fade_layer.layer = 100
	_transition_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_transition_fade_layer)
	_transition_fade_rect = ColorRect.new()
	_transition_fade_rect.name = "Fade"
	_transition_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_transition_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition_fade_layer.add_child(_transition_fade_rect)

func _fade_managed_transition_to(target_alpha: float, duration: float) -> void:
	_ensure_transition_fade()
	if not is_instance_valid(_transition_fade_rect):
		return
	_transition_fade_rect.show()
	var start_alpha := _transition_fade_rect.color.a
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(_set_managed_fade_alpha, start_alpha, target_alpha, duration)
	await tween.finished

func _set_managed_fade_alpha(alpha: float) -> void:
	if not is_instance_valid(_transition_fade_rect):
		return
	var tint := _transition_fade_rect.color
	tint.a = clampf(alpha, 0.0, 1.0)
	_transition_fade_rect.color = tint

func _finish_managed_transition(release_owned_pause: bool) -> void:
	if is_instance_valid(_transition_fade_layer):
		_transition_fade_layer.queue_free()
	_transition_fade_layer = null
	_transition_fade_rect = null
	var tree: SceneTree = get_tree()
	var transition_pause_was_owned: bool = _owned_transition_pause and tree.paused
	_owned_transition_pause = false
	var owned_pause: bool = transition_pause_was_owned and not _has_other_pause_owner()
	if release_owned_pause and not _run_ended:
		var cutscene_id: StringName = _cutscene_id_for_room(current_room_instance)
		if not cutscene_id.is_empty() and not _shown_run_cutscenes.has(cutscene_id):
			_play_run_cutscene(cutscene_id, owned_pause)
			return
		if owned_pause:
			if not _has_other_pause_owner():
				tree.paused = false
	elif transition_pause_was_owned and owned_pause and tree.paused:
		# Failed transitions keep the pause, but transfer its owner to the error or
		# result screen instead of leaving the SceneTree paused without a claim.
		if _run_ended:
			_result_pause_owned = true
		else:
			_technical_error_pause_owned = true


func _start_current_room_cutscene_if_needed(pause_already_owned: bool) -> void:
	var cutscene_id: StringName = _cutscene_id_for_room(current_room_instance)
	if cutscene_id.is_empty() or _shown_run_cutscenes.has(cutscene_id):
		return
	_play_run_cutscene(cutscene_id, pause_already_owned)


func _cutscene_id_for_room(room: Node) -> StringName:
	if room == null or not is_instance_valid(room) or room != current_room_instance:
		return &""
	var room_kind: StringName = _current_room_kind()
	if room_kind == &"boss" and current_floor == 1 \
		and room.get_node_or_null("SupervisorCaldeira") != null:
		return &"supervisor_intro"
	if room_kind == &"combat" and current_floor == 2 and current_stage_index == 1:
		return &"floor2_arrival"
	if room_kind == &"boss" and current_floor == 2 \
		and room.get_node_or_null("RegenteCobre") != null:
		return &"regente_intro"
	if room_kind == &"final_boss" and room.get_node_or_null("Pendergast") != null:
		return &"pendergast_intro"
	return &""


func _play_run_cutscene(cutscene_id: StringName, pause_already_owned: bool = false) -> void:
	if cutscene_id.is_empty() or _shown_run_cutscenes.has(cutscene_id):
		_release_unclaimed_cutscene_pause(cutscene_id, pause_already_owned)
		return
	if is_instance_valid(_active_run_cutscene):
		if pause_already_owned:
			_active_run_cutscene_pause_owned = true
			if not get_tree().paused:
				get_tree().paused = true
		return
	var definition: Dictionary = RunCutscenesScript.get_cutscene(cutscene_id)
	if definition.is_empty():
		_release_unclaimed_cutscene_pause(cutscene_id, pause_already_owned)
		return
	var overlay: DialogueCutscene = DialogueCutsceneScene.instantiate() as DialogueCutscene
	if overlay == null:
		_release_unclaimed_cutscene_pause(cutscene_id, pause_already_owned)
		return
	overlay.configure(cutscene_id, definition)
	var tree: SceneTree = get_tree()
	var owns_pause: bool = pause_already_owned or not tree.paused
	if not tree.paused:
		tree.paused = true
	var meta_value: Dictionary = {
		"controller_instance_id": get_instance_id(),
		"overlay_instance_id": overlay.get_instance_id(),
	}
	var owns_pause_meta: bool = not tree.has_meta(RUN_CUTSCENE_ACTIVE_META)
	if owns_pause_meta:
		tree.set_meta(RUN_CUTSCENE_ACTIVE_META, meta_value)
	_shown_run_cutscenes[cutscene_id] = true
	_active_run_cutscene = overlay
	_active_run_cutscene_pause_owned = owns_pause
	_active_run_cutscene_meta_owned = owns_pause_meta
	_active_run_cutscene_meta_value = meta_value
	_active_run_cutscene_id = cutscene_id
	add_child(overlay)
	await overlay.finished
	_cleanup_active_run_cutscene(overlay)
	if is_instance_valid(overlay):
		overlay.queue_free()

func _keep_active_run_cutscene_paused() -> void:
	if not is_instance_valid(_active_run_cutscene) or not _active_run_cutscene.is_inside_tree():
		return
	var tree := get_tree()
	if tree != null and not tree.paused:
		tree.paused = true
		_active_run_cutscene_pause_owned = true

func _release_unclaimed_cutscene_pause(cutscene_id: StringName, pause_already_owned: bool) -> void:
	if not pause_already_owned or (_run_ended and cutscene_id != &"run_victory"):
		return
	var tree := get_tree()
	if tree != null and tree.paused and not _has_other_pause_owner():
		tree.paused = false

func _cleanup_active_run_cutscene(expected_overlay: DialogueCutscene = null) -> void:
	if expected_overlay != null and _active_run_cutscene != expected_overlay:
		return
	var pause_owned := _active_run_cutscene_pause_owned
	var cutscene_id := _active_run_cutscene_id
	var meta_owned := _active_run_cutscene_meta_owned
	var meta_value: Variant = _active_run_cutscene_meta_value
	_active_run_cutscene = null
	_active_run_cutscene_pause_owned = false
	_active_run_cutscene_meta_owned = false
	_active_run_cutscene_meta_value = null
	_active_run_cutscene_id = &""
	var tree := get_tree()
	if tree != null and meta_owned and tree.has_meta(RUN_CUTSCENE_ACTIVE_META) \
		and tree.get_meta(RUN_CUTSCENE_ACTIVE_META) == meta_value:
		tree.remove_meta(RUN_CUTSCENE_ACTIVE_META)
	if tree != null and pause_owned and tree.paused \
		and (not _run_ended or cutscene_id == &"run_victory") \
		and not _has_other_pause_owner():
		tree.paused = false

func _hand_pause_to_active_cutscene() -> bool:
	if not is_instance_valid(_active_run_cutscene):
		return false
	_active_run_cutscene_pause_owned = true
	if not get_tree().paused:
		get_tree().paused = true
	return true

func _has_other_pause_owner() -> bool:
	if _owned_transition_pause or _owned_reward_pause or _owned_shop_pause \
		or _technical_error_pause_owned or _result_pause_owned \
		or (is_instance_valid(_active_reward_screen) and not _active_reward_screen.is_queued_for_deletion()):
		return true
	var tree := get_tree()
	if tree == null:
		return false
	var pause_menu := tree.root.get_node_or_null("PauseMenu")
	return pause_menu != null and pause_menu.has_method("is_pause_menu_open") \
		and bool(pause_menu.call("is_pause_menu_open"))

func _room_owns_transition_pause(room: Node) -> bool:
	if _owned_reward_pause:
		return true
	if _owned_shop_pause and room != null and is_instance_valid(room) \
		and room.get_instance_id() == _shop_pause_room_id:
		return true
	return room != null and is_instance_valid(room) \
		and is_instance_valid(_active_reward_screen) and not _active_reward_screen.is_queued_for_deletion() \
		and room.is_ancestor_of(_active_reward_screen)

func _hide_managed_transition_fade() -> void:
	if is_instance_valid(_transition_fade_rect):
		_set_managed_fade_alpha(0.0)
		_transition_fade_rect.hide()

func fail_managed_room_transition(room: Node, message: String) -> void:
	if _run_ended or room != current_room_instance:
		return
	_run_ended = true
	transition_pending = true
	_update_hud("FALHA NA TRANSIÇÃO: %s" % message)
	call_deferred("_present_managed_transition_failure")

func _present_managed_transition_failure() -> void:
	_finish_managed_transition(false)
	_owned_transition_pause = not get_tree().paused
	if _owned_transition_pause:
		get_tree().paused = true
	if _run_ended:
		_show_game_over_screen("A transição da sala falhou.")


func _present_technical_error(message: String, proposal: Dictionary, source: Node, retry_kind: StringName, allow_initial_retry: bool) -> void:
	if is_instance_valid(_technical_error_layer):
		_technical_error_layer.queue_free()
	_technical_error_source = source if source != null and is_instance_valid(source) \
		and source == current_room_instance and source.is_inside_tree() else null
	_technical_retry_kind = retry_kind
	_technical_retry_proposal = proposal.duplicate(true)
	var tree := get_tree()
	if not tree.paused:
		_technical_error_pause_owned = true
		tree.paused = true
	elif not _has_other_pause_owner():
		_technical_error_pause_owned = true
	var overlay := CanvasLayer.new()
	overlay.name = "ManagedRoomTechnicalError"
	overlay.layer = 200
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	_technical_error_layer = overlay
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.04, 0.08, 0.96)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820.0, 380.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#101c2c")
	panel_style.border_color = Color("#f0b35b")
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 30
	panel_style.content_margin_right = 30
	panel_style.content_margin_top = 26
	panel_style.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	panel.add_child(content)
	var title := Label.new()
	title.text = "ERRO TÉCNICO — RUN PRESERVADA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#f0b35b"))
	content.add_child(title)
	var details := Label.new()
	details.text = _technical_error_details(message, proposal)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.custom_minimum_size = Vector2(740.0, 190.0)
	content.add_child(details)
	if _technical_error_source != null:
		var return_button := Button.new()
		return_button.text = "VOLTAR À SALA CONCLUÍDA"
		return_button.custom_minimum_size = Vector2(300.0, 48.0)
		return_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		return_button.pressed.connect(_return_to_completed_room)
		content.add_child(return_button)
	elif allow_initial_retry:
		var retry_button := Button.new()
		retry_button.text = "TENTAR NOVAMENTE COM A MESMA SEED"
		retry_button.custom_minimum_size = Vector2(360.0, 48.0)
		retry_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		retry_button.pressed.connect(_retry_initial_load)
		content.add_child(retry_button)
	var restart_button := Button.new()
	restart_button.text = "REINICIAR RUN"
	restart_button.custom_minimum_size = Vector2(240.0, 42.0)
	restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_button.pressed.connect(_restart_run)
	content.add_child(restart_button)

func _technical_error_details(message: String, proposal: Dictionary) -> String:
	var floor_index: int = int(proposal.get("floor", current_floor))
	var room_index: int = int(proposal.get("room", current_room))
	var descriptor: Dictionary = proposal.get("descriptor", {})
	var destination_text := "Andar %d, sala %d" % [floor_index, room_index]
	var family_text := String(descriptor.get("family", proposal.get("last_family", "indisponível")))
	var room_seed_text := "indisponível"
	if descriptor.has("room_seed"):
		room_seed_text = str(int(descriptor.get("room_seed", 0)))
	destination_text += " — família %s, seed da sala %s" % [family_text, room_seed_text]
	return "%s\n\nSeed da run: %d\nDestino: %s" % [message, _resolved_run_seed, destination_text]

func _dismiss_technical_error() -> void:
	if is_instance_valid(_technical_error_layer):
		_technical_error_layer.queue_free()
	_technical_error_layer = null
	_technical_error_source = null

func _release_technical_error_pause() -> void:
	var should_resume := _technical_error_pause_owned
	_technical_error_pause_owned = false
	if not should_resume or not get_tree().paused:
		return
	if _hand_pause_to_active_cutscene() or _has_other_pause_owner():
		return
	get_tree().paused = false

func _return_to_completed_room() -> void:
	var source: Node = _technical_error_source
	if source == null or not is_instance_valid(source) or source != current_room_instance or not source.is_inside_tree():
		return
	_dismiss_technical_error()
	transition_pending = false
	_connect_room_progression_signal(source)
	_update_hud("SALA CONCLUÍDA — ATRAVESSE A SAÍDA PARA TENTAR DE NOVO")
	if is_instance_valid(_transition_fade_layer):
		_finish_managed_transition(true)
	else:
		_release_technical_error_pause()

func _retry_initial_load() -> void:
	if not is_instance_valid(_technical_error_layer) \
		or is_instance_valid(current_room_instance) \
		or _run_ended or _restart_in_progress \
		or _technical_error_source != null:
		return
	var retry_kind: StringName = _technical_retry_kind
	var retry_proposal: Dictionary = _technical_retry_proposal.duplicate(true)
	_dismiss_technical_error()
	if retry_kind == &"floor_plan" or _floor_room_descriptors.is_empty():
		if not _prepare_current_floor_plan():
			_present_technical_error(_initial_floor_plan_error, {}, null, &"floor_plan", true)
			return
		retry_proposal = _current_stage_proposal()
	if not bool(retry_proposal.get("valid", false)):
		retry_proposal = _current_stage_proposal()
	if not _load_current_encounter(retry_proposal):
		return
	_release_technical_error_pause()


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_active_run_cutscene) or not _run_ended \
		or _returning_to_lobby or not event is InputEventKey:
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo or key_event.keycode != KEY_R:
		return
	if _legitimate_run_end and is_instance_valid(_result_overlay) \
		and not is_instance_valid(_technical_error_layer):
		get_viewport().set_input_as_handled()
		_return_to_lobby()
	elif not _legitimate_run_end:
		get_viewport().set_input_as_handled()
		_restart_run()

func _restart_run() -> void:
	if (not _run_ended and not is_instance_valid(_technical_error_layer)) or _restart_in_progress:
		return
	_restart_in_progress = true
	_dismiss_technical_error()
	_technical_error_pause_owned = false
	_finish_managed_transition(false)
	get_tree().paused = false
	get_tree().reload_current_scene()
func _apply_reward(reward_name: String) -> void:
	match reward_name:
		"Núcleo de impacto":
			_damage_multiplier *= 1.25
		"Propulsor":
			_speed_multiplier *= 1.15
		"Esfera ampliada":
			_radius_multiplier *= 1.15


func _apply_run_upgrades(node: Node) -> void:
	if node is BallLauncher:
		(node as BallLauncher).set_run_reward_multipliers(
			_damage_multiplier,
			_speed_multiplier,
			_radius_multiplier
		)
	for child in node.get_children():
		_apply_run_upgrades(child)


func _find_player(node: Node) -> Player:
	if node is Player:
		return node as Player
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null


func _on_room_player_died(room: Node) -> void:
	if room != current_room_instance or _run_ended:
		return
	_close_shop_offer_for_room(room, true)
	_run_ended = true
	transition_pending = true
	_dismiss_technical_error()
	_technical_error_pause_owned = false
	_finish_managed_transition(false)
	if is_instance_valid(_active_reward_screen) and _active_reward_screen.has_method("cancel_offer"):
		_active_reward_screen.call("cancel_offer")
	call_deferred("_present_game_over_after_physics")

func _present_game_over_after_physics() -> void:
	_close_owned_reward_pause()
	if _run_ended:
		_show_game_over_screen()

func _close_owned_reward_pause() -> void:
	var should_resume := _owned_reward_pause and not _run_ended
	_owned_reward_pause = false
	if not should_resume or not get_tree().paused:
		return
	if _hand_pause_to_active_cutscene() or _has_other_pause_owner():
		return
	get_tree().paused = false

func _on_room_health_changed(current_health: int, maximum_health: int, room: Node) -> void:
	if room != current_room_instance or not is_instance_valid(room):
		return
	_run_player_health = current_health
	_run_player_max_health = maximum_health

func _discard_current_room(message: String) -> void:
	var room_to_discard := current_room_instance
	current_room_instance = null
	if is_instance_valid(room_to_discard):
		if room_to_discard.is_inside_tree():
			room_container.remove_child(room_to_discard)
		room_to_discard.queue_free()
	_present_technical_error(message, _current_stage_proposal(), null, &"initial_load", true)

func _fail_run(message: String) -> void:
	push_error("RunController: " + message)
	_update_hud(message)
	_present_technical_error(message, _current_stage_proposal(), current_room_instance, &"initial_load", current_room_instance == null)

func is_pause_menu_available() -> bool:
	if _run_ended or transition_pending or _restart_in_progress or is_instance_valid(_active_run_cutscene) \
		or is_instance_valid(_technical_error_layer) or is_instance_valid(_transition_fade_layer) \
		or is_instance_valid(_active_reward_screen) or not is_instance_valid(current_room_instance):
		return false
	if current_room_instance.has_method("is_gameplay_action_blocked") and bool(current_room_instance.call("is_gameplay_action_blocked", &"interact")):
		return false
	return true
