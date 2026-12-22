class_name IconView
extends Control
## STUB: the HUD agent replaces the drawing. Shows an item, ability, consumable or gold.
var kind := "item"       ## "item" | "ability" | "consumable" | "gold"
var id := ""
var rarity := 0

func _init(icon_kind := "item", icon_id := "", size_px := 56.0, icon_rarity := 0) -> void:
	kind = icon_kind
	id = icon_id
	rarity = icon_rarity
	custom_minimum_size = Vector2.ONE * size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_style_box(UiKit.block(Color(GameData.rarity(rarity).color), 12, 0, 6), Rect2(Vector2.ZERO, size))
	draw_string(UiKit.title_font(), Vector2(size.x * 0.3, size.y * 0.65), id.left(1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size.y * 0.5), UiKit.INK)
