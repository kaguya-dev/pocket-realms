class_name HudGoal
extends Control
## What to do next. A new goal is said by HudNews; afterwards only a small tin sign stays: how far the
## mission is, and while nothing is fought the goal in small letters.

const WIDEST := 330.0
const LETTERS := 16
const AWAY := -140.0

var news: HudNews
var lowered := 0.0         ## how far to hang below the boss bar
var under_boss := false
var busy := false
var _sign := HudArt.panel(HudPlate.Kind.TIN, HudArt.TIN, Vector2(24, 5))
var _label := UiKit.sign_text("", LETTERS)      # filled with text that is translated already
var _pips := Control.new()
var _text := ""
var _stage := 0
var _stages := 0
var _in := 0.0             ## 1 = it hangs there
var _with_words := false

func _init(the_news: HudNews) -> void:
	news = the_news
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sign)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 1)
	_sign.add_child(col)
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_constant_override("outline_size", 6)
	col.add_child(_label)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.custom_minimum_size.y = 16.0
	_pips.draw.connect(_draw_pips)
	col.add_child(_pips)
	_sign.position.y = AWAY

func show_state(state: Dictionary, quiet: bool) -> void:
	var text := tr(str(state.get("text", "")))
	var stage := int(state.get("stage", 0))
	var stages := int(state.get("stages", 0))
	if state.get("waiting") != null:      # that gets its own tag; the goal itself has not changed
		text = _text
	if text != _text:
		_text = text
		if text != "" and not quiet:      # a boss's name says it all
			news.goal(text)
		_fill()
	if stage != _stage or stages != _stages:
		_stage = stage
		_stages = stages
		_fill()
	var words := not busy or HudNews.show_all()
	if words != _with_words:
		_with_words = words
		_fill()
	var hangs := _text != "" and not quiet and not news.is_speaking()
	var delta := get_process_delta_time()
	_in = move_toward(_in, 1.0 if hangs else 0.0, delta * (2.5 if hangs else 6.0))
	var t := _in - 1.0
	_sign.position = Vector2(-_sign.size.x / 2.0, lerpf(AWAY, 10.0 + lowered, 1.0 + 2.2 * t * t * t + 1.2 * t * t)).round()
	_sign.visible = _in > 0.0

## Where the space under the signs begins.
func bottom() -> float:
	return maxf(maxf(_sign.position.y + _sign.size.y, lowered), news.bottom())

func _fill() -> void:
	_label.text = _text
	_label.visible = _with_words or _stages < 2
	var needs := UiKit.title_font().get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x + 6.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if needs > WIDEST else TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = minf(needs, WIDEST)
	_pips.visible = _stages > 1
	_pips.custom_minimum_size.x = _stages * 18.0
	_pips.queue_redraw()
	_sign.reset_size()

func _draw_pips() -> void:
	var ci := _pips.get_canvas_item()
	var mid := _pips.size / 2.0
	HudArt.begin(ci)
	for i in _stages:
		var at := mid + Vector2((i - (_stages - 1) / 2.0) * 18.0, 0)
		var here := i == _stage
		HudArt.disc(ci, at, 8.5 if here else 6.5, UiKit.INK)
		if here: HudArt.disc(ci, at, 6.8, UiKit.CREAM)
		HudArt.disc(ci, at, 4.6, UiKit.GOLD if i < _stage else UiKit.CORAL if here else Color("23495e"))
	HudArt.end()
