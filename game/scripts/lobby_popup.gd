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

static func settings() -> LobbyPopup: return SettingsPopup.new()
