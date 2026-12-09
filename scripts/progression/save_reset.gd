extends RefCounted

const WorkshopSave = preload("res://scripts/progression/workshop_save.gd")
const RoomTransition = preload("res://scripts/world/room_transition.gd")
const SESSION_INTRO_META: StringName = &"intro_completed_this_session"
const SESSION_TUTORIAL_META: StringName = &"lobby_tutorial_completed_this_session"

static func reset_to_first_launch(tree: SceneTree) -> bool:
	if tree == null or not WorkshopSave.clear_save_files():
		return false
	if tree.has_meta(WorkshopSave.PENDING_MARKS):
		tree.remove_meta(WorkshopSave.PENDING_MARKS)
	if tree.has_meta(SESSION_INTRO_META):
		tree.remove_meta(SESSION_INTRO_META)
	if tree.has_meta(SESSION_TUTORIAL_META):
		tree.remove_meta(SESSION_TUTORIAL_META)
	RoomTransition.clear_pending_snapshot()
	return true
