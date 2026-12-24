class_name DesertFoe
extends Enemy
## What the toys of Sandbox Desert share: a body built in code that springs out of the sand,
## and moves along marked lanes. `parts` is the look (data: "dress"); its `toy` is the whole body.

var parts: Object
var _speed := 0.0            ## how fast it really moves, on every PC
var _seen := Vector3.INF
var _age := randf() * 9.0

func _build_visual() -> void:
	super()
	parts = load(data.dress).new(visual)
	parts.toy.position.y = -1.6
	var tw := create_tween()
	tw.tween_property(parts.toy, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	super(delta)
	visual.waddle = 0.0          # each toy has a walk of its own
	var here := global_position * Vector3(1, 0, 1)
	if _seen.is_finite() and delta > 0.0:
		_speed = lerpf(_speed, minf(here.distance_to(_seen) / delta, 12.0), 1.0 - exp(-10.0 * delta))
	_seen = here
	_age += delta
	if state != State.DEAD:
		parts.move(_age, _speed, delta, state == State.STAGGER)

## "ghost" off comes at the end of a dash, and whenever something interrupts a move.
func on_show(what: String, d: Array) -> void:
	super(what, d)
	if what == "ghost" and not d[0] and state != State.DEAD:
		parts.rest()

func _show_death() -> void:
	super()
	parts.fall()

## Hurts everyone standing in a "lane" mark. Returns how many.
func _hurt_lane(from: Vector3, yaw: float, length: float, width: float, amount: float, push: float) -> int:
	var hit := 0
	for t in world.host_targets():
		var to: Vector3 = ((t.pos - from) * Vector3(1, 0, 1)).rotated(Vector3.UP, -yaw)
		if absf(to.x) < width / 2.0 + 0.1 and to.z > -0.2 and to.z < length + 0.1 and absf(t.pos.y - from.y) < 2.5:
			world.host_hurt_player(t.id, amount, t.pos - Vector3(sin(yaw), 0, cos(yaw)), push)
			hit += 1
	return hit
