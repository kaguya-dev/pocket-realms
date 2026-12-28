class_name ForMe
## "Is it better for me?" One plain answer about a thing, for the class and the build in use: better, worse or
## different, and the one or two numbers that decide it. The bag, the shop, a trade and a find all ask here.

const MOST := 2
const COLORS := {"better": Color("4cae57"), "worse": Color("e0604f"), "different": Color("b39a80"), "same": Color("b39a80"),
	"later": Color("8f7fe0"), "locked": Color("9c8fb0"), "worn": Color("5b8fc9")}
const GLYPHS := {"better": "up", "worse": "down", "different": "swap", "same": "minus", "later": "up", "locked": "lock", "worn": "check"}
## In full, and short for when the numbers need the room.
const WORDS := {"better": ["Better for you", "Better"], "worse": ["Worse than yours", "Worse"], "different": ["Different, about as good", "Different"],
	"same": ["About as good as yours", "As good"], "worn": ["You wear this", "Worn"]}

## {kind, words: [long, short], numbers: [[stat, "+12%", good], ...]}, all in the language of the game.
static func of(item: Dictionary) -> Dictionary:
	var slot := LobbyItems.slot_of(item)
	var worn := Profile.equipped(slot)
	if worn and worn.uid == item.get("uid", ""):
		return _answer("worn")
	if Stats.too_high(item, Profile.data.level):
		var from := LobbyKit.t("You can wear this from level %d") % (int(item.level) - Stats.REACH)
		return {"kind": "locked", "words": [from, from], "numbers": []}
	var gain := Profile.gain(item)
	var numbers := _numbers(item)
	if gain > (1.001 if worn.is_empty() else 1.05):
		return _answer("better", numbers)
	if int(item.level) > Profile.data.level and Profile.gain(item, int(item.level)) > 1.05:
		var at := LobbyKit.t("Stronger for you from level %d") % item.level
		return {"kind": "later", "words": [at, at], "numbers": []}
	return _answer("worse" if gain < 0.95 else "different" if numbers else "same", numbers)

static func _answer(kind: String, numbers := []) -> Dictionary:
	numbers = numbers.duplicate()
	var first := numbers.find_custom(func(n): return n[2] == (kind == "better")) if kind in ["better", "worse"] else -1
	if first > 0:      # what makes it so comes first, then what speaks against it
		numbers.push_front(numbers.pop_at(first))
	return {"kind": kind, "words": WORDS[kind].map(func(w): return LobbyKit.t(w)), "numbers": numbers.slice(0, MOST)}

## What moves in Stats.score() when this is worn instead, the weightiest first.
static func _numbers(item: Dictionary) -> Array:
	var now := Profile.loadout()
	var then := now.duplicate(true)
	then.equip[LobbyItems.slot_of(item)] = item
	var a := Stats.compute(now)
	var b := Stats.compute(then)
	var found := []      # [weight, stat, text]
	var hit := Stats.might(b, b.type) / Stats.might(a, a.type)
	if absf(hit - 1.0) >= 0.005:
		found.append([0.75 * absf(log(hit)), b.type, "%+d%%" % roundi((hit - 1.0) * 100.0)])
	if absf(b.max_hp - a.max_hp) >= 0.5:
		found.append([absf(log(b.max_hp / a.max_hp)), "max_hp", "%+d" % roundi(b.max_hp - a.max_hp)])
	for one in [["crit", 0.75], ["haste", 0.75], ["armor", 0.6], ["ward", 0.4], ["focus", 0.25], ["cooldown", 0.25], ["lifesteal", 2.0], ["speed", 0.5], ["luck", 0.2], ["gold_find", 0.1], ["dodge", 0.2], ["range", 0.2], ["healing", 0.2], ["ult", 0.2]]:
		var by: float = b[one[0]] - a[one[0]]
		if absf(by) >= 0.005:
			found.append([absf(by) * one[1], one[0], LobbyItems.amount(one[0], by)])
	found.sort_custom(func(x, y): return x[0] > y[0])
	return found.map(func(f): return [f[1], f[2], not f[2].begins_with("-")])

static func _name(stat: String) -> String: return LobbyKit.t("Damage" if stat in ["phys", "magic"] else "Health" if stat == "max_hp" else GameData.item_rules().stats[stat].name)

## In one line of words, for a find in the middle of a mission.
static func line(item: Dictionary) -> String:
	var answer := of(item)
	var words: String = answer.words[0]
	if answer.kind in ["better", "worse", "different"] and answer.numbers:
		words = answer.words[1] + ": " + ", ".join(answer.numbers.map(func(n): return "%s %s" % [n[1], _name(n[0])]))
	return words

## The same as a ribbon across the tag: the one thing to read when you're in a hurry.
class Ribbon extends Control:
	const LETTERS := 19
	const PICTURE := 25.0
	var _answer: Dictionary
	var _pictures: Array[IconView] = []

	func _init(item: Dictionary) -> void:
		_answer = ForMe.of(item)
		custom_minimum_size = Vector2(0, 36)
		LobbyKit.grow(self)
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tooltip_text = ForMe.line(item)
		for number in _answer.numbers:
			var picture := IconView.new("stat", number[0], PICTURE)
			picture.size = Vector2.ONE * PICTURE
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(picture)
			_pictures.append(picture)
		resized.connect(queue_redraw)

	func _wide(text: String, letters: int) -> float: return UiKit.title_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x

	func _line_wide(words: String, letters: int) -> float:
		return 26.0 + _wide(words, letters) + _answer.numbers.reduce(func(sum, n): return sum + 12.0 + PICTURE + _wide(n[1], letters), 0.0)

	func _draw() -> void:
		var ci := get_canvas_item()
		var box := Rect2(-10, 2, size.x + 20, 30)
		var fold := PackedVector2Array([box.position, Vector2(box.end.x, 2), Vector2(box.end.x - 9, 17), Vector2(box.end.x, 32), Vector2(box.position.x, 32), Vector2(box.position.x + 9, 17)])
		HudArt.fill(ci, HudArt.grown(fold, 3.5), UiKit.INK)
		HudArt.fill(ci, fold, ForMe.COLORS[_answer.kind])
		var room := size.x - 6.0
		var letters := LETTERS
		var words: String = _answer.words[0]
		if _line_wide(words, letters) > room:
			words = _answer.words[1]
		while _line_wide(words, letters) > room and letters > 13:
			letters -= 1
		var x := (size.x - _line_wide(words, letters)) / 2.0
		LobbyGlyph.paint(self, ForMe.GLYPHS[_answer.kind], Rect2(x, 8, 19, 19), Color.WHITE)
		_write(words, x + 26.0, letters)
		x += 26.0 + _wide(words, letters)
		for i in _pictures.size():
			_pictures[i].position = Vector2(x + 12.0, 17.0 - PICTURE / 2.0)
			x += 12.0 + PICTURE
			_write(_answer.numbers[i][1], x, letters)
			x += _wide(_answer.numbers[i][1], letters)

	func _write(text: String, x: float, letters: int) -> void:
		var font := UiKit.title_font()
		draw_string_outline(font, Vector2(x, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, 7, UiKit.INK)
		draw_string(font, Vector2(x, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color.WHITE)
