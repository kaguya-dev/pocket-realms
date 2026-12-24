class_name HudKeycap
extends Control
## A little key with the button to press on it. Switches to gamepad names when one is used, and hides
## while the player uses their fingers.

const KEYS := {"move": ["WASD", "Stick"], "attack": ["Click", "X"], "dodge": ["Space", "A"], "ability_1": ["Q", "Y"], "ability_2": ["E", "B"],
	"back": ["Esc", "B"], "accept": ["Enter", "A"], "pages": ["Q E", "LB RB"], "prev": ["Q", "LB"], "next": ["E", "RB"], "keep": ["F", "Y"], "tidy": ["T", "X"],
	"belt_1": ["1", "^"], "belt_2": ["2", ">"], "belt_3": ["3", "v"], "belt_4": ["4", "<"], "pause": ["Esc", "Start"], "ultimate": ["R", "RB"], "together": ["F", "RT"], "map": ["M", "Back"], "emote": ["G", "LB"], "lobby_emote": ["G", "L3"], "gadgets": ["Q E", "Y B"], "belt": ["1-4", "D-pad"]}

static var pad: bool:
	get: return InputMode.is_pad()
var _action := ""
var _font_size := 15

func _init(action: String, font_size := 15) -> void:
	_action = action
	_font_size = font_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("input_mode")
	refresh()

static func label(action: String) -> String:
	return TranslationServer.translate(KEYS[action][1 if pad else 0])

func input_mode_changed() -> void: refresh()

func refresh() -> void:
	visible = not InputMode.is_touch()
	var words := label(_action)
	var wide := UiKit.title_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x
	custom_minimum_size = Vector2(maxf(wide + _font_size * 0.8, _font_size * 1.5), _font_size * 1.6)
	size = custom_minimum_size
	queue_redraw()

func _draw() -> void:
	var ci := get_canvas_item()
	var box := Rect2(Vector2(2, 1), size - Vector2(4, 5))
	HudArt.enamel(ci, HudArt.rounded(box, _font_size * 0.3), UiKit.CREAM, 2.5, 2.5)
	var words := label(_action)
	var at := box.get_center()
	var turn := "^>v<".find(words)
	if turn >= 0:      # a d-pad direction
		var r := _font_size * 0.42
		HudArt.fill(ci, HudArt.moved(PackedVector2Array([Vector2(0, -1), Vector2(0.95, 0.75), Vector2(-0.95, 0.75)]), at, r, turn * PI / 2.0), UiKit.INK)
	else:
		HudArt.text(self, words, at, _font_size, UiKit.INK, false)
