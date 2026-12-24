class_name SettingsPopup
extends LobbyPopup
## The settings sign, the same one in the menu, the lobby and the pause menu. Everything applies at once.

const OFF_ON := [[false, "Off"], [true, "On"]]
const TABS := [["game", "Game"], ["picture", "Picture"], ["sound", "Sound"], ["controls", "Controls"]]
## key, name, explanation, and either the choices or "slider".
const GAME := [
	["language", "Language", "For every menu and every word in the game.", [["en", "English"], ["pt_BR", "Português (Brasil)"]]],
	["ui_size", "Interface size", "Large has bigger letters and buttons.", [["normal", "Normal"], ["large", "Large"]]],
	["pointer_size", "Pointer size", "The arrow in menus and the ring you aim with.", [["small", "Small"], ["normal", "Normal"], ["large", "Large"]]],
	["moves_by", "Leaps go", "Where gadgets and moves that carry you take you.", [["mouse", "To the mouse"], ["keys", "Where you walk"]]],
	["show_fps", "Frame counter", "Shows how many frames you get each second.", OFF_ON],
]
const GRAPHICS := [
	["preset", "Quality", "Sets all the picture options below in one go.", [["low", "Low"], ["medium", "Medium"], ["high", "High"]]],
	["fullscreen", "Fullscreen", "Fills the whole screen.", OFF_ON],
	["scale", "Resolution", "Lower is a bit blurry, but helps a slow PC the most.", "slider"],
	["shadows", "Shadows", "Soft shadows look best and cost the most.", [[0, "Off"], [1, "Simple"], [2, "Soft"]]],
	["smoothing", "Edge smoothing", "Hides the little stairs on slanted edges.", [[0, "Off"], [1, "Fast (FXAA)"], [2, "Good (MSAA 2x)"], [3, "Best (MSAA 4x)"]]],
	["blur", "Background blur", "Makes the world look like a tiny model.", OFF_ON],
	["scenery", "Grass and flowers", "How much grows on the islands.", "slider"],
	["effects", "Dust and sparks", "Less flies around in big fights. Warnings always stay.", "slider"],
	["fps_limit", "Frame limit", "The pace of your screen looks smoothest.", [[0, "Like the screen"], [30, "30"], [60, "60"], [120, "120"], [144, "144"], [-1, "No limit"]]],
	["vsync", "V-Sync", "Stops the picture from tearing in two.", OFF_ON],
]
## Phones have no window, no arrow and no choice about V-Sync, but they do have a battery.
const PHONE_SKIPS := ["vsync", "fullscreen", "fps_limit", "pointer_size", "moves_by"]
const PHONE_PACE := ["fps_limit", "Frame limit", "30 makes the battery last longer.", [[30, "30"], [60, "60"], [0, "Like the screen"]]]
const SOUND := [
	["music", "Music", "The tunes in the workshop and on missions.", "slider"],
	["sfx", "Sounds", "Hits, coins and buttons.", "slider"],
]
const KEYS := [["move", "Move"], ["attack", "Attack"], ["dodge", "Dodge"], ["gadgets", "Gadgets"], ["ultimate", "Ultimate"], ["belt", "Belt"], ["map", "Map"], ["emote", "Emotes"], ["pause", "Menu"]]
const FINGERS := [["Move", "Walk with your left thumb, anywhere on that side."], ["Attack", "Tap to attack. Hold until your weapon glows, then let go: a big move."],
	["Aim", "Drag from a button to aim, then let go."], ["Map", "Tap the compass to open it, and the map to close it."]]

var _tabs := {}              ## page name -> its button
var _scroll := ScrollContainer.new()
var _page := LobbyKit.column(12)
var _shown := ""
var _done: Button

func _init() -> void:
	super("Settings", 780)
	theme = LobbyKit.theme()
	add_to_group("input_mode")
	var line := LobbyKit.row(12)
	body.add_child(line)
	for tab in TABS:
		var b := LobbyKit.button(tab[1], UiKit.SAND, UiKit.BUTTON)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(show_page.bind(tab[0]))
		line.add_child(b)
		_tabs[tab[0]] = b
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	body.add_child(_scroll)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()       # room for the focus rings
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.add_child(_page)
	_scroll.add_child(margin)
	_done = buttons([["Done", UiKit.TEAL, "ui_back", null]])[0]
	_done.size_flags_horizontal = Control.SIZE_FILL
	bar.alignment = BoxContainer.ALIGNMENT_END
	_done.custom_minimum_size.x = 240
	_size_buttons()
	show_page("game")

