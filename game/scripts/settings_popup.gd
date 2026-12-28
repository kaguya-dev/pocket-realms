class_name SettingsPopup
extends LobbyPopup
## The settings sign, the same one in the menu, the lobby and the pause menu. Everything applies at once.

const OFF_ON := [[false, "Off"], [true, "On"]]
const TABS := [["game", "Game"], ["picture", "Picture"], ["sound", "Sound"], ["controls", "Controls"], ["camera", "Camera"], ["comfort", "Comfort"]]
## Page -> groups of [heading, options]. An option is [key, name, explanation, and either the choices or "slider"].
const PAGES := {
	"game": [
		["Reading", [
			["language", "Language", "For every menu and every word in the game.", [["en", "English"], ["pt_BR", "Português (Brasil)"]]],
			["ui_size", "Interface size", "Large has bigger letters and buttons.", [["normal", "Normal"], ["large", "Large"]]],
			["subtitles", "Subtitle size", "What toys say in scenes.", [["small", "Small"], ["normal", "Normal"], ["large", "Large"]]]]],
		["In a mission", [
			["hud_show", "Signs and messages", "How much a mission writes on the screen. Danger is always shown.", [["calm", "Few"], ["normal", "Normal"], ["all", "Everything"]]],
			["numbers", "Damage numbers", "How much every hit took.", [["all", "Everybody's"], ["mine", "Only mine"], ["off", "Off"]]],
			["name_tags", "Names above friends", "Out of the way in a fight, always there, or never.", [["calm", "Not in fights"], ["always", "Always"], ["off", "Off"]]],
			["scenes", "Scenes", "Brief ones show only the best part.", [["full", "In full"], ["short", "Brief"], ["off", "Off"]]],
			["pointer_size", "Pointer size", "The arrow in menus and the ring you aim with.", [["small", "Small"], ["normal", "Normal"], ["large", "Large"]]]]]],
	"picture": [
		["The whole picture", [
			["preset", "Quality", "Sets everything under Details in one go.", [["low", "Low"], ["medium", "Medium"], ["high", "High"]]],
			["brightness", "Brightness", "For dark rooms and bright windows.", "slider"],
			["fullscreen", "Fullscreen", "Fills the whole screen.", OFF_ON]]],
		["Details", [
			["scale", "Resolution", "Lower is a bit blurry, but helps a slow PC the most.", "slider"],
			["shadows", "Shadows", "Soft shadows look best and cost the most.", [[0, "Off"], [1, "Simple"], [2, "Soft"]]],
			["smoothing", "Edge smoothing", "Hides the little stairs on slanted edges.", [[0, "Off"], [1, "Fast (FXAA)"], [2, "Good (MSAA 2x)"], [3, "Best (MSAA 4x)"]]],
			["blur", "Background blur", "Makes the world look like a tiny model.", OFF_ON],
			["scenery", "Grass and flowers", "How much grows on the islands.", "slider"],
			["effects", "Dust and sparks", "Less flies around in big fights. Warnings always stay.", "slider"]]],
		["Pace", [
			["fps_limit", "Frame limit", "The pace of your screen looks smoothest.", [[0, "Like the screen"], [30, "30"], [60, "60"], [120, "120"], [144, "144"], [-1, "No limit"]]],
			["vsync", "V-Sync", "Stops the picture from tearing in two.", OFF_ON],
			["show_fps", "Frame counter", "Shows how many frames you get each second.", OFF_ON]]]],
	"sound": [
		["", [
			["music", "Music", "The tunes in the workshop and on missions.", "slider"],
			["sfx", "Fights", "Hits, coins and gadgets.", "slider"],
			["surroundings", "Surroundings", "Gates, sand and other things the world does.", "slider"],
			["menu_sounds", "Menus", "Buttons, the map and Tic.", "slider"]]]],
	"camera": [
		["How lively it is", [
			["shake", "Camera shake", "How much big hits rattle the picture.", "slider"],
			["cam_sway", "Leaning and zooming", "Tilts when you run, moves closer on big blows.", OFF_ON],
			["cam_lead", "Looking ahead", "How far it drifts toward your pointer.", "slider"]]],
		["Where it is", [
			["cam_follow", "Following you", "Tight stays right with you, gliding is softer.", [["soft", "Gliding"], ["tight", "Tight"]]],
			["cam_far", "Distance", "Far shows more of the island, near more of your toy.", [["near", "Near"], ["normal", "Normal"], ["far", "Far"]]],
			["cam_boss", "Boss fights", "The camera makes room for the boss's face: a little, never, or as much as it takes.", [["auto", "Automatic"], ["near", "Near"], ["wide", "Wide"]]]]]],
	"comfort": [
		["Easier on the eyes", [
			["flashes", "Flashes", "Off: toys only glow a little when hit, and there are no big bursts of light.", OFF_ON],
			["patterns", "Warnings with patterns", "Stripes and a \"!\" on the floor, for eyes that mix up red and green.", OFF_ON],
			["hidden_line", "Outline behind things", "A line shows where toys are when a boss or a house hides them.", OFF_ON]]],
		["Easier on the hands", [
			["attack_mode", "Attack button", "One tap starts attacking, and the next one stops.", [["hold", "Hold"], ["tap", "Tap"]]],
			["aim_help", "Aim help", "Turns you a little toward the enemy you nearly point at.", [["off", "Off"], ["pad", "With a gamepad"], ["always", "Always"]]]]]]}
