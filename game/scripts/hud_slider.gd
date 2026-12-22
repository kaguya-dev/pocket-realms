class_name HudSlider
extends HSlider
## A volume slider that looks like a wooden bead on a rail.

func _init(at: float) -> void:
	max_value = 1.0
	step = 0.05
	value = at
	custom_minimum_size = Vector2(190, 34)
	var nothing := StyleBoxEmpty.new()
	nothing.content_margin_top = 34
	for part in ["slider", "grabber_area", "grabber_area_highlight"]:
		add_theme_stylebox_override(part, nothing)
	var blank := ImageTexture.create_from_image(Image.create_empty(28, 28, false, Image.FORMAT_RGBA8))
	for part in ["grabber", "grabber_highlight", "grabber_disabled"]:
		add_theme_icon_override(part, blank)
	value_changed.connect(func(_v): queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _draw() -> void:
	var ci := get_canvas_item()
	var rail := Rect2(6, size.y / 2.0 - 5, size.x - 12, 10)
	HudArt.enamel(ci, HudArt.rounded(rail, 5), Color("d9bd8a"), 3.5, 2)
	var x := 14.0 + (size.x - 28.0) * value
	var used := Rect2(rail.position, Vector2(x - rail.position.x, 10))
	HudArt.fill(ci, HudArt.rounded(used, 5), UiKit.TEAL)
	var bead := HudArt.ellipse(Vector2(x, size.y / 2.0), 11, 11)
	if has_focus():
		HudArt.fill(ci, HudArt.grown(bead, 7), Color.WHITE)
	HudArt.enamel(ci, bead, UiKit.CORAL, 3.5, 2)
	HudArt.disc(ci, Vector2(x - 4, size.y / 2.0 - 4), 2.6, Color(1, 1, 1, 0.8))
