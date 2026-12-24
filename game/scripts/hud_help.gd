class_name HudHelp
extends PanelContainer
## The keys on a paper note. Each line leaves once its key was used, so what is left is what you haven't
## tried yet. In a fight the whole note steps aside. After a few won missions it no longer comes at all.

signal gone

const LINES := [["move", "Move"], ["attack", "Attack"], ["dodge", "Dodge"], ["gadgets", "Gadgets"], ["ultimate", "Ultimate"], ["belt", "Belt"], ["map", "Map"], ["emote", "Emotes"], ["pause", "Menu"]]
const PARTS := {"move": ["move_up", "move_left", "move_down", "move_right"], "gadgets": ["ability_1", "ability_2"], "belt": ["belt_1", "belt_2", "belt_3", "belt_4"]}
const PATIENCE := 45.0         ## seconds it lies there altogether; the rest can wait for the next mission
const WINS := 3

var _grid := GridContainer.new()
var _rows := {}                ## action -> [key, words]
var _aim: Label
var _time := 0.0
var _here := 1.0

static func wanted() -> bool:
	return Profile.data.wins < WINS and LINES.any(func(line): return not line[0] in Settings.get_value("learned"))

## A changed key has to be learned again.
static func forget(action: String) -> void:
	for family: String in PARTS:
		if action in PARTS[family]:
			action = family
	Settings.set_value("learned", Settings.get_value("learned").filter(func(a): return a != action))

func _init(aim_words: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_END
	add_theme_stylebox_override("panel", HudPlate.new(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(14, 6)))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_grid.columns = 4
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override("h_separation", 9)
	_grid.add_theme_constant_override("v_separation", 5)
	col.add_child(_grid)
	for line in LINES:
		if line[0] in Settings.get_value("learned"):
			continue
		var cap := HudKeycap.new(line[0], 15)
		cap.size_flags_horizontal = Control.SIZE_SHRINK_END
		var words := UiKit.label(line[1], 17)
		_grid.add_child(cap)
		_grid.add_child(words)
		_rows[line[0]] = [cap, words]
	if aim_words != "" and _rows.has("attack"):
		_aim = UiKit.label(aim_words, 17, UiKit.CORAL.lerp(UiKit.INK, 0.35))
		_aim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_aim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_aim.custom_minimum_size.x = 250.0      # as wide as the keys above
		col.add_child(_aim)
	UiKit.pop_in(self, 1.5)

func say(aim_words: String) -> void:
	if is_instance_valid(_aim):
		_aim.text = aim_words

## `busy`: something is fought, and the note would be in the way.
func step(busy: bool, delta: float) -> void:
	_here = move_toward(_here, 0.0 if busy else 1.0, delta * (5.0 if busy else 1.5))
	modulate.a = _here
	visible = _here > 0.0
	if visible:
		_time += delta
	for action: String in _rows:
		if PARTS.get(action, [action]).any(func(a): return Input.is_action_just_pressed(a)):
			_tick_off(action)
			break
	if _rows.is_empty() or _time > PATIENCE:
		gone.emit()

func _tick_off(action: String) -> void:
	var row: Array = _rows[action]
	_rows.erase(action)
	Settings.set_value("learned", Settings.get_value("learned") + [action])
	var tw := create_tween().set_parallel()
	for part: Control in row:
		tw.tween_property(part, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tw.chain().tween_callback(func():
		for part: Control in row:
			part.queue_free()
		if action == "attack" and is_instance_valid(_aim):
			_aim.queue_free()
		reset_size.call_deferred())