## The list takes the height the screen has left, so Done stays in its place.
func _fit() -> void:
	if not is_inside_tree():
		return
	card.get_child(0).get_child(0).visible = size.y >= 640.0       # the tabs say enough on a short screen
	var others := card.get_combined_minimum_size().y - _window.get_combined_minimum_size().y
	others += body.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	var tall := clampf(size.y - others - 24.0, 120.0, 400.0)
	if not is_equal_approx(_scroll.custom_minimum_size.y, tall):
		_scroll.custom_minimum_size.y = tall
	super()

func _size_buttons() -> void:
	for id in _tabs:
		_tabs[id].custom_minimum_size.y = LobbyKit.tap(52)
	_done.custom_minimum_size.y = LobbyKit.tap(58)

func _enter_tree() -> void: Settings.changed.connect(_resize)
func _exit_tree() -> void: Settings.changed.disconnect(_resize)

## The interface size changes at once, also here.
func _resize() -> void:
	if _done.custom_minimum_size.y == LobbyKit.tap(58):
		return
	_size_buttons()
	for knob in _page.find_children("*", "", true, false):
		if knob is Picker or knob is Slide:
			knob.custom_minimum_size.y = LobbyKit.tap(48)
	_fit()

func input_mode_changed() -> void:
	if _shown == "controls":
		show_page(_shown)

func show_page(id: String) -> void:
	_shown = id
	for other: String in _tabs:
		LobbyKit.recolor(_tabs[other], UiKit.GOLD if other == id else UiKit.SAND)
	LobbyKit.clear(_page)
	_scroll.scroll_vertical = 0
	match id:
		"game": _add_options(_fitting(GAME))
		"picture": _add_options(_fitting(GRAPHICS) + ([PHONE_PACE] if Handheld.is_phone() else []))
		"sound": _add_options(SOUND)
		"controls": _add_controls()

func _fitting(list: Array) -> Array:
	return list.filter(func(option): return not option[0] in PHONE_SKIPS) if Handheld.is_phone() else list

func _add_options(list: Array) -> void:
	for option in list:
		var line := LobbyKit.row(18)
		_page.add_child(line)
		var words := LobbyKit.column(-2)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(LobbyKit.title(option[1], UiKit.BUTTON))
		words.add_child(LobbyKit.wrapped(UiKit.label(option[2], UiKit.BODY, UiKit.MUTED)))
		line.add_child(words)
		if option[3] is String:
			var room := Control.new()       # the slider writes its value here
			room.custom_minimum_size.x = Slide.NUMBER - 10.0
			line.add_child(room)
		var knob: Control = Slide.new(option[0]) if option[3] is String else Picker.new(option[0], option[3])
		knob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(knob)

