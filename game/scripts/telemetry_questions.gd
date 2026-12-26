class_name TelemetryQuestions
extends PanelContainer
## Only in private test versions: three quick questions in the upper corner of the results, one after the other. A tap
## answers; whoever goes on without answering just goes on. The answers go into the play data.

## Question, its words, and the answers: what the file says and what the button says.
const ASKED := [
	["hard", "How hard was it?", [["easy", "Too easy"], ["right", "Just right"], ["hard", "Too hard"]]],
	["fun", "How much fun was it?", [["bad", "Not much fun"], ["fine", "It was fine"], ["great", "Great fun"]]],
	["annoyed", "What annoyed you?", [["nothing", "Nothing"], ["enemies", "Enemies"], ["boss", "The boss"], ["bots", "The bots"], ["controls", "Controls"], ["camera", "Camera"], ["menus", "Menus"], ["performance", "It ran badly"]]],
]
const WIDE := 440.0

var home := Callable()            ## gives the button that keys go on from after the last answer
var _at := 0
var _col := LobbyKit.column(6)

func _init() -> void:
	add_theme_stylebox_override("panel", LobbyKit.paper(LobbyKit.PAPER, 10).get_theme_stylebox("panel"))
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	add_child(_col)
	_ask()

func _ask() -> void:
	LobbyKit.clear(_col)
	if _at == ASKED.size():
		_col.add_child(UiKit.label("Thank you! That helps.", UiKit.BODY))
		var tw := create_tween()
		tw.tween_interval(1.5)
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
		tw.tween_callback(queue_free)
		return
	var question: Array = ASKED[_at]
	_col.add_child(UiKit.label(question[1], UiKit.BODY))
	var row := HFlowContainer.new()
	row.custom_minimum_size.x = WIDE
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	_col.add_child(row)
	for answer: Array in question[2]:
		var b := LobbyKit.button("" if question[0] == "fun" else answer[1], UiKit.SAND, 17)
		b.custom_minimum_size.y = LobbyKit.tap(44)
		if question[0] == "fun":
			b.custom_minimum_size = Vector2(76, LobbyKit.tap(56))
			b.tooltip_text = answer[1]
			b.draw.connect(_face.bind(b, ["bad", "fine", "great"].find(answer[0]) - 1))
		b.pressed.connect(_on_answer.bind(question[0], answer[0]))
		row.add_child(b)
	reset_size.call_deferred()

func _on_answer(question: String, what: String) -> void:
	Telemetry.answer(question, what)
	_at += 1
	var held := get_viewport().gui_get_focus_owner()
	var had := held != null and is_ancestor_of(held)
	var hidden := had and not held.has_focus(true)      # a mouse or finger leaves no frame
	_ask()
	if had:      # the button is gone, and keys and gamepads need one to go on from
		var next: Control = _col.get_child(-1).get_child(0) if _at < ASKED.size() else home.call() if home.is_valid() else null
		if next:
			next.grab_focus.call_deferred(hidden)

## `mood`: -1 sad, 0 so so, 1 happy.
static func _face(on: Control, mood: int) -> void:
	var c := on.size / 2.0 - Vector2(0, 2)
	on.draw_circle(c, 18.0, UiKit.INK, true, -1.0, true)
	on.draw_circle(c, 15.5, [Color("8fb7e8"), Color("ffe08a"), Color("9fe08a")][mood + 1], true, -1.0, true)
	for side in [-1, 1]:
		on.draw_circle(c + Vector2(side * 5.5, -4), 2.2, UiKit.INK, true, -1.0, true)
	if mood == 0:
		on.draw_line(c + Vector2(-6, 6), c + Vector2(6, 6), UiKit.INK, 2.5, true)
	else:
		var from := 0.15 * PI if mood > 0 else 1.15 * PI
		on.draw_arc(c + Vector2(0, 2 if mood > 0 else 12), 7.5, from, from + 0.7 * PI, 12, UiKit.INK, 2.5, true)
