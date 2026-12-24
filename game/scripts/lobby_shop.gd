class_name LobbyShop
extends LobbyPage
## Consumables on the shelf, and a crate with who knows what inside.

var _goods := {}          # id -> {owned, buy}
var _crate: Crate
var _crate_buy: Button
var _crate_why: Label
var _tidy: Button

func build_page() -> void:
	var halves := LobbyKit.row(14)
	tray.add_child(halves)
	var shelf := LobbyKit.column(8)
	LobbyKit.grow(shelf)
	halves.add_child(shelf)
	for i in GameData.BELT.size():
		shelf.add_child(_good(GameData.BELT[i], i + 1))
	var side := LobbyKit.paper(Color("ffe39a"), 14)
	side.custom_minimum_size.x = 260
	halves.add_child(side)
	var stack := LobbyKit.column(8)
	side.add_child(stack)
	var name := LobbyKit.title("Mystery crate", 26)
	stack.add_child(name)
	_crate = Crate.new()
	_crate.custom_minimum_size = Vector2(120, 110)
	_crate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_crate)
	var text := LobbyKit.wrapped(UiKit.label("One item near your level. It could even be a Masterwork.", 18))
	stack.add_child(text)
	_crate_why = LobbyKit.wrapped(UiKit.label("", 17, LobbyKit.BAD))
	stack.add_child(_crate_why)
	for l: Label in [name, text, _crate_why]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crate_buy = _price_button()
	_crate_buy.custom_minimum_size.y = LobbyKit.tap(62)
	_crate_buy.pressed.connect(_open_crate)
	stack.add_child(_crate_buy)
	_tidy = LobbyKit.SignedButton.new("bag", "Tidy up", UiKit.SAND, 22)
	_tidy.custom_minimum_size.y = LobbyKit.tap(62)
	_tidy.pressed.connect(func(): lobby.popup(LobbyGear.TidyUp.new()))
	stack.add_child(_tidy)

func _good(id: String, key: int) -> Control:
	var kind: Dictionary = GameData.consumables()[id]
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 8)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var line := LobbyKit.row(12)
	sheet.add_child(line)
	line.add_child(LobbyKit.centered(IconView.new("consumable", id, 60)))
	var words := LobbyKit.column(0)
	LobbyKit.grow(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	var top := LobbyKit.row(10)
	words.add_child(top)
	top.add_child(LobbyKit.title(kind.name, 21))
	top.add_child(LobbyKit.centered(HudKeycap.new("belt_%d" % key, UiKit.SMALL)))
	var owned := UiKit.label("", UiKit.SMALL, UiKit.MUTED)
	owned.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	owned.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(LobbyKit.grow(owned))
	var text := LobbyKit.wrapped(UiKit.label(kind.text, 17))
	text.add_theme_constant_override("line_spacing", -2)
	words.add_child(text)
	var buy := _price_button()
	buy.custom_minimum_size = Vector2(176, LobbyKit.tap(56))
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.pressed.connect(func(): Profile.buy_consumable(id))
	line.add_child(buy)
	_goods[id] = {"owned": owned, "buy": buy}
	return sheet

func _price_button() -> Button:
	return LobbyKit.button("", UiKit.SAND, 22, "ui_buy")

func _set_price(b: Button, text: String, amount: int, can: bool) -> void:
	for child in b.get_children():
		b.remove_child(child)
		child.queue_free()
	b.disabled = not can
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyKit.title(text, 21))
	if amount > 0:
		line.add_child(LobbyKit.price(amount, 21))
	line.modulate.a = 1.0 if can else 0.5
	LobbyKit.fill(b, line, Vector4(6, 3, 6, 9))

func first_focus() -> Control:
	for id in _goods:
		if not _goods[id].buy.disabled:
			return _goods[id].buy
	return _tidy if _tidy.visible else null

func refresh() -> void:
	for id in _goods:
		var kind: Dictionary = GameData.consumables()[id]
		var have := Profile.count(id)
		var full: bool = have >= kind.stack
		_goods[id].owned.text = LobbyKit.t("Have %d/%d") % [have, kind.stack]
		_set_price(_goods[id].buy, "Full" if full else "Buy", 0 if full else int(kind.price), not full and Profile.data.gold >= kind.price)
	var room: bool = Profile.data.bag.size() < Profile.bag_size()
	var missing: int = Profile.mystery_price() - int(Profile.data.gold)
	_set_price(_crate_buy, "Open", Profile.mystery_price(), room and missing <= 0)
	_crate_why.text = "Your bag is full. Make some room first." if not room else LobbyKit.t("You need %d more gold.") % missing if missing > 0 else ""
	_crate_why.visible = _crate_why.text != ""
	_crate_buy.visible = room
	_tidy.visible = not room
	LobbyKit.enable(_tidy, not Profile.sellable(2).is_empty())

