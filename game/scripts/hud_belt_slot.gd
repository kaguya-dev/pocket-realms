class_name HudBeltSlot
extends Control
## One consumable on the belt: picture, key and how many are left. With none left only an empty loop stays.
## The square of the picture belongs to whatever covers it while the item rests, see HudGadget for the look.

const SIZE := 52.0
var id: String
var _icon: IconView
var _count := -1
var _calling := false      # "press me now"
var _drawn := -1
var _badge := Control.new()
var _key: HudKeycap

func _init(the_id: String, action: String) -> void:
	id = the_id
	custom_minimum_size = Vector2(SIZE, SIZE + 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = IconView.new("consumable", id, SIZE)
	_icon.size = Vector2.ONE * SIZE
	add_child(_icon)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.draw.connect(func():
		if _count > 0:
			HudArt.begin(_badge.get_canvas_item())
			HudArt.enamel(_badge.get_canvas_item(), HudArt.ellipse(Vector2(SIZE - 6, 7), 9, 9), UiKit.CORAL, 2.5, 1.5)
			HudArt.text(_badge, str(_count), Vector2(SIZE - 6, 7), 15)
			HudArt.end())
	add_child(_badge)
	_key = HudKeycap.new(action, 14)
	_key.position = Vector2(SIZE / 2.0 - _key.size.x / 2.0, SIZE - 11)
	add_child(_key)

func show_count(count: int, down: bool) -> void:
	if count != _count:
		if count > _count and _count >= 0:
			HudArt.bounce(_icon, 1.4)
		elif _count >= 0:
			HudArt.bounce(_icon, 0.7)
		_count = count
		_badge.queue_redraw()
	# The key only works when you're down, everything else only when you're up.
	var usable := count > 0 and (id == "spare_key") == down
	_icon.modulate = Color.WHITE if usable or (count > 0 and not down) else Color(0.62, 0.55, 0.7, 0.6)
	var calls := down and usable
	if calls or _calling or count != _drawn:
		_drawn = count
		queue_redraw()
	_calling = calls
	_icon.visible = count > 0
	_key.modulate.a = 1.0 if count > 0 else 0.0

func _draw() -> void:
	if _count <= 0:
		var loop := HudArt.rounded(Rect2(Vector2.ZERO, Vector2.ONE * SIZE).grow(-SIZE * 0.14), 10)
		HudArt.begin(get_canvas_item())
		HudArt.fill(get_canvas_item(), loop, Color(UiKit.INK, 0.3))
		HudArt.stitches(get_canvas_item(), HudArt.closed(loop), 5.0, 4.0, 2.0, Color(UiKit.CREAM, 0.6))
		HudArt.end()
	if _calling:
		var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)
		HudArt.fill(get_canvas_item(), HudArt.rounded(Rect2(Vector2.ZERO, Vector2.ONE * SIZE).grow(5 + beat * 5), 18), Color(UiKit.GOLD, 0.95))
