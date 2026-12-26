class_name BotHands
extends RefCounted
## What a person does with keys and a mouse, a bot's brain does with these. Player reads them where it would
## read the controls of its own person. The brain thinks a few times a second; in between the hands only keep
## the feet off the edge.

var way := Vector3.ZERO        ## where to walk, in the world, up to 1 long
var hold := false              ## the attack button is held
var _pressed := {}
var _safe := Vector3.ZERO
var _asked := Vector3.INF
var _frame := 0

func press(what: StringName) -> void: _pressed[what] = true

func take(what: StringName) -> bool: return _pressed.erase(what)

func rest() -> void:
	way = Vector3.ZERO
	hold = false
	_pressed.clear()

## The way to walk now: where it leads over the edge, along the edge instead.
func walk(me: Player) -> Vector3:
	_frame += 1
	if way == Vector3.ZERO or not me.is_on_floor():
		return way
	if _frame % 3 != 0 and _asked == way:
		return _safe
	_asked = way
	_safe = Vector3.ZERO
	var at := me.global_position
	if _pressed.has(&"roll") and not _is_ground(me, at + way.normalized() * 4.6):      # a roll goes further than a step
		_pressed.erase(&"roll")
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var dir := way.rotated(Vector3.UP, turn)
		if _is_ground(me, at + dir.normalized() * 0.95):
			_safe = dir
			break
	return _safe

static func _is_ground(me: Player, pos: Vector3) -> bool: return me._ground_at(pos)
