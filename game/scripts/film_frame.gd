class_name FilmFrame
extends RefCounted
## Keeps somebody whole inside the free part of a picture. A film says where its camera would like to be;
## this moves it back and sideways, only as far as it must, and looks a little lower or higher when words take
## a part of the screen. Works for any shape of screen.
##   seen = frame.follow(view, parts, free, screen, delta, inside)       [place, what it looks at, field of view]
## The body moves all the time and the camera shouldn't: it glides, and only the very edge is a hard wall.
## `inside`: [middle, metres], where the camera may stand; out there it opens its lens instead of going on.

const AIR := 0.055            ## how much room it wants around the body, as a share of the screen's height
const WALL := 0.022           ## and this much it always gets
const QUICK := 0.16           ## seconds to make room
const SLOW := 1.4             ## and to come closer again
const JOINS := 0.6            ## seconds until the wall is hard for somebody who comes in during a shot
const WIDEST := 58.0
const LOWEST := 0.35          ## the camera stays above the floor
const LEAN := 0.22            ## how far down the lower edge of the picture looks at least, when there are feet to see

var _is := Vector3.ZERO       ## right, up and back from where the film wants it
var _speed := Vector3.ZERO
var _hard := 0.0
var _tilt := 0.0
var _open := 0.0              ## how many degrees wider than the film wants
var _cut := 0                 ## frames that are left of a cut: whoever has just been made isn't in its place at once

## The next picture starts where it should be.
func cut() -> void: _cut = 3
func is_cut() -> bool: return _cut == 3

static func slopes(free: Rect2, screen: Vector2, fov: float, air: float) -> Array:
	var spot := free.grow(-minf(screen.y * air, minf(free.size.x, free.size.y) * 0.2))
	var tall := tan(deg_to_rad(fov) / 2.0)
	var one := 2.0 * tall / screen.y
	return [Vector2((spot.position.x - screen.x / 2.0) * one, (screen.y / 2.0 - spot.end.y) * one), Vector2((spot.end.x - screen.x / 2.0) * one, (screen.y / 2.0 - spot.position.y) * one)]

static func eye_of(view: Array) -> Transform3D:
	var eye := Transform3D(Basis(), view[0])
	return eye.looking_at(view[1]) if view[0].distance_to(view[1]) > 0.01 else eye

## [the least it must go back, a function that puts it in place for any distance further than that]
static func _limits(edge: Array, low: Vector2, high: Vector2, eye: Transform3D) -> Array:
	var least: Vector2 = edge[0]
	var most: Vector2 = edge[1]
	var back := maxf((most.x - least.x) / (high.x - low.x), (most.y - least.y) / (high.y - low.y))
	# The highest it may go is where the feet touch the lower edge; that must be above the floor.
	var lean := eye.basis.z.y - eye.basis.y.y * low.y
	if lean > 0.01:
		back = maxf(back, (LOWEST - eye.origin.y - eye.basis.y.y * least.y) / lean)
	return [back, least, most, low, high]

static func _put(want: Vector3, limit: Array, eye: Transform3D) -> Vector3:
	var back := maxf(want.z, limit[0])
	var least: Vector2 = limit[1] - limit[3] * back
	var most: Vector2 = limit[2] - limit[4] * back
	var y := clampf(want.y, most.y, maxf(least.y, most.y))
	y = clampf(maxf(y, (LOWEST - eye.origin.y - eye.basis.z.y * back) / maxf(eye.basis.y.y, 0.1)), most.y, maxf(least.y, most.y))
	return Vector3(clampf(want.x, most.x, maxf(least.x, most.x)), y, back)

## Right, up and back, for this moment alone.
static func fit(view: Array, parts: Array, free: Rect2, screen: Vector2, air: float, from := Vector3.ZERO) -> Vector3:
	var eye := eye_of(view)
	var slope := slopes(free, screen, view[2], air)
	var edge := FilmBody.edges_of(parts, eye, slope[0], slope[1], view[1])
	return from if edge.is_empty() else _put(from, _limits(edge, slope[0], slope[1], eye), eye)

## The same picture, seen from `move` and with another lens.
static func moved(view: Array, move: Vector3, fov: float) -> Array:
	var way := eye_of(view).basis * move
	return [view[0] + way, view[1] + way, fov]

