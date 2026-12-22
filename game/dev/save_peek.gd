extends Node
## Development only: converts a copy of a save and prints what came out. --save=/abs/copy.json
func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save="):
			Profile._path = arg.get_slice("=", 1)
			Profile._load()
			var d: Dictionary = Profile.data
			print(d.name, " level ", d.level, " gold ", d.gold, " xp ", d.xp, " bag ", d.bag.size(), " class '", d["class"], "' volume ", Profile.account.volume)
			print(d.look)
			for b in d.builds: print(b.name, " ", b.equip, " ", b.talents)
			Profile._path = ""
	get_tree().quit()