const LEAPS := ["moves_by", "Leaps go", "Where gadgets and moves that carry you take you.", [["mouse", "To the mouse"], ["keys", "Where you walk"]]]
const VIBRATION := ["vibration", "Vibration", "Your gamepad buzzes when something big happens.", "slider"]
## Phones have no window, no arrow and no choice about V-Sync, but they do have a battery.
const PHONE_SKIPS := ["vsync", "fullscreen", "pointer_size"]
const PHONE_PACE := ["fps_limit", "Frame limit", "30 makes the battery last longer.", [[0, "Off"], [60, "60"], [30, "30"]]]
const FINGERS := [["Move", "Walk with your left thumb, anywhere on that side."], ["Attack", "Tap to attack. Hold until your weapon glows, then let go: a big move."],
	["Aim", "Drag from a button to aim, then let go."], ["Map", "Tap the compass to open it, and the map to close it."],
	["Point at something", "Drag the face button onto a foe or a place. Everybody sees it, and bots go for the foe."]]

var _tabs := {}              ## page name -> its button
var _scroll := ScrollContainer.new()
var _page := LobbyKit.column(12)
var _shown := ""
var _done: Button
var _about: Button
var _over: LobbyPopup        ## a question or the credits, on top of this one

func _init() -> void:
	super("Settings", 820)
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
	_about = LobbyKit.SignedButton.new("info", "About the game")
	_about.pressed.connect(func(): _open_over(AboutPopup.new()))
	bar.add_child(_about)
	bar.move_child(_about, 0)
	bar.add_child(LobbyKit.space())
	bar.move_child(bar.get_child(-1), 1)
	_size_buttons()
	show_page("game")

func _fit() -> void:
	if is_inside_tree():
		_fit_list(_scroll, 440.0)
		super()

func _size_buttons() -> void:
	for id in _tabs:
		_tabs[id].custom_minimum_size.y = LobbyKit.tap(52)
	for b: Button in [_done, _about]:
		b.custom_minimum_size.y = LobbyKit.tap(58)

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

## Fingers, a gamepad and a mouse need different lines.
func input_mode_changed() -> void:
	if is_instance_valid(_over):
		await _over.closed
	if is_inside_tree() and _shown in ["controls", "comfort"]:
		show_page(_shown, false)

func show_page(id: String, from_the_top := true) -> void:
	_shown = id
	for other: String in _tabs:
		LobbyKit.recolor(_tabs[other], UiKit.GOLD if other == id else UiKit.SAND)
	LobbyKit.clear(_page)
	if from_the_top:
		_scroll.scroll_vertical = 0
	if id == "controls":
		_add_controls()
		return
	for group in PAGES[id]:
		var options := _fitting(group[1])
		if options:
			if group[0] != "":
				_add_heading(group[0])
			_add_options(options)
	if id == "game":
		_page.add_child(TelemetryPopup.line(_open_over))
		for line in StartOver.lines(_open_over):
			_page.add_child(line)

func _fitting(list: Array) -> Array:
	return list.map(func(option): return PHONE_PACE if Handheld.is_phone() and option[0] == "fps_limit" else option).filter(func(option):
		return not (Handheld.is_phone() and option[0] in PHONE_SKIPS or InputMode.is_touch() and option[0] == "aim_help"))

