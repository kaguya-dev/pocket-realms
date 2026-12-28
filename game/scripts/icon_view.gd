class_name IconView
extends Control
## A toy token showing an item, gadget, consumable, gold, class emblem, ultimate, perk, class path or number.
## Better items sit on fancier tokens: square, eight-sided, flower, then a sunburst. The studs
## along the bottom count the same thing, so rarity never depends on colour alone.

var kind := "item"       ## "item" | "ability" | "consumable" | "gold" | "gem" | "class" | "ultimate" | "perk" | "path" | "stat" | "spring"
var id := ""
var rarity := 0

func _init(icon_kind := "item", icon_id := "", size_px := 56.0, icon_rarity := 0) -> void:
	kind = icon_kind
	id = icon_id
	rarity = icon_rarity
	custom_minimum_size = Vector2.ONE * size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _is_weapon() -> bool:
	return kind == "item" and GameData.items().get(id, {}).get("slot") == "weapon"

func _enter_tree() -> void:
	if _is_weapon() and HudIconStudio.photo(id) == null:
		var studio := HudIconStudio.open()
		if studio:
			studio.order(id)
			if not studio.photo_taken.is_connected(_on_photo):
				studio.photo_taken.connect(_on_photo)

func _on_photo(done: String) -> void:
	if done == id:
		queue_redraw()

func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size / 2.0 - Vector2(0, s * 0.02)
	var ci := get_canvas_item()
	HudArt.begin(ci)
	match kind:
		"ability": _token(ci, HudArt.ellipse(c, s * 0.435, s * 0.435, 40), Color(GameData.abilities().get(id, {}).get("color", "c9b79a")).darkened(0.12), s)
		"consumable": _token(ci, HudArt.rounded(Rect2(c - Vector2.ONE * s * 0.4, Vector2.ONE * s * 0.8), s * 0.22), Color(GameData.consumables().get(id, {}).get("color", "c9b79a")).lerp(UiKit.CREAM, 0.6), s)
		"class": _token(ci, _crest(c, s), _class_color(id).lightened(0.12), s)
		"ultimate": _token(ci, HudArt.wavy(c, s * 0.45, 14, 0.92, false), _ult_color(), s)
		"perk": _token(ci, _patch(c, s), _perk_color().lerp(UiKit.CREAM, 0.3), s)
		"path": _token(ci, HudArt.wavy(c, s * 0.45, 8, 0.88, false), _path_color(), s)
		"item": _token(ci, _rarity_shape(c, s), Color(GameData.rarity(rarity).color), s)
		"spring":
			_token(ci, HudArt.wavy(c, s * 0.45, 12, 0.9, false), Color(GameData.rarity(3).color), s)
			HudArt.end()
			LobbyGlyph.paint(self, "spring", Rect2(c - Vector2.ONE * s * 0.26, Vector2.ONE * s * 0.52), UiKit.CREAM)
			return
	if _is_weapon() and HudIconStudio.photo(id):
		var side := s * 0.86
		HudArt.flush()
		draw_texture_rect(HudIconStudio.photo(id), Rect2(c - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)
	else:
		var art := kind if kind in ["gold", "gem"] else "weapon" if _is_weapon() else HudPathArt.of_stat(id) if kind == "stat" else kind + "_" + id if kind in ["class", "ultimate", "perk", "path"] else id
		var reach: float = s * {"gold": 0.5, "gem": 0.46, "stat": 0.44, "ability": 0.315, "class": 0.31, "ultimate": 0.34}.get(kind, 0.33)
		for part in HudIconArt.parts(art):
			HudArt.fill(ci, HudArt.moved(part[0], c, reach), part[1])
	if kind == "item":
		_studs(ci, c, s)
	HudArt.end()

func _token(ci: RID, shape: PackedVector2Array, color: Color, s: float) -> void:
	HudArt.enamel(ci, shape, color, s * 0.05, s * 0.035)
	# A slanted shine across the upper left, like polished enamel.
	var shine := PackedVector2Array([Vector2(0, s * 0.5), Vector2(0, s * 0.24), Vector2(s * 0.24, 0), Vector2(s * 0.5, 0)])
	HudArt.fill_inside(ci, HudArt.moved(shine, size / 2.0 - Vector2.ONE * s / 2.0), HudArt.grown(shape, -s * 0.05), Color(1, 1, 1, 0.3))

func _class_color(cls: String) -> Color:
	return Color(GameData.classes().get(cls, {}).get("color", "c9b79a"))

## The three ultimates of a class share its colour in three shades, so they never look the same.
func _ult_color() -> Color:
	var cls := GameData.ult_class(id)
	var color := _class_color(cls).darkened(0.08)
	if cls == "":
		return color
	match GameData.classes()[cls].ultimates.keys().find(id):
		1: return color.lerp(Color("4a2f7a"), 0.5)
		2: return color.lerp(UiKit.CREAM, 0.62)
	return color

func _path_color() -> Color:
	for cls in GameData.classes():
		for step in GameData.classes()[cls].specs.values():
			if step.has(id):
				return _class_color(cls).lerp(UiKit.CREAM, 0.25)
	return Color("d9b98a")

## A class's own perks wear its colour; the ones everybody shares are sand.
func _perk_color() -> Color:
	for cls in GameData.classes():
		if GameData.classes()[cls].perks.has(id):
			return _class_color(cls)
	return Color("d9b98a")

## A crest: flat top, pointed bottom.
func _crest(c: Vector2, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.4, -0.3), Vector2(-0.3, -0.41), Vector2(0.3, -0.41), Vector2(0.4, -0.3), Vector2(0.4, 0.16), Vector2(0.24, 0.36), Vector2(0, 0.46), Vector2(-0.24, 0.36), Vector2(-0.4, 0.16)]:
		out.append(c + p * s)
	return out

## A cloth patch with bitten corners.
func _patch(c: Vector2, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner in 4:
		var at := Vector2(0.41, 0.41).rotated(corner * PI / 2.0)
		for i in 5:
			out.append(c + (at + Vector2.from_angle(corner * PI / 2.0 - PI / 2.0 - i * PI / 8.0) * 0.13) * s)
	return out

func _rarity_shape(c: Vector2, s: float) -> PackedVector2Array:
	match rarity:
		0: return HudArt.rounded(Rect2(c - Vector2.ONE * s * 0.4, Vector2.ONE * s * 0.8), s * 0.13)
		1:
			var out := PackedVector2Array()
			for i in 8:
				out.append(c + Vector2.from_angle(TAU * (i + 0.5) / 8.0) * s * 0.45)
			return out
		2: return HudArt.wavy(c, s * 0.445, 8, 0.86, false)
	return HudArt.wavy(c, s * 0.46, 12, 0.82, true)

func _studs(ci: RID, c: Vector2, s: float) -> void:
	for i in rarity:
		var at := c + Vector2((i - (rarity - 1) / 2.0) * s * 0.17, s * 0.39)
		HudArt.disc(ci, at, s * 0.085, UiKit.INK)
		HudArt.disc(ci, at, s * 0.052, Color("fff6c8"))
