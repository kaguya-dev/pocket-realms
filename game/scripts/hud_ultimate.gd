class_name HudUltimate
extends Control
## The crown of the group. Colour rises in it while you fight; a full one is ringed in gold, wears
## its crown, and breathes slowly until you use it.

const SIZE := 98.0
const PATIENCE := 9.0         ## seconds
const HOPS := 3.5
var cls := ""             ## the ultimate's id
var _icon: IconView
var _behind := Control.new()
var _shade := Control.new()
var _part := -1.0
var _pop := 0.0
var _drawn := -1.0
var _wait := 0.0
var _unused := 0.0
var _percent := UiKit.sign_text("", 30, Color("fff0b0"))      ## says why nothing happened
var _saying: Tween

func _init(the_class: String) -> void:
	cls = the_class
	custom_minimum_size = Vector2(SIZE, SIZE + 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_behind.draw.connect(_draw_glow)
	add_child(_behind)
	_icon = IconView.new("ultimate", cls, SIZE)
	_icon.size = Vector2.ONE * SIZE
	_icon.pivot_offset = _icon.size / 2.0
	add_child(_icon)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(_draw_shade)
	add_child(_shade)
	var key := HudKeycap.new("ultimate", 19)
	key.position = Vector2(SIZE / 2.0 - key.size.x / 2.0, SIZE - 16)
	add_child(key)
	_percent.set_anchors_preset(Control.PRESET_FULL_RECT)
	_percent.offset_bottom = -14
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_percent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_percent.modulate.a = 0.0
	add_child(_percent)

## Pressed too early: it shakes its head and says how far it is.
func not_yet() -> void:
	_percent.text = "%d%%" % floori(clampf(_part, 0.0, 0.99) * 100.0)
	LobbyKit.wiggle(_icon)
	if _saying:
		_saying.kill()
	_percent.modulate.a = 1.0
	_saying = create_tween()
	_saying.tween_interval(0.9)
	_saying.tween_property(_percent, "modulate:a", 0.0, 0.3)

func is_ready() -> bool: return _part >= 1.0

func show_charge(part: float) -> void:
	if part >= 1.0 and _part >= 0.0 and _part < 1.0:
		HudArt.bounce(_icon, 1.25)
		_pop = 1.0
	elif part < _part - 0.5:
		HudArt.bounce(_icon, 0.75)
	# Left alone for a while, it hops now and then: people forget it in the thick of things.
	_unused = _unused + get_process_delta_time() if part >= 1.0 else 0.0
	if _unused > PATIENCE:
		_unused -= HOPS
		HudArt.bounce(_icon, 1.22)
		_pop = 0.7
	if part != _part and (absf(part - _drawn) > 0.008 or part >= 1.0 or part <= 0.0):
		_drawn = part
		_shade.queue_redraw()
		if part >= 1.0 or _part >= 1.0 or _part < 0.0: _behind.queue_redraw()
	_part = part
	_pop = move_toward(_pop, 0.0, get_process_delta_time() * 1.6)
	# It breathes a dozen times a second; more often nobody sees.
	_wait -= get_process_delta_time()
	if _pop > 0.0 or (part >= 1.0 and _wait <= 0.0):
		_wait = 0.08
		_behind.queue_redraw()

func _middle() -> Vector2:
	return Vector2(SIZE * 0.5, SIZE * 0.48)

func _draw_glow() -> void:
	var ci := _behind.get_canvas_item()
	var c := _middle()
	HudArt.begin(ci)
	if _part >= 1.0:
		var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0025)
		var gold := UiKit.GOLD.lerp(Color("fff0b0"), breath * 0.6)
		var r := SIZE * (0.522 + 0.02 * breath + 0.12 * _pop)
		var crown := HudArt.moved(PackedVector2Array([Vector2(-0.8, 0.7), Vector2(-1.0, -0.5), Vector2(-0.45, 0.0), Vector2(0, -0.95), Vector2(0.45, 0.0), Vector2(1.0, -0.5), Vector2(0.8, 0.7)]), c - Vector2(0, r + 3.0), 14.0)
		HudArt.fill(ci, HudArt.grown(crown, 3.5), UiKit.INK)
		HudArt.disc(ci, c + Vector2(0, 3), r + 3.5, UiKit.INK)
		HudArt.disc(ci, c, r + 3.5, UiKit.INK)
		HudArt.fill(ci, crown, gold)
		HudArt.disc(ci, c, r, gold)
	else:
		HudArt.disc(ci, c + Vector2(0, 3), SIZE * 0.53, UiKit.INK)
		HudArt.disc(ci, c, SIZE * 0.53, UiKit.INK)
		HudArt.disc(ci, c, SIZE * 0.5, Color("5b4468"))
	HudArt.end()

## Darkens what is still missing, from the top down to a wavy edge.
func _draw_shade() -> void:
	if _part >= 1.0:
		return
	var ci := _shade.get_canvas_item()
	HudArt.begin(ci)
	var face := HudArt.wavy(_middle(), SIZE * 0.45, 14, 0.92, false)
	var level := _middle().y + SIZE * 0.45 * (1.0 - 2.0 * maxf(_part, 0.0))
	var dark := PackedVector2Array([Vector2(SIZE, -4), Vector2(0, -4)])
	for i in 13:
		dark.append(Vector2(SIZE * i / 12.0, level + sin(i * 1.05) * 3.0))
	HudArt.fill_inside(ci, face, dark, Color(Color("2a1838"), 0.68))
	if _part > 0.03:
		var edge := dark.slice(2)
		for line in Geometry2D.intersect_polyline_with_polygon(edge, face):
			HudArt.stroke(ci, line, 3.0, Color("fff0b0"))
	HudArt.end()
