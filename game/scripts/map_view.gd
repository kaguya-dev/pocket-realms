class_name MapView
extends RefCounted
## Where the eye is over the map. Only numbers: how close, how far it was dragged, and what that means for the
## camera of the lobby. Every PC has its own; nothing of it travels.

const NEAR := 7.4              ## how many metres fit into the height of the picture, closest
const HEIGHT := 24.0           ## what the whole bench needs
const LEFT := 7.4              ## and how far it reaches beyond the outermost globes
const RIGHT := 6.0
const USUAL := 0.42
const STEP := 0.1              ## of one notch of the wheel
const HOLD := 0.75             ## a held key or trigger goes this far in a second
const TAN := 0.2679            ## of half the opening of the lens (LobbyCamera.FOV)
const ANGLES := [26.0, 40.0, 35.0]      ## degrees down: close, in between, everything

static var last_wide := USUAL      ## kept while the game runs, so a mission doesn't reset it

var roads: MapRoads
var wide := USUAL              ## 0 = at one globe, 1 = the whole bench
var pan := Vector3.ZERO        ## how far it was dragged from what it follows
var screen := Vector2(1280, 720)
var card := 0.0                ## how much of the width, from the right, is covered
var top := 0.0                 ## and of the height, from above, in pixels
var low := 0.0                 ## and from below: the ribbon in the corner
var follow := Vector3.ZERO

func _init(the_roads: MapRoads) -> void: roads = the_roads

func free_part() -> float: return clampf(1.0 - card / screen.x, 0.2, 1.0)

## Metres that fit into the height at the middle of the picture.
func height(at := wide) -> float:
	return NEAR * pow(whole() / NEAR, at)

func whole() -> float:
	var box := MapLand.span(roads)
	return maxf(HEIGHT * screen.y / maxf(screen.y - top - low * 0.4, 1.0), (box.size.x + LEFT + RIGHT) / (screen.x / screen.y * free_part()))

func _angle() -> float:
	var a := lerpf(ANGLES[0], ANGLES[1], smoothstep(0.0, 0.42, wide))
	return deg_to_rad(lerpf(a, ANGLES[2], smoothstep(0.5, 1.0, wide)))

func _all() -> float: return smoothstep(0.62, 1.0, wide)

## What the picture is centred on.
func focus() -> Vector3:
	var box := MapLand.span(roads).grow(3.0)
	var at := follow + pan
	at.x = clampf(at.x, box.position.x, box.end.x)
	at.z = clampf(at.z, box.position.y, box.end.y)
	pan = (at - follow) * Vector3(1, 0, 1)
	# Close to a globe it looks at the middle of the glass; further away at the ground in between.
	# How high the places around are, the nearest counting most, so nothing jumps on the way from one to the next.
	var high := 0.0
	var sum := 0.0
	for id in roads.stops:
		var stop: Vector3 = roads.stops[id].at
		var share := 1.0 / pow(Vector2(stop.x - at.x, stop.z - at.z).length_squared() + 1.5, 2.0)
		high += stop.y * share
		sum += share
	at.y = high / sum + lerpf(1.6, 1.0, smoothstep(0.0, 0.4, wide))
	box = MapLand.span(roads)
	var middle := Vector3(box.get_center().x + (RIGHT - LEFT) / 2.0, 1.75, box.get_center().y)
	return at.lerp(middle, _all())

## For LobbyCamera.view(), around `place`.
func camera(place: Vector3) -> Dictionary:
	var a := _angle()
	var tall := height()
	var away := tall / 2.0 / TAN
	var up := Vector3.UP * (top / 2.0 - low * lerpf(0.5, 0.2, _all())) / screen.y * tall
	return {"focus": place + focus() + up, "height": tall * cos(a), "lift": away * sin(a), "free": 1.0 - (1.0 - free_part()) / cos(a), "sharp": away * (1.0 - cos(a)) + lerpf(8.0, 34.0, _all())}

## The spot of the bench under a point of the screen, for where the camera is going.
func ground(point: Vector2) -> Vector3:
	var a := _angle()
	var look := camera(Vector3.ZERO)
	var aspect := screen.x / screen.y
	var eye: Vector3 = look.focus + Vector3((1.0 - look.free) * look.height / 2.0 * aspect, look.lift, look.height / 2.0 / TAN)
	var x := (point.x / screen.x * 2.0 - 1.0) * aspect * TAN
	var y := -(point.y / screen.y * 2.0 - 1.0) * TAN
	var way := Vector3(x, y * cos(a) - sin(a), -y * sin(a) - cos(a))
	if way.y > -0.05:
		return look.focus
	var level := 1.0
	return eye + way * ((level - eye.y) / way.y)

## Closer (below 0) or further. `at`: the point of the screen that should stay where it is.
func zoom(by: float, at := Vector2.INF) -> void:
	var before := ground(at) if at != Vector2.INF else Vector3.ZERO
	wide = clampf(wide + by, 0.0, 1.0)
	last_wide = wide
	if at != Vector2.INF:
		hold(at, before)

## Moves the eye until this spot of the bench is under that point of the screen.
func hold(at: Vector2, spot: Vector3) -> void:
	for i in 8:      # the further out, the less dragging does
		pan += (spot - ground(at)) * Vector3(1, 0, 1) / maxf(1.0 - _all(), 0.2)
		focus()

## Two fingers moved apart by this factor.
func pinch(factor: float, at: Vector2) -> void:
	zoom(-log(clampf(factor, 0.5, 2.0)) / log(whole() / NEAR), at)

func drag(from: Vector2, to: Vector2) -> void:
	pan += (ground(from) - ground(to)) * Vector3(1, 0, 1)
	focus()
