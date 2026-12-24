extends Node
## Portuguese for the whole game. English text in the code is the key, so a missing line simply
## stays English; dev/words_check lists what's missing.

func _enter_tree() -> void:
	var pt := Translation.new()
	pt.locale = "pt_BR"
	for file in ["pt_BR", "pt/haunted", "pt/future", "pt/frozen", "pt/desert", "pt/menus", "pt/menus_a", "pt/menus_b", "pt/bosses"]:
		var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))
		for english in lines:
			pt.add_message(english, lines[english])
	TranslationServer.add_translation(pt)