## What does what, for the mouse, gamepad or fingers in use right now.
func _add_controls() -> void:
	if InputMode.is_touch():
		for entry in FINGERS:
			var words := LobbyKit.column(-2)
			words.add_child(LobbyKit.title(entry[0], UiKit.BUTTON))
			words.add_child(LobbyKit.wrapped(UiKit.label(entry[1], UiKit.BODY, UiKit.MUTED)))
			_page.add_child(words)
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 18)
	_page.add_child(grid)
	for entry in KEYS:
		var line := LobbyKit.row(12)
		LobbyKit.grow(line)
		var room := CenterContainer.new()
		room.custom_minimum_size.x = 104
		room.add_child(HudKeycap.new(entry[0], UiKit.BUTTON))
		line.add_child(room)
		var name := LobbyKit.title(entry[1], UiKit.BUTTON)
		name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(name)
		grid.add_child(line)
	_page.add_child(LobbyKit.wrapped(UiKit.label("A gamepad works, too. Press a button on it and this list changes." if not InputMode.is_pad() else "Aim with the right stick.", UiKit.BODY, UiKit.MUTED)))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return
	var by := 0
	if event is InputEventJoypadButton and event.pressed:
		by = int(event.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(event.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif event is InputEventKey and event.pressed and not event.echo:
		by = int(event.physical_keycode == KEY_E) - int(event.physical_keycode == KEY_Q)
	if by != 0:
		get_viewport().set_input_as_handled()
		var ids := _tabs.keys()
		var next: String = ids[posmod(ids.find(_shown) + by, ids.size())]
		show_page(next)
		_tabs[next].grab_focus()

## A wooden plate with an arrow on each side. Click an arrow, or press left and right.
class Picker extends Control:
	const WIDE := 290.0
	const ARROW := 48.0

	var _key := ""
	var _list: Array
	var _plate := UiKit.block(UiKit.SAND, 14, 0, 7)
	var _ring := LobbyKit.focus_ring(14)

	func _init(key: String, list: Array) -> void:
		_key = key
		_list = list
		custom_minimum_size = Vector2(WIDE, LobbyKit.tap(48))
		focus_mode = Control.FOCUS_ALL
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _enter_tree() -> void: Settings.changed.connect(queue_redraw)
	func _exit_tree() -> void: Settings.changed.disconnect(queue_redraw)

	func _at() -> int:
		return _list.find_custom(func(entry): return is_same(entry[0], Settings.get_value(_key)))

	func _step(by: int) -> void:
		var now := _at()
		# A custom mix lies outside the list; both arrows bring back the best ready-made one.
		Settings.set_value(_key, _list[_list.size() - 1 if now == -1 else posmod(now + by, _list.size())][0])
		Sound.play("ui_click")

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_step(-1 if event.position.x < ARROW else 1)
		elif event.is_action_pressed("ui_left"):
			_step(-1)
		elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
			_step(1)
		else:
			return
		accept_event()

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size)
		if has_focus(true):
			draw_style_box(_ring, all)
		draw_style_box(_plate, all)
		var middle := size.y / 2.0 - 1.5
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(size.x / 2.0 + side * (size.x / 2.0 - 16.0), middle)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 15, -11), tip + Vector2(-side * 15, 11)]), UiKit.INK)
		var now := _at()
		var text := tr("Custom" if now == -1 else _list[now][1])
		var font := UiKit.title_font()
		var tall := UiKit.BUTTON
		while tall > UiKit.SMALL and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x > size.x - ARROW * 2.0 + 6.0:
			tall -= 1
		draw_string(font, Vector2(ARROW - 6, middle + tall * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, size.x - ARROW * 2.0 + 12.0, tall, UiKit.INK)

## A coloured rod with a fat wooden bead, and its value beside it.
class Slide extends HSlider:
	const NUMBER := 62.0

	var _key := ""

	func _init(key: String) -> void:
		_key = key
		min_value = Settings.RANGES[key][0]
		max_value = Settings.RANGES[key][1]
		step = 0.05
		value = Settings.get_value(key)
		custom_minimum_size = Vector2(Picker.WIDE, LobbyKit.tap(48))
		var blank := StyleBoxEmpty.new()
		for style in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
			add_theme_stylebox_override(style, blank)
		var none := ImageTexture.create_from_image(Image.create(44, 44, false, Image.FORMAT_RGBA8))   # drawn by hand below
		for texture in ["grabber", "grabber_highlight", "grabber_disabled"]:
			add_theme_icon_override(texture, none)
		value_changed.connect(_moved)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _enter_tree() -> void: Settings.changed.connect(_follow)
	func _exit_tree() -> void: Settings.changed.disconnect(_follow)

	## A preset moves the beads, too.
	func _follow() -> void:
		set_value_no_signal(Settings.get_value(_key))
		queue_redraw()

	func _moved(v: float) -> void:
		if _key in ["music", "sfx"]:
			Sound.set_volume(_key, v)
			if _key == "sfx":
				Sound.play("ui_click")
		else:
			Settings.set_value(_key, v)
		queue_redraw()

	func _draw() -> void:
		var y := size.y / 2
		var x := lerpf(22, size.x - 22, (value - min_value) / (max_value - min_value))
		draw_line(Vector2(10, y), Vector2(size.x - 10, y), UiKit.INK, 22, true)
		draw_circle(Vector2(10, y), 11, UiKit.INK, true, -1, true)
		draw_circle(Vector2(size.x - 10, y), 11, UiKit.INK, true, -1, true)
		draw_line(Vector2(10, y), Vector2(size.x - 10, y), UiKit.SAND, 13, true)
		draw_line(Vector2(10, y), Vector2(x, y), UiKit.TEAL, 13, true)
		if has_focus(true):
			draw_circle(Vector2(x, y), 25, Color.WHITE, true, -1, true)
		draw_circle(Vector2(x, y + 2), 21, UiKit.INK, true, -1, true)
		draw_circle(Vector2(x, y - 1), 17, UiKit.CORAL, true, -1, true)
		draw_circle(Vector2(x - 5, y - 7), 4.5, Color(1, 1, 1, 0.7), true, -1, true)
		draw_string(UiKit.title_font(), Vector2(-NUMBER - 8, y + 7), "%d%%" % roundi(value * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, NUMBER, 20, UiKit.INK)
