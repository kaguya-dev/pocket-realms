class_name HudTape
extends Control
## Experience as a yellow measuring tape being pulled out.

var part := 0.0:
	set(value):
		if not is_equal_approx(part, value):
			part = value
			queue_redraw()

func _init(width := 200.0, height := 16.0) -> void:
	custom_minimum_size = Vector2(width, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var ci := get_canvas_item()
	HudArt.begin(ci)
	var box := Rect2(Vector2(3, 2), size - Vector2(6, 6))
	HudArt.fill(ci, HudArt.rounded(box.grow(3), 6), UiKit.INK)
	HudArt.fill(ci, HudArt.moved(HudArt.rounded(box.grow(3), 6), Vector2(0, 2)), UiKit.INK)
	HudArt.fill(ci, HudArt.rounded(box, 3), Color("8a5a78"))
	var pulled := box
	pulled.size.x *= clampf(part, 0.0, 1.0)
	if pulled.size.x > 2.0:
		HudArt.fill(ci, HudArt.rounded(pulled, 3), UiKit.GOLD)
		HudArt.bar(ci, pulled.position + Vector2(1, pulled.size.y * 0.15), pulled.position + Vector2(pulled.size.x - 1, pulled.size.y * 0.15), pulled.size.y * 0.3, Color(1, 1, 1, 0.35))
	for i in range(1, 10):
		var x := box.position.x + box.size.x * i / 10.0
		var tall := box.size.y * (0.75 if i == 5 else 0.45)
		HudArt.bar(ci, Vector2(x, box.end.y), Vector2(x, box.end.y - tall), 1.5, Color(UiKit.INK, 0.8))
	HudArt.end()
