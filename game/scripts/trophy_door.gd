class_name TrophyDoor
extends Button
## The cabinet on the wall, as a button: lies over it on the screen and says how many bosses you beat.

const LEAST := Vector2(96, 56)          ## less than this in sight, and it isn't offered

var _stage: LobbyStage
var _count := UiKit.sign_text("", 19, UiKit.GOLD)

func _init(stage: LobbyStage) -> void:
	_stage = stage
	tooltip_text = "Trophies"
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_stylebox_override("focus", LobbyKit.focus_ring(16))
	var tab := PanelContainer.new()
	tab.add_theme_stylebox_override("panel", UiKit.block(LobbyKit.DARK_OAK, 12, 7, 4))
	var line := LobbyKit.row(5)
	line.add_child(LobbyGlyph.new("star", 19, UiKit.GOLD))
	line.add_child(_count)
	tab.add_child(line)
	add_child(tab)
	tab.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tab.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tab.offset_right = -4.0
	tab.offset_top = 4.0
	LobbyKit.ignore_mouse(tab)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh()

func refresh() -> void: _count.text = "%d/%d" % [_stage.trophies.beaten(), _stage.trophies.places.size()]

## Follows the cabinet inside the open part of the screen.
func place(wanted: bool, open: Rect2) -> void:
	var box := _stage.cabinet_rect() if wanted else Rect2()
	var seen := box.intersection(open)
	visible = wanted and seen.size.x >= LEAST.x and seen.size.y >= LEAST.y
	if visible:
		position = seen.position
		size = seen.size
