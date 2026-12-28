class_name LobbyGadgetShow
extends Control
## A little puppet stage that plays one gadget over and over. Drawn, so a page of them costs next to nothing.

const LONG := {"whirl": 2.6, "leap": 2.6, "bomb": 2.8, "music_box": 3.2, "overwind": 3.0, "bubble": 3.2, "turret": 3.0, "spring_wall": 2.8, "oil_post": 3.2}
const PACE := 1.0 / 30.0

var id := ""
var resting := false:         ## locked: it stands still
	set(value): resting = value; queue_redraw()
var _time := 0.0
var _drawn := 0.0
var _floor := 0.0
var _unit := 20.0             # half as tall as a toy
var _color: Color

func _init(gadget: String) -> void:
	id = gadget
	_color = Color(GameData.abilities()[id].color)
	_time = hash(id) % 100 * 0.01      # so they don't all jump at once
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if resting or not is_visible_in_tree():
		return
	_time += delta
	if _time - _drawn >= PACE:
		_drawn = _time
		queue_redraw()

func _draw() -> void:
	_floor = size.y - 12.0
	_unit = minf(size.y * 0.2, size.x * 0.078)      # on a tall card everybody still fits side by side
	draw_style_box(_box(_color.lerp(Color("4a3a68"), 0.62)), Rect2(Vector2.ZERO, size))
	for i in 5:      # paper hills
		draw_circle(Vector2(size.x * (0.1 + i * 0.22), _floor + size.y * 0.34), size.y * (0.46 + 0.08 * (i % 2)), Color(_color, 0.16), true, -1, true)
	draw_rect(Rect2(3, _floor, size.x - 6, size.y - _floor - 3), _color.lerp(Color("4a3a68"), 0.35))
	draw_line(Vector2(3, _floor), Vector2(size.x - 3, _floor), UiKit.INK, 3.0)
	var t := 0.75 if resting else fposmod(_time, LONG[id])
	call("_play_" + id, t)
	draw_style_box(_frame(), Rect2(Vector2.ZERO, size))

func _box(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(10)
	return s

func _frame() -> StyleBoxFlat:
	var s := _box(Color.TRANSPARENT)
	s.draw_center = false
	s.border_color = UiKit.INK
	s.set_border_width_all(3)
	return s

# --- Actors ---------------------------------------------------------------------------

## Feet at (x, height above the floor).
func _toy(x: float, up := 0.0, turn := 0.0, stretch := Vector2.ONE, facing := 1.0) -> void:
	_shadow(x, up)
	LobbySketch.put(self, "mini_toy", Vector2(x, _floor - up - _unit * stretch.y), _unit * 1.05, turn, stretch * Vector2(facing, 1.0))

func _foe(x: float, up := 0.0, turn := 0.0, hurt := 0.0) -> void:
	_shadow(x, up)
	LobbySketch.put(self, "mini_foe", Vector2(x, _floor - up - _unit * 0.72), _unit * 0.78, turn, Vector2(1.0 + hurt * 0.25, 1.0 - hurt * 0.25), Color.WHITE.lerp(Color("ff9a8a"), hurt))

func _shadow(x: float, up: float) -> void:
	draw_set_transform(Vector2(x, _floor + 2.0), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, _unit * clampf(0.85 - up * 0.006, 0.35, 0.85), Color(UiKit.INK, 0.35))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _ring(at: Vector2, r: float, color: Color, wide := 5.0, flat := 0.4) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, flat))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, color, wide, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _boom(at: Vector2, part: float) -> void:
	if part < 0.0 or part > 1.0:
		return
	var r := _unit * (0.8 + 2.2 * sqrt(part))
	var points := HudArt.wavy(at, r, 9, 0.62, true)
	draw_colored_polygon(points, Color(Color("ff8a3d"), 1.0 - part))
	draw_colored_polygon(HudArt.wavy(at, r * 0.6, 9, 0.62, true), Color(Color("fff0a0"), 1.0 - part))