static func tilted(view: Array, angle: float) -> Array:
	var eye := eye_of(view)
	var far: float = view[0].distance_to(view[1])
	return [view[0], view[0] - eye.basis.rotated(eye.basis.x, angle).z * maxf(far, 0.1), view[2]]

## `view` is [place, what it looks at, field of view], `parts` what FilmBody.now() says.
func follow(view: Array, parts: Array, free: Rect2, screen: Vector2, delta: float, inside := []) -> Array:
	if parts: view = _indoors(view, inside)
	var slope := slopes(free, screen, view[2], AIR)
	var tilt := -atan((slope[0].y + slope[1].y) / 2.0) if parts else 0.0      # the middle of what is free
	_tilt = tilt if _cut > 0 else lerpf(_tilt, tilt, 1.0 - exp(-4.0 * delta))
	view = tilted(view, _tilt)
	view = _look_down(view, parts, slope)
	var open := _lens(view, parts, free, screen, inside)
	_open = open if _cut > 0 else lerpf(_open, open, 1.0 - exp(-(6.0 if open > _open else 1.5) * delta))
	view[2] += _open
	var want := fit(view, parts, free, screen, AIR)
	if _cut > 0:
		_cut -= 1
		if _cut == 2 or want.z >= _is.z:
			_is = want
		_speed = Vector3.ZERO
		_hard = float(not parts.is_empty())
	for axis in 3:
		_glide(axis, want[axis], lerpf(JOINS, QUICK, _hard) if absf(want[axis]) > absf(_is[axis]) else SLOW, delta)
	if parts:
		_hard = minf(_hard + delta / JOINS, 1.0)
		_is = _is.lerp(fit(view, parts, free, screen, WALL, _is), smoothstep(0.0, 1.0, _hard))
	return moved(view, _is, view[2])

## A camera near the floor that looks up only sees the feet from very far away, further with every degree.
static func _look_down(view: Array, parts: Array, slope: Array) -> Array:
	var eye := eye_of(view)
	var edge := FilmBody.edges_of(parts, eye, slope[0], slope[1], view[1])
	if edge.is_empty():
		return view
	var short: float = LOWEST - eye.origin.y - eye.basis.y.y * edge[0].y
	var most: float = asin(clampf(eye.basis.z.y, -1.0, 1.0)) + atan(-slope[0].y)
	return tilted(view, -maxf(asin(LEAN) - most, 0.0) * smoothstep(-0.4, 0.1, short))

## A film may ask for a place among the lamps at the rim: then it starts closer, on the same line.
static func _indoors(view: Array, inside: Array) -> Array:
	if inside.is_empty():
		return view
	var from := Vector2(view[1].x - inside[0].x, view[1].z - inside[0].z)
	var way := Vector2(view[0].x - view[1].x, view[0].z - view[1].z)
	if from.length() >= inside[1] or (from + way).length() <= inside[1]:
		return view
	# Where the line from what it looks at to the camera crosses the circle.
	var a := way.length_squared()
	var b := from.dot(way)
	var k := (-b + sqrt(b * b - a * (from.length_squared() - inside[1] * inside[1]))) / a
	# Gently: high above the lamps there is no need, and what it looks at may itself be at the rim.
	var much := (1.0 - smoothstep(4.0, 9.0, view[0].y)) * (1.0 - smoothstep(inside[1] * 0.6, inside[1], from.length()))
	return [view[1] + (view[0] - view[1]) * lerpf(1.0, k, much), view[1], view[2]]

## How much wider the lens must be for the camera to stay where it may stand.
static func _lens(view: Array, parts: Array, free: Rect2, screen: Vector2, inside: Array) -> float:
	if inside.is_empty() or parts.is_empty():
		return 0.0
	var more := 0.0
	while view[2] + more < WIDEST:
		var lens := [view[0], view[1], view[2] + more]
		var at: Vector3 = moved(lens, fit(lens, parts, free, screen, AIR), lens[2])[0]
		if Vector2(at.x - inside[0].x, at.z - inside[0].z).length() <= inside[1]:
			break
		more += 2.0
	return more

## Without overshooting, and soft at both ends.
func _glide(axis: int, to: float, time: float, delta: float) -> void:
	var pull := 2.0 / time
	var x := pull * delta
	var fade := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var gap := _is[axis] - to
	var push := (_speed[axis] + pull * gap) * delta
	_speed[axis] = (_speed[axis] - pull * push) * fade
	_is[axis] = to + (gap + push) * fade
