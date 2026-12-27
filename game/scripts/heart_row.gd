class_name HeartRow
extends Control
## Health as hearts. Each is worth 20 and drains from right to left. Many hearts shrink a
## little, then wrap onto more rows. The own shield is the strip below them, shields from tricks are soap
## bubbles around the hearts.

const PER_HEART := 20.0
const SPACING := 1.12
var value := 100.0
var max_value := 100.0:
	set(v):
		if v != max_value:
			max_value = maxf(v, 1.0)
			_layout()
var shield := 0.0:
	set(v):
		if v != shield:
			shield = v
			queue_redraw()
var own := 0.0:               ## the own shield
	set(v):
		if absf(v - own) > 0.2 or v != own and (v <= 0.0 or v >= own_max):
			own = v
			queue_redraw()
var own_max := 0.0:
	set(v):
		if v != own_max:
			own_max = v
			_layout()
var coming := false:          ## it is growing back
	set(v):
		if v != coming:
			coming = v
			queue_redraw()
var heart := 34.0
var max_width := 0.0
var _count := 5
var _columns := 5
var _size := 34.0
var _shown := 100.0
var _pulse := 0.0
static var _shape := HudArt.heart()

func _init(heart_size := 34.0, widest := 0.0) -> void:
	heart = heart_size
	max_width = widest if widest > 0.0 else heart * SPACING * 8.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout()

func _layout() -> void:
	_count = ceili(max_value / PER_HEART - 0.01)
	var rows := 0
	while true:
		rows += 1
		_columns = ceili(_count / float(rows))
		_size = minf(heart if rows == 1 else heart * 0.82, max_width / (_columns * SPACING))
		if _size >= heart * 0.7 or rows == 4:
			break
	custom_minimum_size = Vector2(_columns * SPACING, rows * 1.08 + 0.1) * _size + Vector2(0, _strip() if own_max > 0.0 else 0.0)
	queue_redraw()

func _process(delta: float) -> void:
	if value < _shown - 1.0 and _pulse <= 0.0:
		_pulse = 1.0
	# Drawing hearts takes a while, so only while something moves.
	if _pulse > 0.0 or _shown != value or _is_low():
		queue_redraw()
	_pulse = move_toward(_pulse, 0.0, delta * 2.5)
	_shown = move_toward(_shown, value, delta * maxf(60.0, max_value * 0.6))

func _strip() -> float: return heart * 0.34

func _is_low() -> bool: return _shown <= max_value * 0.3 and _shown > 0.0

func _draw() -> void:
	var ci := get_canvas_item()
	var low := _is_low()
	HudArt.begin(ci)
	for i in _count:
		# The last heart may be a small one.
		var worth := minf(PER_HEART, max_value - i * PER_HEART)
		var filled := clampf((_shown - i * PER_HEART) / worth, 0.0, 1.0)
		var center := Vector2((i % _columns + 0.5) * SPACING, floorf(i / float(_columns)) * 1.08 + 0.56) * _size
		center.y += sin(_pulse * 18.0 + i) * _pulse * _size * 0.15
		var s := _size * lerpf(0.72, 1.0, worth / PER_HEART) * (1.0 + _pulse * 0.15 + (sin(Time.get_ticks_msec() * 0.012) * 0.06 if low and filled > 0.0 else 0.0))
		HudArt.fill(ci, HudArt.moved(_shape, center + Vector2(0, s * 0.05), s * 1.24), UiKit.INK)
		HudArt.fill(ci, HudArt.moved(_shape, center, s * 0.94), Color("8a5a78"))
		if filled > 0.02:
			var body := HudArt.moved(_shape, center, s * 0.94)
			if filled < 0.99:
				var cut := PackedVector2Array([Vector2(-1, -1), Vector2(filled - 0.5, -1), Vector2(filled - 0.5, 1), Vector2(-1, 1)])
				HudArt.fill_inside(ci, body, HudArt.moved(cut, center, s), HudArt.RED)
			else:
				HudArt.fill(ci, body, HudArt.RED)
		if filled > 0.3:
			HudArt.disc(ci, center + Vector2(-0.22, -0.17) * s, s * 0.09, Color("ffd3d0"))
		if shield > i * PER_HEART + 1.0:
			_bubble(ci, center, s * 0.62)
	if own_max > 0.0:
		_draw_own(ci)
	HudArt.end()

## A strip as long as the hearts: empty when it broke, with a bright rim while it grows back.
func _draw_own(ci: RID) -> void:
	var high := _strip() * 0.72
	var box := Rect2(_size * 0.06, custom_minimum_size.y - high - 1.0, custom_minimum_size.x - _size * 0.12, high)
	HudArt.fill(ci, HudArt.rounded(box.grow(high * 0.2), high * 0.7), Color("eafcff") if coming else UiKit.INK)
	HudArt.fill(ci, HudArt.rounded(box, high * 0.5), Color("3f4a78"))
	var part := clampf(own / own_max, 0.0, 1.0)
	if part > 0.01:
		box.size.x = maxf(box.size.x * part, high)
		HudArt.fill(ci, HudArt.rounded(box, high * 0.5), Color("5cc8f2"))
		box = Rect2(box.position + Vector2(high * 0.4, high * 0.18), Vector2(maxf(box.size.x - high * 0.8, 1.0), high * 0.22))
		HudArt.fill(ci, HudArt.rounded(box, high * 0.1), Color("d6f6ff"))

func _bubble(ci: RID, at: Vector2, r: float) -> void:
	HudArt.disc(ci, at, r, Color("9fe8e0", 0.42))
	_ring(ci, at, r, UiKit.INK, r * 0.26, 0.0, TAU)
	_ring(ci, at, r, Color("c8fff6"), r * 0.14, 0.0, TAU)
	_ring(ci, at, r * 0.7, Color.WHITE, r * 0.16, PI * 1.05, PI * 1.45)

func _ring(ci: RID, at: Vector2, r: float, color: Color, width: float, from: float, to: float) -> void:
	HudArt.fill(ci, HudArt.arc(at, r, width, from, to), color)