## Something thrown: how far (0..1..) it is on its way out and how high.
func _knocked(t: float, hit: float, far: float) -> Vector2:
	var s := clampf((t - hit) / 0.5, 0.0, 1.0)
	return Vector2(far * (1.0 - pow(1.0 - s, 2.0)), sin(s * PI) * _unit * 1.3)

## Foes walk back to where they were at the end of the play.
func _back(t: float, long: float) -> float: return smoothstep(long - 0.7, long - 0.05, t)

# --- The plays ------------------------------------------------------------------------

func _play_whirl(t: float) -> void:
	var x := size.x / 2.0
	var spin := clampf((t - 0.5) / 0.9, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		var go := _knocked(t, 0.95, _unit * 2.6) * (1.0 - _back(t, 2.6))
		_foe(x + side * (_unit * 2.3 + go.x), go.y, side * go.y * 0.02, 1.0 if t > 0.75 and t < 1.0 else 0.0)
	var busy := spin > 0.0 and spin < 1.0
	_toy(x, 0.0, 0.0, Vector2(cos(spin * TAU * 3.0), 1.0) if busy else Vector2.ONE)
	if busy:
		for i in 2:
			draw_set_transform(Vector2(x, _floor - _unit * 0.95), 0.0, Vector2(1.0, 0.36))
			var a := spin * TAU * 3.0 + i * PI
			draw_arc(Vector2.ZERO, _unit * 2.3, a, a + 1.9, 18, Color(Color("fff0a0"), sin(spin * PI)), 7.0, true)
			draw_set_transform_matrix(Transform2D.IDENTITY)

func _play_leap(t: float) -> void:
	var from := size.x * 0.2
	var to := size.x * 0.6
	var s := clampf((t - 0.5) / 0.6, 0.0, 1.0)
	var up := sin(s * PI) * size.y * 0.52
	var landed := clampf((t - 1.1) / 0.5, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		var go := _knocked(t, 1.1, _unit * 1.6) * (1.0 - _back(t, 2.6))
		_foe(to + side * (_unit * 1.7 + go.x), go.y, side * go.y * 0.02)
	if landed > 0.0 and landed < 1.0:
		_ring(Vector2(to, _floor), _unit * (0.8 + 3.0 * landed), Color(Color("fff3d9"), 1.0 - landed), 6.0, 0.3)
	var squash := 0.3 * maxf(0.0, 1.0 - absf(t - 0.42) / 0.12) + 0.35 * maxf(0.0, 1.0 - absf(t - 1.16) / 0.14)
	var home := _back(t, 2.6)
	_toy(lerpf(lerpf(from, to, s), from, home), up, s * TAU if s < 1.0 else 0.0, Vector2(1.0 + squash, 1.0 - squash), -1.0 if home > 0.0 and home < 1.0 else 1.0)

func _play_bomb(t: float) -> void:
	var from := size.x * 0.18
	var to := size.x * 0.72
	var s := clampf((t - 0.45) / 0.65, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		var go := _knocked(t, 1.45, _unit * 1.5) * (1.0 - _back(t, 2.8))
		_foe(to + side * (_unit * 1.3 + go.x), go.y, side * go.y * 0.03)
	var throw := maxf(0.0, 1.0 - absf(t - 0.45) / 0.18)
	_toy(from, 0.0, 0.25 * throw)
	if t < 1.45:
		var held := t < 0.45
		var at := Vector2(from + _unit * 0.9, _floor - _unit * 1.4) if held else Vector2(lerpf(from + _unit, to, s), _floor - _unit * 0.62 - sin(s * PI) * size.y * 0.46 - _unit * (1.0 - s))
		LobbySketch.put(self, "bomb", at, _unit * (0.62 + (0.07 * sin(t * 30.0) if s >= 1.0 else 0.0)), s * TAU)
	_boom(Vector2(to, _floor - _unit * 0.7), (t - 1.45) / 0.45)

func _play_music_box(t: float) -> void:
	var x := size.x / 2.0
	var sway := sin(t * TAU / 0.8)
	_ring(Vector2(x, _floor + 1.0), _unit * 3.6, Color(Color("ffd0e6"), 0.55 + 0.25 * sway), 3.0, 0.24)
	for side: float in [-1.0, 1.0]:
		_toy(x + side * _unit * 2.5, maxf(0.0, sway * side) * 4.0, sway * 0.1, Vector2.ONE, -side)
	LobbySketch.put(self, "music_box", Vector2(x, _floor - _unit * 0.75), _unit * 0.95, sway * 0.04)
	for i in 4:
		var s := fposmod(t / 1.6 + i * 0.25, 1.0)
		var side := -1.0 if i % 2 else 1.0
		var at := Vector2(x + side * _unit * (0.5 + 2.0 * s), _floor - _unit * (1.6 + 1.7 * sin(s * PI * 0.62)))
		LobbySketch.put(self, "mini_heart" if i > 1 else "mini_note", at, _unit * 0.36 * minf(1.0, 4.0 * (1.0 - s)))

func _play_overwind(t: float) -> void:
	var x := size.x * 0.36
	var on := t > 0.6
	var beat := fposmod(t, 0.2 if on else 0.6) / (0.2 if on else 0.6)
	var lunge := maxf(0.0, 1.0 - beat * 2.0)
	if on:
		_ring(Vector2(x, _floor), _unit * (1.2 + 0.2 * sin(t * 14.0)), Color(Color("a8deff"), 0.8), 4.0, 0.3)
		for i in 3:
			var far := fposmod(t * 3.0 + i * 0.33, 1.0)
			draw_line(Vector2(x - _unit * (1.2 + far), _floor - _unit * (0.5 + i * 0.6)), Vector2(x - _unit * (1.8 + far), _floor - _unit * (0.5 + i * 0.6)), Color(Color.WHITE, 1.0 - far), 3.0, true)
	_foe(x + _unit * 2.4 + lunge * 3.0, 0.0, lunge * 0.12, lunge)
	_toy(x + lunge * _unit * 0.35, 0.0, lunge * 0.14, Vector2.ONE, 1.0)
	if lunge > 0.0:
		draw_arc(Vector2(x + _unit * 0.7, _floor - _unit), _unit * 1.25, -0.9, -0.9 + 1.8 * (1.0 - lunge) + 0.3, 14, Color(Color("fff0a0"), lunge), 6.0, true)
	LobbySketch.put(self, "mini_key", Vector2(x, _floor - _unit * 3.0), _unit * 0.6, 0.0, Vector2(cos(t * (16.0 if on else 3.0)), 1.0))

func _play_bubble(t: float) -> void:
	var x := size.x * 0.36
	var grow := minf(smoothstep(0.3, 0.7, t), 1.0 - smoothstep(2.9, 3.1, t))
	for side: float in [-0.75, 0.75]:
		_toy(x + side * _unit, 0.0, 0.0, Vector2.ONE)
	var at := Vector2(x, _floor - _unit * 0.95)
	var wobble := 1.0 + 0.03 * sin(t * 9.0)
	if grow > 0.0:
		var r := _unit * 2.15 * grow
		draw_set_transform(at, 0.0, Vector2(wobble, 2.0 - wobble))
		draw_circle(Vector2.ZERO, r, Color(Color("bdf6ef"), 0.3), true, -1, true)
		draw_arc(Vector2.ZERO, r, 0, TAU, 44, Color("dffdf8"), 4.0, true)
		draw_arc(Vector2.ZERO, r * 0.8, PI * 1.1, PI * 1.45, 12, Color.WHITE, 5.0, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 3:
		var s := (t - 0.8 - i * 0.62) / 0.75
		if s <= 0.0 or s >= 1.0:
			continue
		var hit := at + Vector2.from_angle(-0.5 + i * 0.3) * _unit * 2.3
		var start := Vector2(size.x + 10.0, hit.y - _unit * 0.4)
		var spot := start.lerp(hit, s / 0.55) if s < 0.55 else hit.lerp(hit + Vector2(_unit * 2.6, -_unit * 2.2), (s - 0.55) / 0.45)
		LobbySketch.put(self, "mini_spark", spot, _unit * 0.4, t * 6.0, Vector2.ONE, Color(1, 1, 1, 1.0 if s < 0.55 else (1.0 - s) / 0.45))

## Something put down in front of a toy: it drops, squashes and stands. 0..1 while it is there.
func _stands(t: float, long: float) -> Vector2:
	var s := clampf((t - 0.35) / 0.2, 0.0, 1.0)
	var end := smoothstep(long - 0.35, long - 0.1, t)
	var squash := 0.25 * maxf(0.0, 1.0 - absf(t - 0.58) / 0.12)
	return Vector2(1.0 + squash, (1.0 - squash) * (1.0 - end)) * float(s > 0.0)

func _play_turret(t: float) -> void:
	var x := size.x * 0.44
	_toy(size.x * 0.17, 0.0, 0.2 * maxf(0.0, 1.0 - absf(t - 0.35) / 0.2))
	var shots := (t - 0.8) / 0.5
	var into := fposmod(shots, 1.0)
	var busy := shots >= 0.0 and shots < 4.0
	_foe(size.x * 0.84, 0.0, 0.0, 1.0 if shots >= 0.7 and shots < 4.4 and fposmod(shots - 0.7, 1.0) < 0.25 else 0.0)
	var stands := _stands(t, 3.0)
	if stands.x > 0.0:
		var jolt := maxf(0.0, 1.0 - into * 4.0) if busy else 0.0
		LobbySketch.put(self, "mini_turret", Vector2(x - jolt * 4.0, _floor - _unit * 0.95 * stands.y - (1.0 - clampf((t - 0.35) / 0.2, 0.0, 1.0)) * _unit * 2.0), _unit * 1.05, 0.0, stands)
	if busy and into < 0.7:
		LobbySketch.put(self, "mini_cork", Vector2(lerpf(x + _unit, size.x * 0.82, into / 0.7), _floor - _unit * 0.95), _unit * 0.3, 0.0)

func _play_spring_wall(t: float) -> void:
	var x := size.x * 0.48
	_toy(size.x * 0.2)
	# A foe runs into it twice.
	var run := fposmod(t - 0.5, 1.0)
	var hits := t > 0.5 and t < 2.5
	var far := size.x * 0.86
	var touch := x + _unit * 1.5
	var foe_x := far
	var up := 0.0
	if hits:
		foe_x = lerpf(far, touch, run / 0.5) if run < 0.5 else lerpf(touch, far, (run - 0.5) / 0.5)
		up = sin(clampf((run - 0.5) / 0.5, 0.0, 1.0) * PI) * _unit * 1.4
	_foe(foe_x, up, up * 0.02, 1.0 if hits and run > 0.48 and run < 0.62 else 0.0)
	var stands := _stands(t, 2.8)
	var bounce := maxf(0.0, 1.0 - absf(run - 0.54) / 0.14) if hits else 0.0
	if stands.x > 0.0:
		LobbySketch.put(self, "mini_wall", Vector2(x, _floor - _unit * 1.1 * stands.y), _unit * 1.15, 0.0, stands * Vector2(1.0 + bounce * 0.4, 1.0))

func _play_oil_post(t: float) -> void:
	var x := size.x * 0.5
	_ring(Vector2(x, _floor + 1.0), _unit * 3.6, Color(Color("8fdcf0"), 0.6), 3.0, 0.24)
	var stands := _stands(t, 3.2)
	var fill := clampf((t - 0.8) / 2.0, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		var at := x + side * _unit * 2.5
		_toy(at, 0.0, 0.0, Vector2.ONE, -side)
		var bar := Rect2(at - _unit * 0.9, _floor - _unit * 2.75, _unit * 1.8, 7.0)      # their shields fill up
		draw_rect(bar.grow(2.0), UiKit.INK)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * (0.15 + 0.85 * fill), bar.size.y)), Color("8fdcf0"))
		var s := fposmod(t / 0.8, 1.0)
		if t > 0.8 and t < 2.8:
			LobbySketch.put(self, "mini_drop", Vector2(lerpf(x, at, s), _floor - _unit * (1.8 + 1.2 * sin(s * PI))), _unit * 0.26)
	if stands.x > 0.0:
		LobbySketch.put(self, "mini_post", Vector2(x, _floor - _unit * 1.15 * stands.y), _unit * 1.2, 0.0, stands)