func _open_crate() -> void:
	var item := Profile.buy_mystery_item()
	if not item.is_empty():
		lobby.popup(Reveal.new(item))

## The crate on the shop card: wood, nails and a big question mark.
class Crate extends Control:
	var _time := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(180, 170)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = LobbyKit.surface("wood")

	func _process(delta: float) -> void:
		# Something inside bumps now and then.
		_time += delta
		var bump := maxf(0.0, sin(_time * 1.7) - 0.93) * 14.0
		rotation = sin(_time * 42.0) * bump * 0.05
		pivot_offset = Vector2(size.x / 2, size.y)

	func _draw() -> void:
		var side := minf(size.x, size.y) - 16.0
		var r := Rect2((size.x - side) / 2.0, (size.y - side) / 2.0 - 4.0, side, side)
		draw_style_box(UiKit.block(Color("c98545"), 12, 0, 12), r)
		var beam := side * 0.17
		draw_style_box(UiKit.block(Color("e3a55f"), 6, 0, 4), Rect2(r.position + Vector2(0, beam * 0.2), Vector2(side, beam)))
		draw_style_box(UiKit.block(Color("e3a55f"), 6, 0, 4), Rect2(r.position + Vector2(0, side - beam * 1.45), Vector2(side, beam)))
		for x: float in [0.08, 0.92]:
			for y: float in [0.12, 0.835]:
				draw_circle(r.position + Vector2(side * x, side * y), 4.0, UiKit.INK, true, -1, true)
		var font := UiKit.title_font()
		var big := int(side * 0.52)
		var at := Vector2(r.get_center().x - font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, big).x / 2, r.get_center().y + big * 0.33)
		draw_string_outline(font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, big, 16, UiKit.INK)
		draw_string(font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, big, UiKit.GOLD)

## The crate shakes, bursts, and shows what you got.
class Reveal extends LobbyPopup:
	var _item: Dictionary

	func _init(item: Dictionary) -> void:
		super("", 400)
		_item = item

	func _ready() -> void:
		var crate := Crate.new()
		crate.set_process(false)
		crate.custom_minimum_size = Vector2(230, 230)
		body.add_child(crate)
		await get_tree().process_frame
		crate.pivot_offset = Vector2(crate.size.x / 2, crate.size.y)
		var tw := crate.create_tween()
		for i in 9:
			tw.tween_property(crate, "rotation", 0.05 * (1 + i * 0.25) * (1 if i % 2 else -1), 0.06)
		tw.tween_property(crate, "scale", Vector2(1.25, 0.6), 0.1)
		tw.tween_property(crate, "scale", Vector2(0.7, 1.35), 0.08)
		await tw.finished
		crate.queue_free()
		body.remove_child(crate)
		_show_item()

	func _show_item() -> void:
		Sound.play("item" if _item.rarity < 2 else "level_up")
		var rays := Rays.new(Color(GameData.rarity(_item.rarity).color))
		body.add_child(rays)
		var icon := IconView.new("item", _item.id, 110, int(_item.rarity))
		rays.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		UiKit.pop_in(icon)
		var name := LobbyKit.title(GameData.items()[_item.id].name, 28)
		var grade := UiKit.label(LobbyItems.grade(_item), 20, LobbyItems.rarity_ink(_item))
		var lines := LobbyKit.column(2)
		for line in LobbyItems.stat_lines(_item):
			line.get_child(0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lines.add_child(line)
		for label in [name, grade]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			body.add_child(label)
		body.add_child(lines)
		buttons([["Into the bag", UiKit.SAND, "ui_back", null], ["Equip", UiKit.TEAL, "ui_equip", func(): Profile.equip(_item.uid)]])

## Slowly turning rays behind a new item.
class Rays extends Control:
	var _color: Color
	var _time := 0.0

	func _init(color: Color) -> void:
		_color = color
		custom_minimum_size = Vector2(0, 190)

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2
		for i in 12:
			var a := TAU * i / 12.0 + _time * 0.35
			var tip := Color(_color, 0.0)
			draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.15) * 165, c + Vector2.from_angle(a + 0.15) * 165]), PackedColorArray([_color, tip, tip]))
