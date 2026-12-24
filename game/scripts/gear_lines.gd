class_name GearLines
## What a thing does, as little signs with words, and what would change if you wore it: green arrows up,
## red ones down. Used wherever things are compared: the bag, the shop and a trade.

## Rows for `item`. `against` is what you wear in its place now ({} for nothing), or null for no comparing.
static func rows(item: Dictionary, against: Variant = null, size := UiKit.BODY) -> Array[Control]:
	var given := LobbyItems.gives(item)
	var worn: Dictionary = LobbyItems.gives(against) if against is Dictionary and not against.is_empty() else {}
	var out: Array[Control] = []
	for stat in Stats.NAMES:
		var times := 100.0 if GameData.item_rules().stats[stat].percent else 1.0
		var now := roundi(given.get(stat, 0.0) * times)
		var moved := roundi((given.get(stat, 0.0) - worn.get(stat, 0.0)) * times)
		if now == 0 and (against == null or moved == 0):
			continue
		out.append(_row(stat, given.get(stat, 0.0), moved if against != null else 0, size, now == 0))
	return out

static func _row(stat: String, value: float, moved: int, size: int, gone: bool) -> Control:
	var info: Dictionary = GameData.item_rules().stats[stat]
	var line := LobbyKit.row(8)
	line.add_child(LobbyKit.centered(IconView.new("stat", stat, size * 1.6)))
	var name := LobbyKit.wrapped(UiKit.label(info.name, size, UiKit.MUTED if gone else UiKit.INK))
	name.add_theme_constant_override("line_spacing", -4)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(name)
	if not gone:
		var number := LobbyKit.title(LobbyItems.amount(stat, value), size + 2, UiKit.INK if value > 0.0 else LobbyKit.BAD)
		number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(number)
	if moved != 0:
		line.add_child(LobbyKit.centered(Change.new(moved, info.percent, size)))
	return line

## Physical or magic, and whether your class is at home with it. Only for weapons.
static func damage_sign(item: Dictionary, size := UiKit.SMALL) -> Control:
	var type := GameData.damage_type(item)
	var own: bool = type in Stats.own_types(Profile.loadout())
	var line := LobbyKit.row(6)
	line.add_child(LobbyKit.centered(IconView.new("stat", type, size * 1.7)))
	var words := "Deals physical damage" if type == "phys" else "Deals magic damage"
	var label := LobbyKit.wrapped(UiKit.label(LobbyKit.t(words) if own else LobbyKit.t("%s, not your kind: a bit weaker") % LobbyKit.t(words), size, UiKit.INK if own else LobbyKit.BAD))
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(label)
	return line

## A ribbon with an arrow: how much more or less you would have.
class Change extends Control:
	var _by := 0
	var _text := ""
	var _size := 18

	func _init(by: int, percent: bool, size_px: int) -> void:
		_by = by
		_size = size_px
		_text = "%d%s" % [absi(by), "%" if percent else ""]
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiKit.title_font().get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x + _size * 1.5 + 6, _size * 1.6)

	func _draw() -> void:
		var up := _by > 0
		draw_style_box(UiKit.block(Color("4cae57") if up else Color("e0604f"), int(size.y / 2.0), 0, 5), Rect2(Vector2.ZERO, size))
		var a := _size * 0.72
		LobbyGlyph.paint(self, "up" if up else "down", Rect2(Vector2(_size * 0.45, (size.y - a) / 2.0 - 1), Vector2.ONE * a), Color.WHITE)
		var at := Vector2(_size * 1.28, size.y / 2.0 + _size * 0.34 - 1)
		draw_string_outline(UiKit.title_font(), at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, 6, UiKit.INK)
		draw_string(UiKit.title_font(), at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, Color.WHITE)
