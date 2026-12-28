class_name LobbyGadgets
extends GridContainer
## The gadgets, first what only this class can carry, each with a little play that shows what it does, a button for either of your two keys,
## and its three steps, see LobbyGadgetSteps.

var cards := {}               ## id -> {card, play, lock, bar, keys: [Button, Button], up, pips, text}
var _page: LobbyBuild
var others := false:          ## a class with gadgets of its own sees those first, and here the ones everybody can carry
	set(value): others = value; refresh()

func setup(page: LobbyBuild, short: bool) -> void:
	_page = page
	columns = 3
	add_theme_constant_override("h_separation", 10)
	add_theme_constant_override("v_separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	LobbyKit.grow(self)
	var all: Array = GameData.abilities().keys()
	for own: bool in [true, false]:
		for id: String in all:
			if GameData.abilities()[id].has("class") == own:
				add_child(_card(id, GameData.abilities()[id], short))

func _card(id: String, kind: Dictionary, short: bool) -> Control:
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 8)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.custom_minimum_size.x = 100
	LobbyKit.grow(sheet)
	var stack := LobbyKit.column(4)
	sheet.add_child(stack)
	var play := LobbyGadgetShow.new(id)
	play.custom_minimum_size.y = 84 if short else 82
	play.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(play)
	var name := UiKit.sign_text(kind.name, 20)
	play.add_child(name)
	name.position = Vector2(10, 3)
	var pips := Pips.new()
	play.add_child(pips)
	pips.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	var text := LobbyKit.wrapped(LobbyKit.as_is(UiKit.label("", UiKit.SMALL)))
	text.add_theme_constant_override("line_spacing", -4)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.custom_minimum_size.y = 38
	stack.add_child(text)
	var bar := LobbyKit.row(6)
	stack.add_child(bar)
	var keys := []
	for i in 2:
		var b := LobbyKit.button("", UiKit.SAND, 20, "ui_equip")
		b.custom_minimum_size = Vector2(LobbyKit.tap(46), LobbyKit.tap(46))
		LobbyKit.as_is_button(b)
		b.pressed.connect(func(): put(i, id))
		bar.add_child(b)
		keys.append(b)
	var up := LobbyKit.button("", UiKit.SAND, 18, "ui_hover")
	up.custom_minimum_size.y = LobbyKit.tap(46)
	LobbyKit.grow(up)
	up.pressed.connect(func(): _page.lobby.popup(LobbyGadgetSteps.new(self, id)))
	bar.add_child(up)
	var lock := LobbyKit.row(8)
	lock.custom_minimum_size.y = LobbyKit.tap(46)
	lock.alignment = BoxContainer.ALIGNMENT_CENTER
	lock.add_child(LobbyGlyph.new("lock", 22))
	lock.add_child(LobbyKit.centered(LobbyKit.title(LobbyKit.t("From level %d") % kind.level, 19)))
	stack.add_child(lock)
	cards[id] = {"card": sheet, "play": play, "lock": lock, "bar": bar, "keys": keys, "up": up, "pips": pips, "text": text}
	return sheet

func put(slot: int, id: String) -> void: Profile.set_ability(slot, id)

## Buys the next step. False if there isn't enough gold.
func upgrade(id: String) -> bool:
	if Profile.upgrade_gadget(id):
		Sound.play("ui_buy")
		HudArt.bounce(cards[id].card, 1.04)
		return true
	else:
		LobbyKit.wiggle(cards[id].up)
		Sound.play("ui_error")
		if Profile.gadget_step(id) < Prices.GADGETS.size():
			_page.lobby.note(LobbyKit.t("You need %d more gold.") % (Prices.now(Prices.GADGETS[Profile.gadget_step(id)]) - int(Profile.data.gold)))
	return false

func first_focus() -> Control:
	var worn: String = Profile.build().abilities[0]
	return cards[worn if is_shown(worn) else cards.keys().filter(is_shown)[0]].keys[0]

static func has_own() -> bool: return GameData.abilities().values().any(func(kind): return kind.get("class", "") == Profile.data["class"])

func is_shown(id: String) -> bool:
	return Engineer.may_carry(Profile.data["class"], id) and (not has_own() or GameData.abilities()[id].has("class") != others)

func refresh() -> void:
	var stats := Stats.compute(Loadout.clean(Profile.loadout()))
	for id in cards:
		var c: Dictionary = cards[id]
		c.card.visible = is_shown(id)
		var locked: bool = GameData.abilities()[id].level > Profile.data.level
		var worn: int = Profile.build().abilities.find(id)
		c.lock.visible = locked
		c.bar.visible = not locked
		c.play.resting = locked
		c.text.text = Gadgets.about(id, "short", Profile.gadget_step(id), Profile.gadget_pick(id), stats)
		c.play.modulate = Color("9a90a8") if locked else Color.WHITE
		var style := UiKit.block(Color("ffe39a") if worn >= 0 else Color("d3c3b8") if locked else LobbyKit.PAPER, 12, 8, 7)
		c.card.add_theme_stylebox_override("panel", style)
		for i in 2:
			var b: Button = c.keys[i]
			b.text = str(i + 1) if InputMode.is_touch() else HudKeycap.label("ability_%d" % (i + 1))
			b.tooltip_text = LobbyKit.t("Your gadget %d") % (i + 1) if worn == i else LobbyKit.t("Make it gadget %d") % (i + 1)
			LobbyKit.recolor(b, UiKit.GOLD if worn == i else UiKit.SAND)
		_fill_upgrade(c, id)

func _fill_upgrade(c: Dictionary, id: String) -> void:
	var step := Profile.gadget_step(id)
	c.pips.show_steps(step)
	for child in c.up.get_children():
		c.up.remove_child(child)
		child.queue_free()
	var line := LobbyKit.row(6)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var done := step >= Prices.GADGETS.size()
	c.up.tooltip_text = "What the three steps bring"
	if done:
		if LobbyKit.tap() < 60.0:      # big keys leave no room for it
			line.add_child(LobbyGlyph.new("star", 18, Color("b87a00")))
		line.add_child(LobbyKit.title("Best", 18))
	else:
		if LobbyKit.tap() < 60.0:
			line.add_child(LobbyGlyph.new("up", 15, LobbyKit.GOOD))
		line.add_child(LobbyKit.centered(LobbyKit.price(Prices.now(Prices.GADGETS[step]), 17)))
		line.modulate.a = 1.0 if Profile.data.gold >= Prices.now(Prices.GADGETS[step]) else 0.55
	LobbyKit.fill(c.up, line, Vector4(4, 3, 4, 9))

## Three studs that light up, one for each step.
class Pips extends Control:
	var _step := 0

	func _init() -> void:
		custom_minimum_size = Vector2(56, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_steps(step: int) -> void:
		_step = step
		queue_redraw()

	func _draw() -> void:
		for i in 3:
			var at := Vector2(9.0 + i * 19.0, 10.0)
			draw_circle(at + Vector2(0, 1.5), 8.5, UiKit.INK, true, -1, true)
			draw_circle(at, 6.0, UiKit.GOLD if i < _step else Color("7d6b99"), true, -1, true)
