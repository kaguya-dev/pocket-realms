class_name HudBeltSlot
extends Control
## One consumable on the belt: picture, key and how many are left. With none left only an empty loop stays.
## The square of the picture belongs to whatever covers it while the item rests, see HudGadget for the look.

const SIZE := 52.0
var id: String
var _icon: IconView
var _count := -1
var _spent := false        # there are some, but not for this mission
var _calling := false      # "press me now"
var _drawn := -1
var _badge := Control.new()
var _shade := Control.new()
var _left := 0.0           # seconds until it works again
var _part := 0.0           # 1 = just used, 0 = ready
var _shine := 0.0
var _no := 0.0             # 1 = just refused
var _drawn_part := -1.0
var _drawn_left := -1
var _key: HudKeycap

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
			HudArt.begin(_badge.get_canvas_item())
			HudArt.enamel(_badge.get_canvas_item(), HudArt.ellipse(Vector2(SIZE - 6, 7), 9, 9), UiKit.MUTED if _spent else UiKit.CORAL, 2.5, 1.5)
			HudArt.text(_badge, "0" if _spent else str(_count), Vector2(SIZE - 6, 7), 15)
			HudArt.end())
	add_child(_badge)
	_key = HudKeycap.new(action, 14)
	_key.position = Vector2(SIZE / 2.0 - _key.size.x / 2.0, SIZE - 11)
	add_child(_key)

## `most`: how many may still be used in this mission. That is what the number shows, down to a grey 0.
func show_count(count: int, down: bool, most := 99) -> void:
	var spent := count > 0 and most < 1
	count = 1 if spent else mini(count, most)
	if spent != _spent:
		_spent = spent
		_badge.queue_redraw()
	if count != _count:
		if count > _count and _count >= 0:
			HudArt.bounce(_icon, 1.4)
		elif _count >= 0:
			HudArt.bounce(_icon, 0.7)
		_count = count
		_badge.queue_redraw()
	# The key only works when you're down, everything else only when you're up.
	var usable := count > 0 and (id == "spare_key") == down
	_icon.modulate = Color(0.62, 0.55, 0.7, 0.6) if spent else Color.WHITE if usable or (count > 0 and not down) else Color(0.62, 0.55, 0.7, 0.6)
	var calls := down and usable and _left <= 0.0
	if calls or _calling or count != _drawn:
		_drawn = count
		queue_redraw()
	_calling = calls
	_icon.visible = count > 0
	_key.modulate.a = 1.0 if count > 0 else 0.0

## `wait`: [seconds left, out of how many]. The same clock as on the gadgets.
func show_wait(wait: Array) -> void:
	var part := clampf(wait[0] / maxf(wait[1], 0.01), 0.0, 1.0)
	if part <= 0.0 and _part > 0.0 and _count > 0:
		HudArt.bounce(_icon, 1.35)
		_shine = 1.0
	# In steps nobody can tell apart, like the gadgets: a long rest costs next to nothing.
	if absf(part - _drawn_part) > 0.012 or (part <= 0.0) != (_drawn_part <= 0.0) or ceili(wait[0]) != _drawn_left or _shine > 0.0 or _no > 0.0:
		_shine = move_toward(_shine, 0.0, get_process_delta_time() * 2.2)
		_no = move_toward(_no, 0.0, get_process_delta_time() * 1.8)
		_drawn_part = part
		_drawn_left = ceili(wait[0])
		_shade.queue_redraw()
	_part = part
	_left = wait[0]

## Asked too early: it shakes its head, and the seconds light up. No sound.
func not_yet() -> void:
	LobbyKit.wiggle(_icon)
	_no = 1.0

func is_ready() -> bool: return _part <= 0.0

func _draw_shade() -> void:
	var ci := _shade.get_canvas_item()
	var c := Vector2.ONE * SIZE * 0.5
	HudArt.begin(ci)
	if _part > 0.0 and _count > 0:
		var edge := HudArt.rounded(Rect2(Vector2.ZERO, Vector2.ONE * SIZE).grow(-SIZE * 0.08), SIZE * 0.2)
		HudArt.fill(ci, edge, Color(UiKit.INK, 0.45))
		HudArt.fill_inside(ci, edge, HudArt.moved(HudArt.pie(Vector2.ZERO, SIZE * 0.7, _part), c), Color(UiKit.INK, 0.5))
		HudArt.text(_shade, str(ceili(_left)), c - Vector2(0, 4), roundi(24 + 8 * _no), UiKit.CREAM.lerp(UiKit.CORAL, _no))
	if _shine > 0.0:
		HudArt.fill(ci, HudArt.arc(c, SIZE * (0.8 - 0.24 * _shine), maxf(6.0 * _shine, 0.5), 0.0, TAU), Color(1, 0.96, 0.7, _shine))
	HudArt.end()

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
