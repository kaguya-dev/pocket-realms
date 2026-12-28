class_name LobbyCreate
extends Control
## Makes a new toy in two steps: class, then look and name. Also asks the class of an old save's toy.

signal changed(loadout: Dictionary)          ## what the toy in the box should look like now
signal framed(part: String, back: bool)
signal finished(cls: String, called: String, look: Dictionary)
signal cancelled

# A first idea for every class, until you change something yourself.
const STARTS := {
	"guard": {"hair": "swept", "hair_color": "blond", "top": "knight", "legs": "knight", "hat": "knight", "cape": "knight"},
	"brawler": {"hair": "mohawk", "hair_color": "ginger", "eyes": "sharp", "mood": "grumpy", "beard": "stubble", "top": "barbarian", "legs": "barbarian"},
	"tinker": {"hair": "curly", "hair_color": "auburn", "eyes": "round", "mood": "happy", "top": "mage", "legs": "mage", "face": "round_glasses", "back": "backpack"},
	"puppet": {"hair": "long", "hair_color": "violet", "eyes": "sleepy", "mood": "cheeky", "top": "rogue", "legs": "rogue", "top_color": "charcoal", "face": "mask", "cape": "rogue", "cape_color": "grape"},
	"engineer": {"hair": "bun", "hair_color": "ginger", "eyes": "round", "mood": "happy", "skin": "honey", "top": "rogue", "legs": "barbarian", "top_color": "teal", "legs_color": "navy", "face": "square_glasses", "neck": "scarf", "neck_color": "honey", "back": "backpack"},
	"archer": {"hair": "ponytail", "hair_color": "auburn", "eyes": "round", "mood": "calm", "top": "rogue", "legs": "rogue", "top_color": "forest", "neck": "scarf", "back": "quiver"},
}
const NAMES := ["Bolt", "Pip", "Button", "Biscuit", "Tock", "Juno", "Marble", "Ziggy", "Olive", "Rusty", "Pogo", "Mabel", "Noodle", "Figaro", "Clover", "Tuba"]
const NOMES := ["Pipoca", "Biscoito", "Pingo", "Faísca", "Tico", "Gude", "Juca", "Paçoca", "Nina", "Bolota", "Tampinha", "Jujuba", "Pião", "Fubá", "Mel", "Trovão"]
const NAME_LENGTH := 14

var width := 800.0
var only_class := false          ## an old save's toy: it already has a name and a look
var _look := {}
var _own_look := false           # you changed something, so classes stop suggesting
var _tray: PanelContainer
var _heading: Label
var _hint: Label
var _panel: PanelContainer
var _classes := LobbyClasses.new()
var _editor := LobbyEditor.new()
var _go: Button
var _back: Button
var _forever: Label
var _plate: HBoxContainer        # the name, and a dice for one
var _foot: HBoxContainer
var _name := LineEdit.new()

func _init(toy := {}, called := "") -> void:
	only_class = not toy.is_empty()
	_look = toy.look if only_class else Loadout.look(STARTS.guard)
	_name.text = called
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_panel()
	_build_side()
	_classes.chosen.connect(_choose)
	_editor.picked.connect(func(part, id): _look[part] = id; _edited())
	_editor.shuffled.connect(func(changes): _look.merge(changes, true); _edited())
	_editor.framed.connect(func(part, back):
		if _editor.visible:
			framed.emit(part, back)
			_editor.turned(back))

func _ready() -> void:
	_classes.show_class(_classes.cls)
	_show_step(true)

func _build_panel() -> void:
	_panel = LobbyKit.board(LobbyKit.OAK, 9)
	add_child(_panel)
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_right = -16
	_panel.offset_top = 8
	_panel.offset_bottom = -8
	_tray = LobbyKit.felt(Color("3f6f9e"), 14)
	_panel.add_child(_tray)
	var stack := LobbyKit.column(10)
	_tray.add_child(stack)
	stack.add_child(_classes)
	stack.add_child(_editor)
	_foot = LobbyKit.row(12)
	stack.add_child(_foot)
	_forever = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.GOLD))
	_forever.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_foot.add_child(_forever)
	_go = LobbyKit.go_button("", 24)
	_go.custom_minimum_size.x = 250
	_go.pressed.connect(_next)
	_foot.add_child(_go)

