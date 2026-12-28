class_name LobbyGadgetSteps
extends LobbyPopup
## One gadget in full: what it does now, with the real numbers of this toy, and its three steps. The last
## step is a choice of two that may be changed at any time for nothing.

var _page: LobbyGadgets
var _id := ""
var _buy: Button
var _picks: Array[Button] = []
var _close: Button

func _init(page: LobbyGadgets, id: String) -> void:
	super(GameData.abilities()[id].name, 640)
	_page = page
	_id = id
	body.add_theme_constant_override("separation", 7)
	_close = buttons([["Close", UiKit.SAND, "ui_back", null]])[0]
	_show()

func _show() -> void:
	LobbyKit.clear(body)
	_buy = null
	_picks = []
	var stats := Stats.compute(Loadout.clean(Profile.loadout()))
	var kind: Dictionary = GameData.abilities()[_id]
	var step := Profile.gadget_step(_id)
	var pick := Profile.gadget_pick(_id)
	body.add_child(_words(Gadgets.about(_id, "text", step, pick, stats), 18))
	var wait := LobbyKit.title(LobbyKit.t("Ready again after %s s") % Gadgets.number(snappedf(kind.cooldown * (1.0 - stats.cooldown), 0.1)), 17, UiKit.MUTED)
	body.add_child(LobbyKit.as_is(wait))
	for i in kind.steps.size():
		body.add_child(_step(i, step, pick, stats))

func _words(text: String, size: int) -> Label:
	var l := LobbyKit.wrapped(LobbyKit.as_is(UiKit.label(text, size)))
	l.add_theme_constant_override("line_spacing", -3)
	return l

func _step(i: int, step: int, pick: int, stats: Dictionary) -> Control:
	var has := i < step
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.block(Color("ffe39a") if has else Color("f3dcae"), 10, 9, 5))
	var line := LobbyKit.row(12)
	sheet.add_child(line)
	line.add_child(LobbyKit.centered(LobbyGlyph.new("check" if has else "up" if i == step else "lock", 22, LobbyKit.GOOD if i <= step else Color(UiKit.INK, 0.35))))
	if GameData.abilities()[_id].steps[i] is Array:
		var both := LobbyKit.grow(LobbyKit.row(8))
		for which in 2:
			both.add_child(_choice(i, which, which == pick, has, stats))
		line.add_child(both)
	else:
		line.add_child(_said(Gadgets.step_words(_id, i, pick, stats)))
	if i == step:
		_buy = LobbyKit.button("", UiKit.TEAL, 18, "ui_hover")
		_buy.custom_minimum_size = Vector2(112, LobbyKit.tap(48))
		_buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_buy.tooltip_text = "Buy this step"
		LobbyKit.fill(_buy, LobbyKit.price(Prices.now(Prices.GADGETS[i]), 19), Vector4(6, 3, 6, 9))
		_buy.modulate.a = 1.0 if Profile.data.gold >= Prices.now(Prices.GADGETS[i]) else 0.6
		_buy.pressed.connect(_pay)
		line.add_child(_buy)
	return sheet

func _said(words: Array) -> Control:
	var stack := LobbyKit.grow(LobbyKit.column(0))
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(LobbyKit.as_is(LobbyKit.title(words[0], 19)))
	stack.add_child(_words(words[1], UiKit.SMALL))
	return stack

## One of the two last steps. The chosen one is gold.
func _choice(i: int, which: int, on: bool, has: bool, stats: Dictionary) -> Button:
	var b := LobbyKit.button("", UiKit.GOLD if on else UiKit.SAND, 18, "ui_equip")
	LobbyKit.grow(b)
	b.toggle_mode = false
	b.tooltip_text = "Free to change at any time"
	var said := _said(Gadgets.step_words(_id, i, which, stats))
	var top := LobbyKit.row(6)
	var name: Label = said.get_child(0)
	said.remove_child(name)
	top.add_child(LobbyKit.centered(LobbyGlyph.new("swap" if not on else "check" if has else "star", 17, LobbyKit.GOOD if on else Color(UiKit.INK, 0.45))))
	top.add_child(LobbyKit.wrapped(name))
	said.add_child(top)
	said.move_child(top, 0)
	said.modulate.a = 1.0 if has or on else 0.8
	LobbyKit.hold(b, said, Vector4(10, 6, 10, 13))
	var fit := func():
		var tall := maxf(said.get_combined_minimum_size().y + 20.0, LobbyKit.tap(48))
		if not is_equal_approx(b.custom_minimum_size.y, tall):
			b.custom_minimum_size.y = tall
	said.minimum_size_changed.connect(fit)
	said.resized.connect(fit)
	fit.call()
	b.pressed.connect(func():
		Profile.pick_gadget(_id, which)
		_again(func(): return _picks[which]))
	_picks.append(b)
	return b

func _pay() -> void:
	if _page.upgrade(_id):
		_again(func(): return _buy if _buy else _picks[Profile.gadget_pick(_id)])
	else:
		LobbyKit.wiggle(_buy)

## The page anew after a press, with the focus where the hand is.
func _again(focus: Callable) -> void:
	await get_tree().process_frame      # the button that was pressed is still at work
	if is_queued_for_deletion():
		return
	_show()
	var next: Button = focus.call()
	if not next.is_node_ready():
		await next.ready
	next.grab_focus(not InputMode.is_pad())
