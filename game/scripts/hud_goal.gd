class_name HudGoal
extends Control
## What to do next, on a tin sign that drops in on two strings, then shrinks out of the way.

const WIDEST := 380.0
var _sign := HudArt.panel(HudPlate.Kind.TIN, HudArt.TIN, Vector2(30, 7))
var _label := UiKit.sign_text("", 26)      # filled with text that is translated already
var _pips := Control.new()
var _text := ""
var _stage := 0
var _stages := 0
var _big := false
var _move: Tween
var lowered := 0.0         ## how far to hang below the boss bar
var under_boss := false
var _was_under := false
var _hidden := true

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.connect(_draw_strings)
	add_child(_sign)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 1)
	_sign.add_child(col)
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_label)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.draw.connect(_draw_pips)
	col.add_child(_pips)
	_sign.position.y = -140

func show_state(state: Dictionary, quiet: bool) -> void:
	var text := tr(str(state.get("text", "")))
	var stage := int(state.get("stage", 0))
	var stages := int(state.get("stages", 0))
	if state.get("waiting") != null:      # that gets its own tag; the goal itself has not changed
		text = _text
	var covered := under_boss and not _was_under and not _hidden      # a boss bar came down over the sign
	_was_under = under_boss
	if text != _text or stage != _stage or stages != _stages or covered:
		_text = text
		_stage = stage
		_stages = stages
		_announce(quiet)
	_sign.position.x = -_sign.size.x / 2.0
	queue_redraw()

## Where the space under the sign begins.
func bottom() -> float:
	return maxf(_sign.position.y + _sign.size.y, lowered)

func _announce(quiet: bool) -> void:
	if _move:
		_move.kill()
	if _hidden and _text == "":
		return
	_move = create_tween()
	if not _hidden:
		_move.tween_property(_sign, "position:y", -140.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	_hidden = true
	if _text == "":
		return
	_move.tween_callback(_fill.bind(not quiet))
	_drop()
	_move.tween_interval(1.8 if quiet else 3.6)      # a boss needs the space
	_move.tween_property(_sign, "position:y", -140.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	if quiet:       # the boss's name says it all
		_move.tween_callback(func(): _hidden = true)
		return
	_move.tween_callback(_fill.bind(false))
	_drop()

func _drop() -> void:
	_move.tween_method(func(t: float): _sign.position.y = lerpf(-140.0, (26.0 if _big else 14.0) + lowered, t), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _fill(big: bool) -> void:
	_big = big
	_hidden = false
	var font_size := 28 if big else 18
	var widest := WIDEST * (1.35 if big else 1.0)
	_label.text = _text
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_constant_override("outline_size", int(font_size * 0.36))
	var needs := UiKit.title_font().get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 4
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if needs > widest else TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = minf(needs, widest)
	_pips.visible = _stages > 1
	_pips.custom_minimum_size = Vector2(0, 20 if big else 15)
	_pips.queue_redraw()
	_sign.size = Vector2.ZERO
	_sign.position.x = -_sign.size.x / 2.0

func _draw_strings() -> void:
	var top := lowered - 8.0 if under_boss else -10.0      # from the boss bar, or the ceiling
	if _sign.position.y < top:
		return
	for side: float in [-0.36, 0.36]:
		var x := side * _sign.size.x
		draw_line(Vector2(x, top), Vector2(x, _sign.position.y), UiKit.INK, 5.0, true)
		draw_line(Vector2(x, top), Vector2(x, _sign.position.y), UiKit.SAND, 2.0, true)

func _draw_pips() -> void:
	var r := 6.0 if _big else 4.5
	var gap := r * 3.4
	var mid := Vector2(_pips.size.x / 2.0, _pips.size.y / 2.0 + 1)
	for i in _stages:
		var at := mid + Vector2((i - (_stages - 1) / 2.0) * gap, 0)
		var here := i == _stage
		HudArt.disc(_pips.get_canvas_item(), at, r + 2.5, UiKit.INK)
		HudArt.disc(_pips.get_canvas_item(), at, r, UiKit.GOLD if i < _stage else UiKit.CORAL if here else Color("23495e"))
		if here:
			_pips.draw_arc(at, r + 3.5, 0, TAU, 20, UiKit.CREAM, 2.0, true)
