class_name LobbyPage
extends Control
## One workshop tray on the right side of the lobby: a wooden frame lined with felt.

var lobby: Node
var width := 836.0
var tray: PanelContainer

func setup(the_lobby: Node, panel_width: float, felt: Color) -> void:
	lobby = the_lobby
	width = panel_width
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -width - 16
	offset_right = -16
	offset_top = 122
	offset_bottom = -14
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := LobbyKit.board(LobbyKit.OAK, 12)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	tray = LobbyKit.felt(felt, 18)
	frame.add_child(tray)
	build_page()

func build_page() -> void: pass

## Shows the current Profile and party. Called after every change while the page is open.
func refresh() -> void: pass

## Where keyboard and gamepad focus lands when the page opens.
func first_focus() -> Control: return null

func opened() -> void: pass

func heading(text: String, size := 24) -> Label:
	return UiKit.sign_text(text, size)
