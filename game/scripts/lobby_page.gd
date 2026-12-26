class_name LobbyPage
extends Control
## One workshop tray on the right side of the lobby: a wooden frame lined with felt.

const TOP := 80.0        ## the beam with the page tags is above this

var lobby: Node
var width := 836.0
var tray: PanelContainer

func setup(the_lobby: Node, panel_width: float, felt: Color) -> void:
	lobby = the_lobby
	width = panel_width
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -width - 16
	offset_right = -16
	offset_top = TOP
	offset_bottom = -10
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := LobbyKit.board(LobbyKit.OAK, 10)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	tray = LobbyKit.felt(felt, 16)
	frame.add_child(tray)
	build_page()

func build_page() -> void: pass

## Shows the current Profile and party. Called after every change while the page is open.
func refresh() -> void: pass

## Where keyboard and gamepad focus lands when the page opens.
func first_focus() -> Control: return null

func opened() -> void: pass

func closed() -> void: pass

## The window changed its size, and the camera looks beside the tray again.
func placed() -> void: pass

## How much of the screen, from the right, belongs to the page. Name plates and key hints stay out of it.
func covers() -> float: return width

## Whether your toy on the workbench is what you look at beside the page.
func uses_bench() -> bool: return true

## Whether "Change toy" and the emotes stay under it. They would lie on its feet while it is dressed.
func shows_helpers() -> bool: return true

## The toy beside the page was dragged round.
func turn_toy(by: float) -> void: lobby.stage.turn(by)

## Keys that only work here, for the line at the bottom: [[name in HudKeycap.KEYS, "What it does"], ...]
func prompts() -> Array: return []

## One of those was pressed. Returns whether the page used it.
func shortcut(_name: String) -> bool: return false

func heading(text: String, size := 24) -> Label:
	return UiKit.sign_text(text, size)

## A small screen or large letters: leave out what isn't needed.
func is_short() -> bool: return get_viewport_rect().size.y <= 640.0