## A name on a stitched line.
func _add_heading(text: String) -> void:
	var line := LobbyKit.row(12)
	line.add_child(LobbyKit.title(text, UiKit.BODY, LobbyKit.DARK_OAK.darkened(0.25)))
	var thread := Control.new()
	LobbyKit.grow(thread)
	thread.draw.connect(func(): thread.draw_dashed_line(Vector2(0, thread.size.y / 2.0), Vector2(thread.size.x, thread.size.y / 2.0), Color(LobbyKit.DARK_OAK, 0.6), 2.5, 9.0, true, true))
	line.add_child(thread)
	_page.add_child(line)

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

# --- Keys ----------------------------------------------------------------------------

## What does what, for the mouse, gamepad or fingers in use right now.
func _add_controls() -> void:
	if InputMode.is_touch():
		for entry in FINGERS:
			var words := LobbyKit.column(-2)
			words.add_child(LobbyKit.title(entry[0], UiKit.BUTTON))
			words.add_child(LobbyKit.wrapped(UiKit.label(entry[1], UiKit.BODY, UiKit.MUTED)))
			_page.add_child(words)
		return
	var on := KeyMap.side()
	_add_options([VIBRATION if on == "pad" else LEAPS])
	_add_heading("Gamepad" if on == "pad" else "Mouse and keyboard")
	_page.add_child(LobbyKit.wrapped(UiKit.label("The left stick walks, the right one aims. Press a line to change its button." if on == "pad" else "Press a line to change its key. With a gamepad in your hands, this list shows its buttons.", UiKit.BODY, UiKit.MUTED)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	_page.add_child(grid)
	for action: String in KeyMap.changeable(on):
		grid.add_child(_key_line(action, on))
	var back := LobbyKit.SignedButton.new("turn", "Back to the usual keys")
	back.custom_minimum_size.y = LobbyKit.tap(52)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.disabled = not KeyMap.is_changed(on)
	back.pressed.connect(func(): _open_over(KeyAsk.usual(on)))
	_page.add_child(back)

func _key_line(action: String, on: String) -> Button:
	var b := LobbyKit.button("", UiKit.SAND)
	b.custom_minimum_size.y = LobbyKit.tap(54)
	LobbyKit.grow(b)
	b.set_meta("action", action)
	var line := LobbyKit.row(10)
	line.add_child(LobbyKit.trimmed(LobbyKit.title(KeyMap.NAMES[action], 20)))
	line.add_child(LobbyKit.centered(HudKeycap.new(action, 20)))
	LobbyKit.fill(b, line, Vector4(16, 3, 14, 8))
	b.pressed.connect(func(): _open_over(KeyAsk.new(action, on)))
	return b

func _open_over(box: LobbyPopup) -> void:
	_over = box
	box.closed.connect(func():
		if _shown == "controls" and box is KeyAsk:
			_show_keys_again.call_deferred(box.action))
	box.open(self, card.get_parent())

## The new key is on its line, and a gamepad stays where it was.
func _show_keys_again(action: String) -> void:
	show_page("controls", false)
	for b: Button in _page.find_children("*", "Button", true, false):
		if b.get_meta("action", "") == action:
			b.grab_focus(not InputMode.is_pad())

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_over) and not _over.is_queued_for_deletion():
		return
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
	var _dragged := false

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
		drag_started.connect(func(): _dragged = true)
		drag_ended.connect(func(changed: bool):
			_dragged = false
			if changed:
				_try_out())
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _enter_tree() -> void: Settings.changed.connect(_follow)
	func _exit_tree() -> void: Settings.changed.disconnect(_follow)

	## A preset moves the beads, too.
	func _follow() -> void:
		set_value_no_signal(Settings.get_value(_key))
		queue_redraw()

	func _moved(v: float) -> void:
		if _key in Settings.VOLUMES:
			Sound.set_volume(_key, v)
		else:
			Settings.set_value(_key, v)
		queue_redraw()
		if not _dragged:
			_try_out()

	## Hear, see or feel it once, after the bead was let go.
	func _try_out() -> void:
		match _key:
			"sfx", "surroundings", "menu_sounds": Sound.play({"sfx": "item", "surroundings": "gate_close", "menu_sounds": "ui_click"}[_key])
			"vibration": Rumble.buzz(0.6, 0.25)
			"shake": _rattle()

	func _rattle() -> void:
		var tw := create_tween()
		for i in 6:
			tw.tween_property(self, "position:x", _home() + (6.0 - i) * value * (1.0 if i % 2 else -1.0) * 1.5, 0.035)
		tw.tween_callback(get_parent().queue_sort)

	## Its place in the row, where a rattle ends.
	func _home() -> float: return get_parent().size.x - size.x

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
