class_name GlobeIris
extends CanvasLayer
## The way into a mission: a snow globe on its stand waits while things load, the little world appears
## in the glass, and then you fall through it. Everywhere else the plain Iris does.

const REVEAL := 0.55           ## seconds the island is seen in the glass
const DIVE := 1.25             ## and until the glass has passed
const SMALL := 0.30            ## radius of the globe, as a share of the screen's height
const DARK := Color("2a1838")
const WOOD := [Color("8a4b2f"), Color("b9713f"), Color("e8b06c")]

var _world: Node
var _tint: Color
var _name := ""
var _on := Control.new()
var _sign: Label
var _clock := 0.0
var _opening := -1.0           ## seconds since it began to open, or -1
var _pace := 1.0
var _flakes: Array = []        ## [angle, distance 0..1, size, speed]
var _dived := false

## `first` is what to wait for behind the glass.
static func open_on(world: Node, first: Callable, called: String) -> void:
	var layer := GlobeIris.new(world, called)
	world.add_child(layer)
	world.hud.root.modulate.a = 0.0
	await first.call()
	if is_instance_valid(layer):
		layer.open()

func _init(world: Node, called: String) -> void:
	_world = world
	_name = called
	layer = 50
	_tint = Color(LobbyMirror.COLORS.get(Net.mission.world, "9fc4c0"))
	if Cinema.wanted() == "off":
		_pace = 2.0
	for i in 44:
		_flakes.append([randf() * TAU, sqrt(randf()), randf_range(0.008, 0.02), randf_range(0.5, 1.2)])
	_on.set_anchors_preset(Control.PRESET_FULL_RECT)
	_on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_on.draw.connect(_draw_on)
	add_child(_on)

func open() -> void:
	_opening = 0.0

func _process(delta: float) -> void:
	delta = minf(delta / Engine.time_scale, 0.034)      # a hitch while loading must not eat the best part
	_clock += delta
	if _opening >= 0.0:
		_opening += delta * _pace
		if _opening > REVEAL * 0.8 and not _dived:
			_dive()
		if _opening > REVEAL + DIVE:
			_on.visible = false
	_on.queue_redraw()

func _dive() -> void:
	_dived = true
	_world.camera.swoop(1.75 / _pace)
	_world.hud.root.create_tween().tween_property(_world.hud.root, "modulate:a", 1.0, 0.5).set_delay(0.85 / _pace)
	_sign = Iris._add_sign(self, _name)
	_sign.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.75 / _pace)
	tw.tween_property(_sign, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.1)
	tw.tween_property(_sign, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)

func _draw_on() -> void:
	var size := _on.size
	var fall := clampf((_opening - REVEAL) / DIVE, 0.0, 1.0)
	var grown := pow(fall, 2.6)
	var c := Vector2(size.x / 2.0, lerpf(size.y * 0.43, size.y * 0.5, minf(fall * 1.5, 1.0)))
	var r := lerpf(size.y * SMALL, size.length() * 0.56, grown)
	# While things load, dusk and falling snow fill the glass.
	var veil := 1.0 - clampf(_opening / (REVEAL * 0.7), 0.0, 1.0)
	if veil > 0.0:
		_on.draw_circle(c, r, Color(_tint.darkened(0.35), veil), true, -1, true)
		for i in 6:      # lighter toward the ground
			_on.draw_circle(c + Vector2(0, r * (0.1 + i * 0.07)), r * (0.88 - i * 0.09), Color(_tint.lightened(0.25), veil * 0.16), true, -1, true)
		_drift(c, r, Color(_tint.lightened(0.78), veil))
	_snow(c, r, fall)
	outside(_on, c, r, DARK)
	for i in 9:      # the light it gives
		_on.draw_arc(c, r * (1.03 + i * 0.07), 0, TAU, 96, Color(_tint, 0.11 * (1.0 - fall) * (1.0 - i / 9.0)), r * 0.072, false)
	foot(_on, c, r, _name, 1.0 - smoothstep(0.35, 0.7, fall))
	glass(_on, c, r, 1.0 - smoothstep(0.55, 1.0, fall))

