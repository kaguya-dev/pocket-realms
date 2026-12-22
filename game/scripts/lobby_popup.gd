class_name LobbyPopup
extends Control
## A wooden sign that covers the screen until you close it. Used by the menu and the lobby.

signal closed

var body := LobbyKit.column(14)      ## put your content here
var card: PanelContainer
var _behind: Control
var _had_focus: Control

func _init(heading: String, width := 460.0, color := LobbyKit.OAK) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(UiKit.INK, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	card = LobbyKit.board(color, 18)
	middle.add_child(card)
	var stack := LobbyKit.column(12)
	card.add_child(stack)
	if heading != "":
		var sign := UiKit.sign_text(heading, 34)
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(sign)
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 20)
	sheet.custom_minimum_size.x = width
	stack.add_child(sheet)
	sheet.add_child(body)

## Opens over `behind`, which can't be focused until the popup closes.
func open(root: Control, behind: Control) -> void:
	_behind = behind
	_had_focus = root.get_viewport().gui_get_focus_owner()
	_behind.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	root.add_child(self)
	UiKit.pop_in(card)

func close() -> void:
	if is_queued_for_deletion():
		return
	_behind.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	if is_instance_valid(_had_focus) and _had_focus.is_visible_in_tree():
		_had_focus.grab_focus(true)
	closed.emit()
	queue_free()

## Buttons side by side: [[text, color, sound, action], ...]. The first one gets the focus.
func buttons(list: Array) -> void:
	var line := LobbyKit.row(12)
	body.add_child(line)
	for entry in list:
		var b := LobbyKit.button(entry[0], entry[1], 24, entry[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 58
		b.pressed.connect(func():
			close()
			if entry[3] is Callable:
				entry[3].call())
		line.add_child(b)
	line.get_child(0).ready.connect(func(): line.get_child(0).grab_focus(true), CONNECT_DEFERRED)

static func settings() -> LobbyPopup:
	var popup := LobbyPopup.new("Settings", 440)
	for entry in [["music", "Music"], ["sfx", "Sounds"]]:
		popup.body.add_child(LobbyKit.title(entry[1], 22))
		var slide := Slide.new(entry[0])
		popup.body.add_child(slide)
	popup.buttons([["Done", UiKit.TEAL, "ui_back", null]])
	return popup

## Volume slider: a coloured rod with a fat wooden bead.
class Slide extends HSlider:
	var _bus := ""

	func _init(bus: String) -> void:
		_bus = bus
		min_value = 0.0
		max_value = 1.0
		step = 0.05
		value = Profile.account.volume.get(bus, 0.8)
		custom_minimum_size = Vector2(0, 52)
		var blank := StyleBoxEmpty.new()
		for style in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
			add_theme_stylebox_override(style, blank)
		var none := ImageTexture.create_from_image(Image.create(44, 44, false, Image.FORMAT_RGBA8))   # drawn by hand below
		for texture in ["grabber", "grabber_highlight", "grabber_disabled"]:
			add_theme_icon_override(texture, none)
		value_changed.connect(_moved)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		drag_ended.connect(func(_c): Profile.save())
		tree_exiting.connect(func(): Profile.save())

	func _moved(v: float) -> void:
		Profile.account.volume[_bus] = v
		Sound.set_volume(_bus, v)
		if _bus == "sfx":
			Sound.play("ui_click")
		queue_redraw()

	func _draw() -> void:
		var y := size.y / 2
		var x := lerpf(22, size.x - 22, value)
		draw_line(Vector2(10, y), Vector2(size.x - 10, y), UiKit.INK, 22, true)
		draw_circle(Vector2(10, y), 11, UiKit.INK, true, -1, true)
		draw_circle(Vector2(size.x - 10, y), 11, UiKit.INK, true, -1, true)
		draw_line(Vector2(10, y), Vector2(size.x - 10, y), UiKit.SAND, 13, true)
		draw_line(Vector2(10, y), Vector2(x, y), UiKit.TEAL, 13, true)
		if has_focus(true):
			draw_circle(Vector2(x, y), 27, Color.WHITE, true, -1, true)
		draw_circle(Vector2(x, y + 3), 22, UiKit.INK, true, -1, true)
		draw_circle(Vector2(x, y), 21, UiKit.INK, true, -1, true)
		draw_circle(Vector2(x, y - 1), 17, UiKit.CORAL, true, -1, true)
		draw_circle(Vector2(x - 5, y - 7), 4.5, Color(1, 1, 1, 0.7), true, -1, true)
