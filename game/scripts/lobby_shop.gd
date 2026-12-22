class_name LobbyShop
extends LobbyPage
## Consumables on the shelf, and a crate with who knows what inside.

var _goods := {}          # id -> {owned, buy}
var _crate: Crate
var _crate_buy: Button
var _crate_why: Label

func build_page() -> void:
	var halves := LobbyKit.row(14)
	tray.add_child(halves)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	LobbyKit.grow(grid)
	halves.add_child(grid)
	for i in GameData.BELT.size():
		grid.add_child(_good(GameData.BELT[i], i + 1))
	var side := LobbyKit.paper(Color("ffe39a"), 14)
	side.custom_minimum_size.x = 272
	halves.add_child(side)
	var stack := LobbyKit.column(8)
	side.add_child(stack)
	var name := LobbyKit.title("Mystery crate", 27)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(name)
	_crate = Crate.new()
	_crate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_crate)
	var text := LobbyKit.wrapped(UiKit.label("One item near your level. It could even be a Masterwork.", 18))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(text)
	_crate_why = LobbyKit.wrapped(UiKit.label("", 17, LobbyKit.BAD))
	_crate_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_crate_why)
	_crate_buy = _price_button()
	_crate_buy.custom_minimum_size.y = 66
	_crate_buy.pressed.connect(_open_crate)
	stack.add_child(_crate_buy)

func _good(id: String, key: int) -> Control:
	var kind: Dictionary = GameData.consumables()[id]
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 12)
	LobbyKit.grow(sheet)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack := LobbyKit.column(6)
	sheet.add_child(stack)
	var top := LobbyKit.row(10)
	stack.add_child(top)
	top.add_child(LobbyKit.centered(IconView.new("consumable", id, 68)))
	var words := LobbyKit.column(0)
	LobbyKit.grow(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(words)
	words.add_child(LobbyKit.title(kind.name, 22))
	var owned := UiKit.label("", 17, UiKit.MUTED)
	words.add_child(owned)
	var text := LobbyKit.wrapped(UiKit.label("%s Use with key %d." % [kind.text, key], 17))
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(text)
	var buy := _price_button()
	buy.custom_minimum_size.y = 56
	buy.pressed.connect(func(): Profile.buy_consumable(id))
	stack.add_child(buy)
	_goods[id] = {"owned": owned, "buy": buy}
	return sheet

func _price_button() -> Button:
	return LobbyKit.button("", UiKit.GOLD, 22, "ui_buy")

func _set_price(b: Button, text: String, amount: int, can: bool) -> void:
	for child in b.get_children():
		b.remove_child(child)
		child.queue_free()
	b.disabled = not can
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyKit.title(text, 22))
	if amount > 0:
		line.add_child(LobbyKit.price(amount, 22))
	line.modulate.a = 1.0 if can else 0.55
	LobbyKit.fill(b, line, Vector4(8, 3, 8, 9))

func first_focus() -> Control:
	for id in _goods:
		if not _goods[id].buy.disabled:
			return _goods[id].buy
	return null

func refresh() -> void:
	for id in _goods:
		var kind: Dictionary = GameData.consumables()[id]
		var have := Profile.count(id)
		var full: bool = have >= kind.stack
		_goods[id].owned.text = "You have %d of %d" % [have, kind.stack]
		_set_price(_goods[id].buy, "Full" if full else "Buy", 0 if full else int(kind.price), not full and Profile.data.gold >= kind.price)
	var room: bool = Profile.data.bag.size() < Profile.BAG_SIZE
	_set_price(_crate_buy, "Open", Profile.mystery_price(), room and Profile.data.gold >= Profile.mystery_price())
	_crate_why.text = "" if room else "Your bag is full. Sell something first."
	_crate_why.visible = not room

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
		var r := Rect2((size.x - side) / 2.0, size.y - side - 6.0, side, side)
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
		Sound.play("item_drop" if _item.rarity < 2 else "level_up")
		var rays := Rays.new(Color(GameData.rarity(_item.rarity).color))
		body.add_child(rays)
		var icon := IconView.new("item", _item.id, 110, int(_item.rarity))
		rays.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		UiKit.pop_in(icon)
		var name := LobbyKit.title(GameData.items()[_item.id].name, 28)
		var grade := UiKit.label("%s, level %d" % [GameData.rarity(_item.rarity).name, _item.level], 20, LobbyItems.rarity_ink(_item))
		var lines := LobbyKit.column(2)
		for line in LobbyItems.stat_lines(_item):
			line.get_child(0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lines.add_child(line)
		for label in [name, grade]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			body.add_child(label)
		body.add_child(lines)
		buttons([["Keep", UiKit.SAND, "ui_back", null], ["Equip", UiKit.TEAL, "ui_equip", func(): Profile.equip(_item.uid)]])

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
