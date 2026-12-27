class_name LifeBar
extends Control
## Health as a thick enamel bar in the colour of whoever it belongs to, sewn into pieces of 50 health. What a blow
## just took stays for a moment as a pale trail. On top lies the own shield, a strip of glass: it bursts, leaves an
## empty frame while it waits, and fills again with a bright rim. Shields from tricks are a mint sleeve over the glass.
## With little health left the bar turns into a striped warning tape and beats, so nobody needs to see red.
## It is drawn again only when something moved by a dot or more.

const PIECE := 50.0          ## health between two seams
const LOW := 0.3
const HOLDS := 0.45          ## seconds the trail stays
const GLASS := Color("c9f2ff")
const SLEEVE := Color("8ff0cf")
const GROOVE := Color("4a2a4e")
const TRAIL := Color("fff3d6")
const FULL_SLEEVE := 0.5     ## of all health: a trick's shield this big covers the glass
const BURST := 0.5           ## seconds

var value := 100.0
var max_value := 100.0:
	set(v):
		if v != max_value:
			max_value = maxf(v, 1.0)
			queue_redraw()
var shield := 0.0            ## from tricks
var own := 0.0:
	set(v):
		if v <= 0.0 and own > 0.0 and own_max > 0.0: _burst()
		own = v
var own_max := 0.0:
	set(v):
		if v != own_max:
			own_max = v
			queue_redraw()
var coming := false:         ## it is growing back
	set(v):
		if v != coming:
			coming = v
			queue_redraw()
var color: Color
var wide := 220.0
var high := 22.0
var _shown := -1.0           # parts of the whole, as drawn
var _trail := 0.0
var _hold := 0.0
var _drawn := Vector4(-1, -1, -1, -1)
var _line := 4.0
var _shards: Shards          # only for the big one
var _beats := false

