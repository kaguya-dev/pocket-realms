class_name KeyMap
## Which key does what in a mission. Players change it in the settings; the menus keep their own keys.
## A key is written down as "key:81", "mouse:1", "pad:0" or "axis:5" (a trigger), so it fits the settings file.
##   KeyMap.first("dodge", "pad")            the key that counts, and that every picture shows
##   KeyMap.with("dodge", "pad", "pad:3")    the changes to save after picking another one
## "desk" is keyboard and mouse. Other keys an action has at first (arrows, right mouse button) stay until
## something else wants them.

const STANDARD := {
	"move_up": {"desk": ["key:87", "key:4194320"]}, "move_left": {"desk": ["key:65", "key:4194319"]},
	"move_down": {"desk": ["key:83", "key:4194322"]}, "move_right": {"desk": ["key:68", "key:4194321"]},
	"attack": {"desk": ["mouse:1"], "pad": ["pad:2"]}, "dodge": {"desk": ["key:32"], "pad": ["pad:0"]},
	"ability_1": {"desk": ["key:81", "mouse:2"], "pad": ["pad:3"]}, "ability_2": {"desk": ["key:69"], "pad": ["pad:1"]},
	"ultimate": {"desk": ["key:82"], "pad": ["pad:10"]}, "together": {"desk": ["key:70"], "pad": ["axis:5"]},      # see PartyFinisher
	"belt_1": {"desk": ["key:49"], "pad": ["pad:11"]}, "belt_2": {"desk": ["key:50"], "pad": ["pad:14"]},
	"belt_3": {"desk": ["key:51"], "pad": ["pad:12"]}, "belt_4": {"desk": ["key:52"], "pad": ["pad:13"]},
	"map": {"desk": ["key:77", "key:4194306"], "pad": ["pad:4"]}, "emote": {"desk": ["key:71"], "pad": ["pad:9"]}, "vote": {"desk": ["key:86"], "pad": ["pad:8"]},      # see SkipVote
	"mark": {"desk": ["mouse:3", "key:84"], "pad": ["pad:7"]},      # see HudPointers.mark
	"pause": {"desk": ["key:4194305"], "pad": ["pad:6"]}}
## What they are called, in the order of the list. "pause" can't be changed, or nobody would find back.
const NAMES := {"move_up": "Walk up", "move_left": "Walk left", "move_down": "Walk down", "move_right": "Walk right",
	"attack": "Attack", "dodge": "Dodge", "ability_1": "First gadget", "ability_2": "Second gadget", "ultimate": "Ultimate", "together": "Big Wind-Up",
	"belt_1": "Oil Can", "belt_2": "Firecracker", "belt_3": "Sour Candy", "belt_4": "Spare Key", "map": "Map", "emote": "Emotes", "vote": "Vote to skip", "mark": "Point at something"}
## Where a key that came with an update goes if somebody already uses its place for something else.
const SPARE := {"vote": {"desk": ["key:66", "key:78", "key:72", "key:74"], "pad": ["pad:7", "axis:4"]},
	"mark": {"desk": ["key:84", "key:88", "key:67", "key:66"], "pad": ["axis:4"]}}
const STICKS := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0], "move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0],
	"aim_left": [JOY_AXIS_RIGHT_X, -1.0], "aim_right": [JOY_AXIS_RIGHT_X, 1.0], "aim_up": [JOY_AXIS_RIGHT_Y, -1.0], "aim_down": [JOY_AXIS_RIGHT_Y, 1.0]}
const RESERVED := ["key:4194305", "pad:5", "pad:6"]      ## Esc, the maker's button and Start
const MOUSE := {1: "Click", 2: "R click", 3: "M click", 8: "Side 1", 9: "Side 2"}
const PAD := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "L3", 8: "R3", 9: "LB", 10: "RB", 11: "^", 12: "v", 13: "<", 14: ">"}
const SHORT := {"Control": "Ctrl", "Escape": "Esc", "BackSpace": "Bksp", "CapsLock": "Caps", "PageUp": "PgUp", "PageDown": "PgDn", "Delete": "Del", "Insert": "Ins", "QuoteLeft": "`",
	"Comma": ",", "Period": ".", "Slash": "/", "BackSlash": "\\", "Semicolon": ";", "Apostrophe": "'", "Minus": "-", "Equal": "=", "BracketLeft": "[", "BracketRight": "]"}

static var _mine := {"desk": {}, "pad": {}}      ## only what differs from STANDARD

static func side() -> String: return "pad" if InputMode.is_pad() else "desk"

static func first(action: String, on: String) -> String:
	return _mine[on].get(action, STANDARD[action].get(on, [""])[0])

## Every key of an action: the one that counts, and the others while nobody else needs them.
static func all(action: String, on: String) -> Array:
	var out := [first(action, on)]
	for code in STANDARD[action].get(on, []).slice(1):
		if code != out[0] and owner(code, on) == "":
			out.append(code)
	return out if out[0] != "" else []

## The action this key belongs to, or "".
static func owner(code: String, on: String) -> String:
	for action in STANDARD:
		if first(action, on) == code:
			return action
	return ""

static func changeable(on: String) -> Array:
	return NAMES.keys().filter(func(action): return STANDARD[action].has(on))

static func is_changed(on: String) -> bool: return not _mine[on].is_empty()

# --- Changing ------------------------------------------------------------------------

## The changes after giving `code` to `action`. If somebody has it already, the two trade places.
static func with(action: String, on: String, code: String) -> Dictionary:
	var out := _mine.duplicate(true)
	var other := owner(code, on)
	if other != "" and other != action:
		out[on][other] = first(action, on)
	out[on][action] = code
	return clean(out)

