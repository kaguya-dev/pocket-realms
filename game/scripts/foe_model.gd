class_name FoeModel
## An enemy only to look at: dressed as in a mission, without anything that moves or thinks.

## Looks their own scripts put on, instead of a "dress" in the data.
const OWN := {"h_ghost": "res://scripts/haunted_ghost_look.gd", "h_jack": "res://scripts/haunted_jack_look.gd", "h_witch": "res://scripts/haunted_witch_look.gd",
	"h_bear": "res://scripts/haunted_bear_look.gd", "piggy": "res://scripts/piggy_look.gd", "mimic": "res://scripts/mimic_look.gd", "snatchet": "res://scripts/rival_look.gd"}

static func make(kind: String, on: Node) -> CharacterVisual:
	var data: Dictionary = GameData.enemies()[kind]
	var visual := CharacterVisual.new()
	on.add_child(visual)
	visual.setup(data.scene, [], Color(data.look.key))
	visual.scale = Vector3.ONE * float(data.look.size)
	FoeLook.dress(visual, data.look, kind)
	var dress: String = data.get("dress", OWN.get(kind, ""))
	if dress != "":
		var look: Object = load(dress).new(visual)
		if look.has_method("hang"):
			look.hang(visual)
		visual.set_meta("look", look)      # it would be gone otherwise
	visual.loop("Idle_Combat")
	return visual
