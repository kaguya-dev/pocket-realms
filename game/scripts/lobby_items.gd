class_name LobbyItems
## Small pieces for showing items: bag squares and stat lines.

const SLOT_NAMES := {"weapon": "Weapon", "hat": "Hat", "armor": "Armour", "charm": "Charm"}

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

## "Masterwork Felt Vest"; other languages may turn the words around.
static func full_name(item: Dictionary) -> String:
	var plain := LobbyKit.t(GameData.items()[item.id].name)
	if item.rarity == 0:
		return plain
	return LobbyKit.t("{rarity} {item}").format({"rarity": LobbyKit.t(GameData.rarity(item.rarity).name), "item": plain})

static func grade(item: Dictionary) -> String:
	return LobbyKit.t("%s, level %d") % [LobbyKit.t(GameData.rarity(item.rarity).name), item.level]

static func describe(stat: String, value: float) -> String:
	return "%s %s" % [amount(stat, value), LobbyKit.t(GameData.item_rules().stats[stat].name)]

static func amount(stat: String, value: float) -> String:
	return "%+d%%" % roundi(value * 100.0) if GameData.item_rules().stats[stat].percent else "%+d" % roundi(value)

## What an item does for you, with the bonus for weapons your class loves.
static func gives(item: Dictionary) -> Dictionary:
	var out := Stats.of_item(item)
	if Stats.likes(Profile.data["class"], item):
		out.power = out.get("power", 0.0) + Stats.FAVORITE_BONUS
	return out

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
	var given := gives(item)
	var other: Dictionary = gives(against) if against is Dictionary and not against.is_empty() else {}
	var out := []
	for stat in Stats.NAMES:
		var now: float = given.get(stat, 0.0)
		var change: float = now - other.get(stat, 0.0)
		var percent: bool = GameData.item_rules().stats[stat].percent
		var shown := roundi(now * (100.0 if percent else 1.0))
		var moved := roundi(change * (100.0 if percent else 1.0))
		if shown == 0 and (against == null or moved == 0):
			continue
		var line := stat_line(describe(stat, now), size)
		if against != null and moved != 0:
			var tint := LobbyKit.GOOD if moved > 0 else LobbyKit.BAD
			line.add_child(LobbyGlyph.new("up" if moved > 0 else "down", 14, tint))
			line.add_child(LobbyKit.title("%d%s" % [absi(moved), "%" if percent else ""], size, tint))
		out.append(line)
	return out

static var _strong := {}
static var _strong_for := 0

## uid -> how much stronger, for everything in the bag that beats what you wear. Remembered until something changes.
static func stronger() -> Dictionary:
	var now := [Profile.loadout(), Profile.data.bag.map(func(i): return i.uid)].hash()
	if now != _strong_for:
		_strong_for = now
		_strong = {}
		for item in Profile.stronger():
			_strong[item.uid] = Profile.gain(item)
	return _strong

## How many of the three places have something better waiting. Counting every item only made noise.
static func slots_to_improve() -> int:
	var slots := {}
	for uid in stronger():
		slots[slot_of(Profile.find(uid))] = true
	return slots.size()

## A bag square. Everything on it is drawn, so 60 of them stay cheap.
## Top left: a tick for what you wear, an arrow for what is stronger. Bottom left: a lock or a "new" dot.
class Cell extends Button:
	var item: Dictionary
	var chosen := false:
		set(value): chosen = value; queue_redraw()
	var better := false
	var fresh := false
	var picture: IconView
	var _corner := Panel.new()
	var _sign := LobbyGlyph.new("check", 16, Color.WHITE)
	var _lock := Panel.new()
	var _dot := Panel.new()
	var _swapped := Panel.new()          ## came from a friend, so it can't be traded again

	func _init(the_item: Dictionary, side: float) -> void:
		item = the_item
		custom_minimum_size = Vector2.ONE * side
		tooltip_text = LobbyItems.full_name(item)
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(10))
		picture = IconView.new("item", item.id, side - 8, int(item.rarity))
		LobbyKit.fill(self, picture, Vector4(4, 4, 4, 4))
		var level := UiKit.sign_text(str(int(item.level)), 16)
		level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		level.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		LobbyKit.fill(self, level, Vector4(0, 0, 7, 3))
		_put(_corner, Vector2(-4, -4), 28, LobbyKit.GOOD)
		LobbyKit.fill(_corner, _sign, Vector4(5, 4, 5, 6))
		_put(_lock, Vector2(-4, side - 24), 28, UiKit.GOLD)
		LobbyKit.fill(_lock, LobbyGlyph.new("lock", 16), Vector4(5, 4, 5, 6))
		_put(_swapped, Vector2(side - 22, -4), 26, Color("8f7fe0"))
		LobbyKit.fill(_swapped, LobbyGlyph.new("swap", 14, Color.WHITE), Vector4(5, 4, 5, 6))
		_put(_dot, Vector2(0, side - 18), 18, UiKit.CORAL)
		UiKit.juice(self)

	func _put(badge: Panel, at: Vector2, wide: float, color: Color) -> void:
		badge.add_theme_stylebox_override("panel", UiKit.block(color, int(wide / 2.0), 0, 5))
		badge.size = Vector2.ONE * wide
		badge.position = at
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(badge)

	func mark(worn: bool, stronger_one: bool) -> void:
		better = stronger_one and not worn
		_corner.visible = worn or better
		_sign.kind = "check" if worn else "up"
		_lock.visible = Profile.is_kept(item) or Profile.is_promised(item.uid)
		_swapped.visible = item.get("traded", false)
		fresh = Profile.is_new(item)
		_dot.visible = fresh and not _lock.visible

	func _draw() -> void:
		if chosen:
			draw_style_box(UiKit.block(Color.WHITE, 14, 0, 4), Rect2(Vector2(-3, -3), size + Vector2(6, 6)))