## Snow lying on the ground of the globe, in two soft hills.
func _drift(c: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 25:
		var x := lerpf(-0.93, 0.93, i / 24.0)
		var top := 0.52 - 0.1 * cos(x * 3.4 + 0.6) - 0.05 * sin(x * 7.0)
		points.append(c + Vector2(x, minf(top, sqrt(1.0 - x * x))) * r)
	for i in 25:
		var x := lerpf(0.93, -0.93, i / 24.0)
		points.append(c + Vector2(x, sqrt(1.0 - x * x) + 0.004) * r)
	HudArt.fill(_on.get_canvas_item(), points, color)

## Swirls while you wait; rushes past as you fall in.
func _snow(c: Vector2, r: float, fall: float) -> void:
	var fade := 1.0 - smoothstep(0.6, 1.0, fall)
	for f in _flakes:
		var angle: float = f[0] + _clock * 0.35 * f[3]
		var far: float = f[1] + fall * fall * f[3] * 1.4
		if fall == 0.0:
			far = 0.94 * (1.0 - absf(fposmod(far + _clock * 0.05 * f[3], 2.0) - 1.0))
		var at := c + Vector2.from_angle(angle) * r * far + Vector2(0, sin(_clock * f[3] + angle) * r * 0.04)
		if at.distance_to(c) < r:
			_on.draw_circle(at, r * f[2], Color(1, 1, 1, 0.9 * fade), true, -1, true)

# --- Drawing a globe. The photo frame uses it, too -----------------------------------------------

static func outside(on: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var wide := 4000.0
	on.draw_arc(c, r + wide / 2.0, 0.0, TAU, 128, color, wide)
	on.draw_arc(c, r, 0.0, TAU, 128, color, 3.0, true)

## The stand under the glass, with the name on its plate.
static func foot(on: CanvasItem, c: Vector2, r: float, words: String, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var ci := on.get_canvas_item()
	var top := c.y + r * 0.88
	var part := func(half_top: float, half_low: float, y: float, high: float, color: Color) -> void:
		var shape := PackedVector2Array([Vector2(c.x - half_top * r, top + y * r), Vector2(c.x + half_top * r, top + y * r), Vector2(c.x + half_low * r, top + (y + high) * r), Vector2(c.x - half_low * r, top + (y + high) * r)])
		HudArt.fill(ci, HudArt.grown(shape, maxf(r * 0.022, 2.0)), Color(UiKit.INK, alpha))
		HudArt.fill(ci, shape, Color(color, alpha))
	part.call(0.70, 0.76, 0.26, 0.10, WOOD[0])
	part.call(0.52, 0.70, 0.04, 0.22, WOOD[1])
	part.call(0.56, 0.56, 0.0, 0.055, UiKit.GOLD)
	if words == "":
		return
	var said := LobbyKit.t(words)
	var px := maxi(int(r * 0.125), 8)
	var font := UiKit.title_font()
	var wide := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var plate := Rect2(c.x - wide / 2.0 - r * 0.07, top + r * 0.075, wide + r * 0.14, r * 0.17)
	HudArt.fill(ci, HudArt.rounded(plate.grow(maxf(r * 0.014, 1.5)), r * 0.05), Color(UiKit.INK, alpha))
	HudArt.fill(ci, HudArt.rounded(plate, r * 0.04), Color("ffe2a8", alpha))
	on.draw_string(font, Vector2(c.x - wide / 2.0, plate.get_center().y + px * 0.36), said, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UiKit.INK, alpha))

## The shine and the thick edge that make a circle a ball of glass.
static func glass(on: CanvasItem, c: Vector2, r: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	for i in 7:      # darker toward the edge
		on.draw_arc(c, r * (0.985 - i * 0.022), 0, TAU, 96, Color(0.75, 0.9, 1.0, 0.13 * alpha * (1.0 - i / 7.0)), r * 0.024, true)
	on.draw_arc(c, r * 0.99, 0, TAU, 128, Color(1, 1, 1, 0.75 * alpha), maxf(r * 0.02, 2.0), true)
	on.draw_arc(c, r * 0.86, PI * 1.12, PI * 1.42, 32, Color(1, 1, 1, 0.8 * alpha), r * 0.055, true)
	on.draw_arc(c, r * 0.86, PI * 1.47, PI * 1.52, 12, Color(1, 1, 1, 0.8 * alpha), r * 0.055, true)
	on.draw_arc(c, r * 0.88, PI * 0.16, PI * 0.34, 24, Color(1, 1, 1, 0.3 * alpha), r * 0.03, true)