func _build_side() -> void:
	_heading = UiKit.sign_text("", 36)
	_heading.position = Vector2(28, 14)
	add_child(_heading)
	_hint = LobbyKit.wrapped(UiKit.sign_text("", UiKit.BODY))
	_hint.position = Vector2(30, 60)
	add_child(_hint)
	_back = LobbyKit.button("Back", UiKit.SAND, UiKit.BUTTON, "ui_back")
	_back.custom_minimum_size = Vector2(110, LobbyKit.tap(52))
	_back.pressed.connect(back)
	add_child(_back)
	_back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	_back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate = LobbyKit.row(12)
	_name.max_length = NAME_LENGTH
	_name.placeholder_text = "Name your toy"
	_name.custom_minimum_size = Vector2(0, LobbyKit.tap(52))
	_name.add_theme_font_size_override("font_size", UiKit.BUTTON)
	_name.text_submitted.connect(func(_t): _next())
	LobbyKit.grow(_name)
	_plate.add_child(_name)
	var dice := LobbyKit.sign_button("dice", UiKit.SAND, 52, "Any name")
	dice.pressed.connect(func(): _name.text = (NOMES if TranslationServer.get_locale().begins_with("pt") else NAMES).pick_random())
	_plate.add_child(dice)
	LobbyKit.grow(_plate)
	_foot.add_child(_plate)
	_foot.move_child(_plate, 0)

func _show_step(classes: bool) -> void:
	_classes.visible = classes
	_editor.visible = not classes
	var room := get_viewport_rect().size.x
	width = minf(800.0, room - 250.0) if classes else minf(700.0, room - 250.0)
	_panel.offset_left = -width - 16
	_plate.visible = not classes
	_back.visible = not only_class
	_forever.visible = classes
	_hint.size.x = maxf(200.0, room - width - 70)
	if classes:
		_heading.text = "Pick a class" if not only_class else "Welcome back!"
		_hint.text = "First, who is this toy?" if not only_class else LobbyKit.t("Toys have classes now, so pick one for %s. Your level, gold and items all stay with you.") % _name.text
		_forever.text = "A class is for good. You can make more toys for the others."
		_choose(_classes.cls)
	else:
		_heading.text = "Dress it up"
		_hint.text = "You can change all of this later, too."
		_go.text = "Bring it to life"
		_editor.show_look(_look)
		_editor.open_part("hair")
	var wide := UiKit.title_font().get_string_size(tr(_heading.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	_heading.add_theme_font_size_override("font_size", clampi(int(36.0 * (room - width - 62.0) / wide), 24, 36))
	_focus.call_deferred()

func _focus() -> void:
	(_classes.first_focus() if _classes.visible else _editor.first_focus()).grab_focus(true)

func _choose(cls: String) -> void:
	if not _own_look and not only_class:
		_look = Loadout.look(STARTS[cls])
	_tray.add_theme_stylebox_override("panel", UiKit.block(Color(GameData.classes()[cls].color).darkened(0.5), 16, 14, 4))
	_go.text = LobbyKit.t("Be an %s" if GameData.classes()[cls].name.left(1) in "AEIOU" else "Be a %s") % LobbyKit.t(GameData.classes()[cls].name)
	framed.emit("whole", false)
	_tell()

func _edited() -> void:
	_own_look = true
	_editor.show_look(_look, _editor.notes)
	_tell()

func _tell() -> void:
	var cls := _classes.cls
	changed.emit(Loadout.clean({"class": cls, "look": _look, "equip": {"weapon": Loot.make(GameData.classes()[cls].weapons[0], 0, 1)}, "level": 1}))

func _next() -> void:
	if _classes.visible:
		if only_class:
			finished.emit(_classes.cls, "", {})
		else:
			_show_step(false)
	elif _name.text.strip_edges() == "":
		LobbyKit.wiggle(_plate)
		_name.placeholder_text = "Give it a name first"
		_name.add_theme_color_override("font_placeholder_color", UiKit.CORAL.darkened(0.15))
		_name.grab_focus()
		Sound.play("ui_error")
	else:
		finished.emit(_classes.cls, _name.text.strip_edges(), _look)

func back() -> void:
	if _editor.visible:
		_show_step(true)
	elif not only_class:
		cancelled.emit()

## Where the open space beside the panel is, as a share of the screen.
func free_share() -> float: return 1.0 - (width + 24.0) / get_viewport_rect().size.x
