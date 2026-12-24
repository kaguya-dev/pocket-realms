extends Node
## Portuguese for the whole game. English text in the code is the key, so a missing line simply
## stays English; dev/words_check lists what's missing.

func _enter_tree() -> void:
	var pt := Translation.new()
	pt.locale = "pt_BR"
	var files := ["res://data/pt_BR.json"]
	for file in DirAccess.get_files_at("res://data/pt"):
		if file.ends_with(".json"):
			files.append("res://data/pt/" + file)
	for file in files:
		var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
		for english in lines:
			pt.add_message(english, lines[english])
	TranslationServer.add_translation(pt)