func _init(its_color: Color, wide_ := 220.0, high_ := 22.0) -> void:
	color = its_color
	wide = wide_
	high = high_
	_line = clampf(high * 0.2, 2.5, 4.5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(wide + _line * 2.0, _tube().end.y + _line * 1.6).ceil()
	size = custom_minimum_size
	pivot_offset = _tube().get_center()

func _glass() -> Rect2:
	return Rect2(_line + high * 0.45, _line, wide - high * 0.9, high * 0.42)

func _tube() -> Rect2: return Rect2(_line, _line * 1.7 + high * 0.42, wide, high)

func is_low() -> bool: return value > 0.0 and value <= max_value * LOW

func _process(delta: float) -> void:
	var part := clampf(value / max_value, 0.0, 1.0)
	if _shown < 0.0:
		_shown = part
		_trail = part
	if part < _shown:
		_hold = HOLDS
		_shown = part
	elif part > _shown:
		_shown = move_toward(_shown, part, delta * 0.7)
	_hold -= delta
	if _trail < _shown: _trail = _shown
	elif _trail > _shown and _hold <= 0.0: _trail = move_toward(_trail, _shown, delta * 0.6)
	var beats := is_low()
	if beats != _beats:
		_beats = beats
		scale = Vector2.ONE
		queue_redraw()
	if beats and high > 14.0:
		scale = Vector2.ONE * (1.0 + 0.035 * maxf(sin(Time.get_ticks_msec() * 0.009), 0.0))
	var now := Vector4(_shown, _trail, own / own_max if own_max > 0.0 else 0.0, clampf(shield / (max_value * FULL_SLEEVE), 0.0, 1.0))
	var off := (now - _drawn).abs()
	if maxf(maxf(off.x, off.y), maxf(off.z, off.w)) * wide >= 1.5 or now != _drawn and (now == now.round() or _trail == _shown and off.y > 0.0):
		_drawn = now
		queue_redraw()

func _draw() -> void:
	var ci := get_canvas_item()
	var tube := _tube()
	HudArt.begin(ci)
	if own_max > 0.0 or _drawn.w > 0.0: _draw_glass_frame(ci)
	var edge := HudArt.rounded(tube.grow(_line), high)
	HudArt.fill(ci, HudArt.moved(edge, Vector2(0, _line * 0.6)), UiKit.INK)
	HudArt.fill(ci, edge, UiKit.INK)
	HudArt.fill(ci, HudArt.rounded(tube, high), GROOVE)
	if _trail > _shown + 0.004: _fill_to(ci, tube, _trail, TRAIL)
	if _shown > 0.0: _draw_life(ci, tube)
	if own_max > 0.0 or _drawn.w > 0.0: _draw_glass(ci)
	HudArt.end()

func _draw_life(ci: RID, tube: Rect2) -> void:
	var main := HudArt.RED if _beats else color
	_fill_to(ci, tube, _shown, main.darkened(0.24))
	var face := tube
	face.size.y *= 0.76
	_fill_to(ci, face, _shown, main)
	var end := tube.position.x + maxf(tube.size.x * _shown, high * 0.7)
	if _beats:
		var body := HudArt.rounded(Rect2(tube.position, Vector2(end - tube.position.x, tube.size.y)), high)
		var x := tube.position.x - high * 0.3
		while x < end:
			HudArt.fill_inside(ci, body, PackedVector2Array([Vector2(x, tube.end.y), Vector2(x + high * 0.42, tube.end.y), Vector2(x + high * 1.02, tube.position.y), Vector2(x + high * 0.6, tube.position.y)]), UiKit.CREAM)
			x += high * 0.95
	elif end - tube.position.x > high:
		HudArt.fill(ci, HudArt.rounded(Rect2(tube.position + Vector2(high * 0.4, high * 0.16), Vector2(end - tube.position.x - high * 0.8, high * 0.17)), high), main.lightened(0.6))
	if high > 14.0 and not _beats:
		var seams := int((max_value - 1.0) / PIECE)
		for i in seams:
			var x := tube.position.x + tube.size.x * (i + 1) * PIECE / max_value
			var thread := Color(UiKit.INK, 0.5) if x < end - 2.0 else Color(1, 1, 1, 0.16)
			HudArt.bar(ci, Vector2(x - 1.5, tube.end.y - 1.0), Vector2(x + 1.5, tube.end.y - high * 0.5), 2.6, thread)

## The frame of the glass lies behind the bar, so the two are one thing.
func _draw_glass_frame(ci: RID) -> void:
	var box := _glass()
	var frame := box.grow(_line * 0.85)
	frame.size.y += high * 0.5
	HudArt.fill(ci, HudArt.rounded(frame, _line * 2.0), UiKit.INK)
	HudArt.fill(ci, HudArt.rounded(box, high * 0.2), Color("56618f") if coming else Color("3a2344"))

func _draw_glass(ci: RID) -> void:
	var box := _glass()
	var part := _drawn.z
	if own_max > 0.0 and part <= 0.01 and not coming:      # broken: only the seam where it was
		var y := box.get_center().y
		HudArt.stitches(ci, PackedVector2Array([Vector2(box.position.x + 3.0, y), Vector2(box.end.x - 2.0, y)]), high * 0.3, high * 0.3, maxf(high * 0.08, 1.2), Color(GLASS, 0.5))
	elif part > 0.01:
		var body := box
		body.size.x = maxf(box.size.x * part, box.size.y)
		HudArt.fill(ci, HudArt.rounded(body, high * 0.2), Color("7cc9ea"))
		body.size.y *= 0.72
		HudArt.fill(ci, HudArt.rounded(body, high * 0.17), GLASS)
		body = Rect2(body.position + Vector2(high * 0.2, high * 0.07), Vector2(body.size.x - high * 0.4, high * 0.09))
		if body.size.x > 2.0: HudArt.fill(ci, HudArt.rounded(body, 2.0), Color.WHITE)
		if coming:
			var x := box.position.x + box.size.x * part
			HudArt.bar(ci, Vector2(x, box.position.y - 1.0), Vector2(x, box.end.y + 1.0), maxf(high * 0.16, 2.0), Color.WHITE)
	if _drawn.w > 0.0:
		var sleeve := box.grow(_line * 0.2)
		sleeve.size.x = maxf(sleeve.size.x * _drawn.w, high * 0.9)
		HudArt.fill(ci, HudArt.rounded(sleeve.grow(_line * 0.5), high * 0.35), UiKit.INK)
		HudArt.fill(ci, HudArt.rounded(sleeve, high * 0.3), SLEEVE)
		HudArt.fill(ci, HudArt.rounded(Rect2(sleeve.position + Vector2(high * 0.2, high * 0.08), Vector2(maxf(sleeve.size.x - high * 0.4, 1.0), high * 0.1)), 2.0), Color.WHITE)
		if high > 14.0:      # a soap bubble at its end
			var at := Vector2(sleeve.end.x, sleeve.get_center().y)
			HudArt.disc(ci, at, high * 0.38, UiKit.INK)
			HudArt.disc(ci, at, high * 0.27, SLEEVE)
			HudArt.disc(ci, at + Vector2(-1.5, -1.8), high * 0.09, Color.WHITE)

func _fill_to(ci: RID, tube: Rect2, part: float, tint: Color) -> void:
	tube.size.x = maxf(tube.size.x * part, high * 0.7)
	HudArt.fill(ci, HudArt.rounded(tube, high), tint)

func _burst() -> void:
	if high <= 14.0 or not is_visible_in_tree(): return
	if _shards == null:
		_shards = Shards.new()
		_shards.box = _glass()
		add_child(_shards)
	_shards.go()

## The glass flies off in pieces.
class Shards extends Control:
	var box: Rect2
	var _age := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func go() -> void:
		_age = 0.0
		visible = true
		set_process(true)

	func _process(delta: float) -> void:
		_age += delta / LifeBar.BURST
		queue_redraw()
		if _age >= 1.0:
			visible = false
			set_process(false)

	func _draw() -> void:
		var ci := get_canvas_item()
		HudArt.begin(ci)
		for i in 11:
			var side := 1.0 if i % 2 else -1.0
			var at := box.position + Vector2(box.size.x * (i + 0.5) / 11.0, box.size.y * 0.5)
			at += Vector2(side * 9.0 + (i - 5) * 1.6, -26.0 - 9.0 * (i % 3)) * _age + Vector2(0, 44.0 * _age * _age)
			var big := box.size.y * (0.75 + 0.2 * (i % 3)) * (1.0 - _age * _age)
			var piece := HudArt.moved(PackedVector2Array([Vector2(-0.8, 0.45), Vector2(0.1, -0.7), Vector2(0.9, 0.3)]), at, big, side * _age * 4.0 + i)
			HudArt.fill(ci, HudArt.grown(piece, 2.0), Color(UiKit.INK, 1.0 - _age))
			HudArt.fill(ci, piece, Color(LifeBar.GLASS, 1.0 - _age * 0.7))
		HudArt.end()
