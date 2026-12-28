class_name Tips
## What to read while a mission loads: data/tips.json. "for" narrows a tip down to a device ("desk", "pad",
## "touch"), "party" or "alone", "engineer" (somebody here is one), or a world. {dodge} and the like become the key that does it now.

const FILE := "res://data/tips.json"

static var _all: Array = []
static var _bag: Array = []      ## not told yet, so nothing comes twice before everything came once

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all

static func pick(world := "") -> String:
	for round in 2:
		for i in _bag.size():
			if fits(all()[_bag[i]], world):
				return fill(all()[_bag.pop_at(i)].text)
		_bag = range(all().size())
		_bag.shuffle()
	return ""

static func fits(tip: Dictionary, world: String) -> bool:
	var wish: String = tip.get("for", "")
	match wish:
		"": return true
		"touch": return InputMode.is_touch()
		"pad": return InputMode.is_pad()
		"desk": return InputMode.is_mouse()
		"keys": return not InputMode.is_touch()
		"party": return Net.players.size() > 1
		"alone": return Net.players.size() < 2
		"engineer": return Net.players.values().any(func(p): return p.loadout["class"] == "engineer")
	return wish == world

static func fill(text: String) -> String:
	var out: String = TranslationServer.translate(text)
	for action: String in ["gadgets"] + KeyMap.STANDARD.keys():
		out = out.replace("{%s}" % action, HudKeycap.label(action))
	return out

## On a slip of paper near the bottom of the screen.
static func note(text: String, widest: float) -> Control:
	var sheet := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(22, 9))
	var words := UiKit.label(text, 20)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var needs := UiKit.text_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 6.0
	words.custom_minimum_size.x = minf(needs, widest - 44.0)
	if needs > widest - 44.0:
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet.add_child(words)
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_top = 0.88      # under the stand of the snow globe, whose plate has the name
	sheet.anchor_bottom = 0.88
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	return sheet
