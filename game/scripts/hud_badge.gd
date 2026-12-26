class_name HudBadge
extends Control
## A small tin cog with a number on it: your level.

var number := 1:
	set(value):
		if value != number:
			number = value
			queue_redraw()
			if is_inside_tree():
				HudArt.bounce(self, 1.7)

func _init(at_level := 1, size_px := 40.0) -> void:
	custom_minimum_size = Vector2.ONE * size_px
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	number = at_level

func _draw() -> void:
	var s := size.x
	HudArt.begin(get_canvas_item())
	HudArt.enamel(get_canvas_item(), HudArt.wavy(size / 2.0, s * 0.43, 10, 0.87, false), UiKit.GOLD, s * 0.07, s * 0.05)
	HudArt.text(self, str(number), size / 2.0, int(s * 0.5))
	HudArt.end()