static func without(on: String) -> Dictionary:
	var out := _mine.duplicate(true)
	out[on] = {}
	return out

## Only changes that make sense: known actions, real keys, and no key twice.
static func clean(data: Variant) -> Dictionary:
	var out := {"desk": {}, "pad": {}}
	if not data is Dictionary:
		return out
	for on: String in out:
		var wanted: Variant = data.get(on)
		if not wanted is Dictionary:
			continue
		for action: String in changeable(on):
			var code: Variant = wanted.get(action)
			if code is String and may_use(code, on) and code != STANDARD[action][on][0]:
				out[on][action] = code
		_make_room(out[on], on)
		var used := {}
		for action: String in STANDARD:
			if STANDARD[action].has(on):
				used[out[on].get(action, STANDARD[action][on][0])] = true
		if used.size() < STANDARD.keys().filter(func(a): return STANDARD[a].has(on)).size():
			out[on] = {}
	return out

## Without this, one new key would throw away everything a player had changed.
static func _make_room(mine: Dictionary, on: String) -> void:
	var order := SPARE.keys()
	for action: String in order:
		var taken := {}
		for other: String in STANDARD:
			if order.find(other) > order.find(action) and not mine.has(other):
				continue      # it came later, so it makes room itself
			if other != action and STANDARD[other].has(on):
				taken[mine.get(other, STANDARD[other][on][0])] = true
		if taken.has(mine.get(action, STANDARD[action][on][0])):
			for code: String in [STANDARD[action][on][0]] + SPARE[action][on]:
				if not taken.has(code):
					mine[action] = code
					break

static func may_use(code: String, on: String) -> bool:
	var kind := code.get_slice(":", 0)
	var number := code.get_slice(":", 1)
	if code in RESERVED or not number.is_valid_int() or code != "%s:%d" % [kind, number.to_int()]:
		return false
	match kind:
		"key": return on == "desk" and OS.get_keycode_string(number.to_int()) != ""
		"mouse": return on == "desk" and MOUSE.has(number.to_int())
		"pad": return on == "pad" and PAD.has(number.to_int())
		"axis": return on == "pad" and number.to_int() in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
	return false

static func apply(changes: Dictionary) -> void:
	_mine = clean(changes)
	for action: String in STANDARD:
		InputMap.action_erase_events(action)
		for on in ["desk", "pad"]:
			for code: String in all(action, on):
				InputMap.action_add_event(action, to_event(code))
	for action: String in STICKS:
		if action.begins_with("move"):
			InputMap.action_add_event(action, stick(action))

static func stick(action: String) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = STICKS[action][0]
	e.axis_value = STICKS[action][1]
	return e

# --- Events and words ----------------------------------------------------------------

static func to_event(code: String) -> InputEvent:
	var number := code.get_slice(":", 1).to_int()
	match code.get_slice(":", 0):
		"mouse":
			var click := InputEventMouseButton.new()
			click.button_index = number as MouseButton
			return click
		"pad":
			var button := InputEventJoypadButton.new()
			button.button_index = number as JoyButton
			return button
		"axis":
			var pull := InputEventJoypadMotion.new()
			pull.axis = number as JoyAxis
			pull.axis_value = 1.0
			return pull
	var key := InputEventKey.new()
	key.physical_keycode = number as Key
	return key

## The key somebody just pressed, or "" for anything that is no press.
static func from_event(event: InputEvent) -> String:
	if event is InputEventKey and event.pressed and not event.echo:
		return "key:%d" % event.physical_keycode
	if event is InputEventMouseButton and event.pressed:
		return "mouse:%d" % event.button_index
	if event is InputEventJoypadButton and event.pressed:
		return "pad:%d" % event.button_index
	if event is InputEventJoypadMotion and event.axis_value > 0.6 and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return "axis:%d" % event.axis
	return ""

## Short enough for a drawn key. Letters are those printed on this keyboard.
static func words(code: String) -> String:
	var number := code.get_slice(":", 1).to_int()
	match code.get_slice(":", 0):
		"mouse": return TranslationServer.translate(MOUSE.get(number, "?"))
		"pad": return PAD.get(number, "?")
		"axis": return "LT" if number == JOY_AXIS_TRIGGER_LEFT else "RT"
	var printed := number
	if DisplayServer.get_name() != "headless" and number < KEY_SPECIAL:
		printed = DisplayServer.keyboard_get_label_from_physical(number as Key)
	var name := OS.get_keycode_string(printed if printed != 0 else number)
	name = SHORT.get(name, name.replace("Kp ", "Num "))
	return TranslationServer.translate(name) if name.length() > 1 else name

## What a drawn key shows for an action, or for a family of them: "move", "gadgets", "belt".
static func label(action: String, on: String) -> String:
	match action:
		"move":
			if on == "pad":
				return TranslationServer.translate("Stick")
			var ways := _labels(["move_up", "move_left", "move_down", "move_right"], on)
			return "".join(ways) if ways.all(func(w): return w.length() == 1) else " ".join(ways)
		"gadgets": return " ".join(_labels(["ability_1", "ability_2"], on))
		"belt":
			var all_four := _labels(["belt_1", "belt_2", "belt_3", "belt_4"], on)
			if all_four == ["1", "2", "3", "4"]:
				return "1-4"
			if on == "pad" and not _mine.pad.keys().any(func(a): return a.begins_with("belt")):
				return TranslationServer.translate("D-pad")
			return " ".join(all_four)
	return words(first(action, on))

static func _labels(actions: Array, on: String) -> Array: return actions.map(func(a): return words(first(a, on)))
