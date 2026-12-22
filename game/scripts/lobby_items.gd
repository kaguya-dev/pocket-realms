class_name LobbyItems
## Small pieces for showing items: bag squares and stat lines.

const SLOT_NAMES := {"weapon": "Weapon", "armor": "Armour", "charm": "Charm"}

static func icon(item: Dictionary, size: float) -> Control:
	if item.is_empty():
		var empty := Panel.new()
		var style := UiKit.block(Color(UiKit.INK, 0.25), 12, 0, 4)
		style.border_color = Color(UiKit.INK, 0.6)
		empty.add_theme_stylebox_override("panel", style)
		empty.custom_minimum_size = Vector2.ONE * size
		return LobbyKit.centered(empty)
	return LobbyKit.centered(IconView.new("item", item.id, size, int(item.rarity)))

static func slot_of(item: Dictionary) -> String: return GameData.items()[item.id].slot

## Rarity as text that stays readable on paper.
static func rarity_ink(item: Dictionary) -> Color:
	return Color(GameData.rarity(item.rarity).color).darkened(0.42)

## Best first.
static func sorted(bag: Array) -> Array:
	var list := bag.duplicate()
	list.sort_custom(func(a, b):
		if a.rarity != b.rarity: return a.rarity > b.rarity
		if a.level != b.level: return a.level > b.level
		return a.id + a.uid < b.id + b.uid)
	return list

static func stat_line(text: String, size := 18) -> HBoxContainer:
	var line := LobbyKit.row(6)
	line.add_child(LobbyKit.trimmed(UiKit.label(text, size)))
	return line

## Lines for `item`; with `against`, each line also says what would change.
static func stat_lines(item: Dictionary, against: Variant = null, size := 18) -> Array:
	var gives := Stats.of_item(item)
	var other: Dictionary = Stats.of_item(against) if against is Dictionary and not against.is_empty() else {}
	var out := []
	for stat in Stats.NAMES:
		var now: float = gives.get(stat, 0.0)
		var change: float = now - other.get(stat, 0.0)
		var percent: bool = GameData.item_rules().stats[stat].percent
		var shown := roundi(now * (100.0 if percent else 1.0))
		var moved := roundi(change * (100.0 if percent else 1.0))
		if shown == 0 and (against == null or moved == 0):
			continue
		var line := stat_line(Stats.describe(stat, now), size)
		if against != null and moved != 0:
			var tint := LobbyKit.GOOD if moved > 0 else LobbyKit.BAD
			line.add_child(LobbyGlyph.new("up" if moved > 0 else "down", 14, tint))
			line.add_child(LobbyKit.title("%d%s" % [absi(moved), "%" if percent else ""], size, tint))
		out.append(line)
	return out

## A bag square. Everything on it is drawn, so 60 of them stay cheap.
class Cell extends Button:
	var item: Dictionary
	var chosen := false:
		set(value): chosen = value; queue_redraw()
	var worn := false:
		set(value): worn = value; _badge.visible = value
	var _badge := Panel.new()

	func _init(the_item: Dictionary, side: float) -> void:
		item = the_item
		custom_minimum_size = Vector2.ONE * side
		tooltip_text = Stats.item_name(item)
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(10))
		var picture := IconView.new("item", item.id, side - 8, int(item.rarity))
		LobbyKit.fill(self, picture, Vector4(4, 4, 4, 4))
		var level := UiKit.sign_text(str(int(item.level)), 16)
		level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		level.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		LobbyKit.fill(self, level, Vector4(0, 0, 9, 5))
		_badge.add_theme_stylebox_override("panel", UiKit.block(LobbyKit.GOOD, 12, 0, 3))
		_badge.size = Vector2(26, 26)
		_badge.position = Vector2(-3, -3)
		_badge.visible = false
		add_child(_badge)
		LobbyKit.fill(_badge, LobbyGlyph.new("check", 16, Color.WHITE), Vector4(4, 4, 4, 4))
		LobbyKit.ignore_mouse(_badge)
		UiKit.juice(self)

	func _draw() -> void:
		if chosen:
			draw_style_box(UiKit.block(Color.WHITE, 14, 0, 4), Rect2(Vector2(-3, -3), size + Vector2(6, 6)))
