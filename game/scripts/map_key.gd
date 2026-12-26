class_name MapKey
extends HudKeycap
## The drawn keys that only the map has. See HudKeycap.

const MINE := {"zoom": ["+  -", "LT RT"], "menu": ["M", "R3"], "ride": ["R", "Back"]}

func _words() -> String: return TranslationServer.translate(MINE[_action][1 if pad else 0])

func refresh() -> void:
	visible = not InputMode.is_touch()
	var wide := UiKit.title_font().get_string_size(_words(), HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x
	custom_minimum_size = Vector2(maxf(wide + _font_size * 0.8, _font_size * 1.5), _font_size * 1.6)
	size = custom_minimum_size
	queue_redraw()

func _draw() -> void:
	var box := Rect2(Vector2(2, 1), size - Vector2(4, 5))
	HudArt.enamel(get_canvas_item(), HudArt.rounded(box, _font_size * 0.3), UiKit.CREAM, 2.5, 2.5)
	HudArt.text(self, _words(), box.get_center(), _font_size, UiKit.INK, false)

## A key and what it does, for the line at the bottom.
static func pair(action: String, does: String) -> HBoxContainer:
	var out := LobbyKit.row(6)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_child(LobbyKit.centered(MapKey.new(action, UiKit.SMALL)))
	out.add_child(UiKit.sign_text(does, UiKit.SMALL))
	return out
