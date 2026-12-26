class_name Pokes
extends Node
## Small things in a scene that do something when you press them: a toy hops, a spool spins. Only looks, only on
## this PC, and nearly silent. Whoever owns it passes on what no button wanted (hear), and asks for the pointer (at).

const PRESS := 12.0              ## pixels the pointer may move and still mean a press
const FINGER := 30.0             ## a thing is at least this big for a finger
const QUIET := 0.45              ## seconds between two sounds

var cam: Camera3D
var _things: Array = []          ## [{node, high: middle above the node, radius, act}]
var _down := Vector2.INF
var _last_sound := -9.0
var _moving := {}                # node -> Tween

## Something that can be pressed. `act` gets the node.
func add(node: Node3D, high: float, radius: float, act: Callable) -> void:
	_things.append({"node": node, "high": high, "radius": radius, "act": act})

func _all() -> Array: return _things

## What lies under a point of the screen, the nearest first, or {}.
func at(point: Vector2) -> Dictionary:
	var best := {}
	var nearest := INF
	for thing in _all():
		var node: Node3D = thing.node
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var middle: Vector3 = node.global_position + Vector3.UP * thing.high
		if cam.is_position_behind(middle):
			continue
		var on := cam.unproject_position(middle)
		var wide := on.distance_to(cam.unproject_position(middle + cam.global_basis.x * thing.radius))
		var far := cam.global_position.distance_to(middle)
		if on.distance_to(point) < (maxf(wide, FINGER) if InputMode.is_touch() else wide) and far < nearest:
			nearest = far
			best = thing
	return best

## Hears what no button wanted. Returns whether something was pressed.
func hear(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if event.pressed:
		_down = event.position
		return false
	var short: bool = _down.distance_to(event.position) < PRESS
	_down = Vector2.INF
	var thing := at(event.position) if short else {}
	if thing.is_empty():
		return false
	thing.act.call(thing.node)
	return true

func _click(sound := "ui_click", volume := 0.4) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_sound > QUIET:
		_last_sound = now
		Sound.play(sound, null, volume)

## One movement at a time for each thing, so it always ends where it began.
func _move(node: Node3D) -> Tween:
	if _moving.has(node) and _moving[node].is_running():
		return null
	_click()
	_moving[node] = node.create_tween()
	return _moving[node]

func spin(node: Node3D) -> void:
	var tw := _move(node)
	if tw:
		tw.tween_property(node, "rotation:y", node.rotation.y + TAU, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func rattle(node: Node3D) -> void:
	var tw := _move(node)
	if tw:
		for by: float in [0.09, -0.07, 0.045, -0.02, 0.0]:
			tw.tween_property(node, "rotation:z", by, 0.09).set_trans(Tween.TRANS_SINE)

## Tossed like a coin.
func flip(node: Node3D) -> void:
	var tw := _move(node)
	if tw:
		var low := node.position.y
		tw.tween_property(node, "position:y", low + 1.1, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "rotation:x", TAU, 0.52)
		tw.tween_property(node, "position:y", low, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): node.rotation.x = 0.0)

func bounce(node: Node3D) -> void:
	var tw := _move(node)
	if tw:
		tw.tween_property(node, "scale", Vector3(1.12, 0.82, 1.12), 0.1)
		tw.tween_property(node, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
