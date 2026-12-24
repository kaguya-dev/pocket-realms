class_name LobbyGadgets
extends GridContainer
## Six gadgets, each with a little play that shows what it does, a button for either of your two keys,
## and upgrades.

var cards := {}               ## id -> {card, play, lock, bar, keys: [Button, Button], up, pips}
var _page: LobbyBuild

func setup(page: LobbyBuild, short: bool) -> void:
	_page = page
	columns = 3
	add_theme_constant_override("h_separation", 10)
	add_theme_constant_override("v_separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	LobbyKit.grow(self)
	for id in GameData.abilities():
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
	var text := LobbyKit.wrapped(UiKit.label(kind.text, UiKit.SMALL))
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
	up.pressed.connect(func(): upgrade(id))
	bar.add_child(up)
	var lock := LobbyKit.row(8)
	lock.custom_minimum_size.y = LobbyKit.tap(46)
	lock.alignment = BoxContainer.ALIGNMENT_CENTER
	lock.add_child(LobbyGlyph.new("lock", 22))
	lock.add_child(LobbyKit.centered(LobbyKit.title(LobbyKit.t("From level %d") % kind.level, 19)))
	stack.add_child(lock)
	cards[id] = {"card": sheet, "play": play, "lock": lock, "bar": bar, "keys": keys, "up": up, "pips": pips}
	return sheet

func put(slot: int, id: String) -> void: Profile.set_ability(slot, id)

func upgrade(id: String) -> void:
	if Profile.upgrade_gadget(id):
		Sound.play("ui_buy")
		HudArt.bounce(cards[id].card, 1.04)
	else:
		LobbyKit.wiggle(cards[id].up)
		Sound.play("ui_error")
		if Profile.gadget_step(id) < Profile.GADGET_PRICES.size():
			_page.lobby.note(LobbyKit.t("You need %d more gold.") % (Profile.GADGET_PRICES[Profile.gadget_step(id)] - int(Profile.data.gold)))

func first_focus() -> Control: return cards[Profile.build().abilities[0]].keys[0]

func refresh() -> void:
	for id in cards:
		var c: Dictionary = cards[id]
		var locked: bool = GameData.abilities()[id].level > Profile.data.level
		var worn: int = Profile.build().abilities.find(id)
		c.lock.visible = locked
		c.bar.visible = not locked
		c.play.resting = locked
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
	var line := LobbyKit.row(4)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var done := step >= Profile.GADGET_PRICES.size()
	c.up.disabled = done
	c.up.focus_mode = Control.FOCUS_NONE if done else Control.FOCUS_ALL
	if done:
		if not LobbyKit.large():
			line.add_child(LobbyGlyph.new("star", 18, Color("b87a00")))
		line.add_child(LobbyKit.title("Best", 18))
		c.up.tooltip_text = "Upgraded all the way"
	else:
		var price: int = Profile.GADGET_PRICES[step]
		var can: bool = Profile.data.gold >= price
		var gain := LobbyKit.row(4)
		gain.alignment = BoxContainer.ALIGNMENT_CENTER
		gain.add_child(LobbyGlyph.new("up", 15, LobbyKit.GOOD))
		gain.add_child(LobbyKit.title("+15%", 17, LobbyKit.GOOD))
		var cost := LobbyKit.centered(LobbyKit.price(price, 17))
		if LobbyKit.large():      # tall and narrow: one above the other
			var both := LobbyKit.column(-2)
			both.alignment = BoxContainer.ALIGNMENT_CENTER
			both.add_child(gain)
			both.add_child(cost)
			line.add_child(both)
		else:
			line.add_child(gain)
			line.add_child(cost)
		line.modulate.a = 1.0 if can else 0.55
		c.up.tooltip_text = "Upgrade: 15% stronger" if id != "overwind" else "Upgrade: lasts 15% longer"
	LobbyKit.fill(c.up, line, Vector4(4, 3, 4, 9))

## Three studs that light up with every upgrade, and how much they add.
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
