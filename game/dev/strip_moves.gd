@tool
extends EditorScenePostImport
## Runs while an enemy model is imported. Each of the four files brings the same 95 animations; the
## ones no script or data file mentions are left out, which halves what a phone must keep in memory.
## Started using a new animation? Import the models again (delete game/.godot/imported/Skeleton_*,
## then tools/run --headless --import). rules_check tells when one is missing.

## Only toys that players dress up do these; they have a skeleton file of their own.
const HEROES_ONLY := ["1H_Melee_Attack_Stab", "1H_Ranged_Shoot", "2H_Ranged_Aiming", "2H_Ranged_Shoot"]

func _post_import(scene: Node) -> Object:
	var mentioned := mentions()
	var left_out := PackedStringArray()
	for player: AnimationPlayer in scene.find_children("*", "AnimationPlayer", true, false):
		for library in player.get_animation_library_list():
			for move in player.get_animation_library(library).get_animation_list():
				if not mentioned.has(str(move)):
					player.get_animation_library(library).remove_animation(move)
					left_out.append(move)
	scene.set_meta("left_out", left_out)
	return scene

## Every text in quotes in the game's scripts and data.
static func mentions() -> Dictionary:
	var out := {}
	var quoted := RegEx.create_from_string("\"([A-Za-z0-9_-]+)\"")
	for folder: String in ["res://scripts", "res://dev", "res://data", "res://data/worlds"]:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() in ["gd", "json"]:
				for found in quoted.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
					out[found.get_string(1)] = true
	for move in HEROES_ONLY:
		out.erase(move)
	return out
