class_name HudBeltSlot
extends Control
## One consumable on the belt: picture, key and how many are left.

const SIZE := 54.0
var id: String
var _icon: IconView
var _count := -1
var _calling := false      # "press me now"
var _badge := Control.new()
var _shade := Control.new()
var _left := 0.0           # seconds until it works again
var _part := 0.0           # 1 = just used, 0 = ready
var _shine := 0.0
var _no := 0.0             # 1 = just refused

func _init(the_id: String, action: String) -> void:
	id = the_id
	custom_minimum_size = Vector2(SIZE, SIZE + 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = IconView.new("consumable", id, SIZE)
	_icon.size = Vector2.ONE * SIZE
	add_child(_icon)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(_draw_shade)
	add_child(_shade)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.draw.connect(func():
		if _count > 0:
			HudArt.enamel(_badge.get_canvas_item(), HudArt.ellipse(Vector2(SIZE - 6, 7), 9, 9), UiKit.CORAL, 2.5, 1.5)
			HudArt.text(_badge, str(_count), Vector2(SIZE - 6, 7), 15))
	add_child(_badge)
	var key := HudKeycap.new(action, 14)
	key.position = Vector2(SIZE / 2.0 - key.size.x / 2.0, SIZE - 11)
	add_child(key)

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
	_calling = down and usable and _left <= 0.0
	queue_redraw()

## `wait`: [seconds left, out of how many]. The same clock as on the gadgets.
func show_wait(wait: Array) -> void:
	var part := clampf(wait[0] / maxf(wait[1], 0.01), 0.0, 1.0)
	if part <= 0.0 and _part > 0.0 and _count > 0:
		HudArt.bounce(_icon, 1.35)
		_shine = 1.0
	if part != _part or _shine > 0.0 or _no > 0.0:
		_shine = move_toward(_shine, 0.0, get_process_delta_time() * 2.2)
		_no = move_toward(_no, 0.0, get_process_delta_time() * 1.8)
		_shade.queue_redraw()
	_part = part
	_left = wait[0]

## Asked too early: it shakes its head, and the seconds light up. No sound.
func not_yet() -> void:
	LobbyKit.wiggle(_icon)
	_no = 1.0

func _draw_shade() -> void:
	var ci := _shade.get_canvas_item()
	var c := Vector2.ONE * SIZE * 0.5
	if _part > 0.0:
		var edge := HudArt.rounded(Rect2(Vector2.ZERO, Vector2.ONE * SIZE).grow(-SIZE * 0.08), SIZE * 0.2)
		HudArt.fill(ci, edge, Color(UiKit.INK, 0.45))
		HudArt.fill_inside(ci, edge, HudArt.moved(HudArt.pie(Vector2.ZERO, SIZE * 0.7, _part), c), Color(UiKit.INK, 0.5))
		HudArt.text(_shade, str(ceili(_left)), c - Vector2(0, 4), roundi(24 + 8 * _no), UiKit.CREAM.lerp(UiKit.CORAL, _no))
	if _shine > 0.0:
		_shade.draw_arc(c, SIZE * (0.8 - 0.24 * _shine), 0, TAU, 40, Color(1, 0.96, 0.7, _shine), 6.0 * _shine, true)

func _draw() -> void:
	if _calling:
		var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)
		HudArt.fill(get_canvas_item(), HudArt.rounded(Rect2(Vector2.ZERO, Vector2.ONE * SIZE).grow(5 + beat * 5), 18), Color(UiKit.GOLD, 0.95))
