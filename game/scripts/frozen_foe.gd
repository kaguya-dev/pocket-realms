class_name FrozenFoe
extends Enemy
## What the toys of Frozen Music Box share: they nod to the beat of the melody, and their blows
## land exactly on it.

var parts: Object                ## the look: has `toy`, the node that hops, leans and spins as a whole
var _bar_count := 0

func _build_visual() -> void:
	super()
	parts = load(data.dress).new(visual)
	parts.toy.scale = Vector3.ONE * 0.05
	create_tween().tween_property(parts.toy, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	super(delta)
	var beat := int(FrozenBeat.time(world) / FrozenBeat.BEAT)
	if beat != _bar_count:
		_bar_count = beat
		if state == State.IDLE or state == State.WALK:
			visual.squash(0.22 if beat % 3 == 0 else 0.1)

func on_show(what: String, d: Array) -> void:
	if what == "rest":
		parts.rest()
	else:
		super(what, d)

# --- Host ------------------------------------------------------------------------------------

## A plan that is spoiled halfway leaves nobody lying on its belly.
func _drop_plan() -> void:
	if not _plan.is_empty():
		_tell("rest")
	super()

func _on_beat(least: float, every := 1.0) -> float:
	return FrozenBeat.wait(world, least, every)

## How far one can slide from a spot before the rim or something solid.
func _free_from(from: Vector3, dir: Vector3, most: float) -> float:
	var length := 0.0
	while length < most and _ground_at(from + dir * (length + 0.7)):
		length = minf(length + 0.4, most)
	from.y = global_position.y + 0.8
	var wall := _ray(from, from + dir * (length + body_radius))
	return length if wall.is_empty() else maxf(from.distance_to(wall.position) - body_radius - 0.1, 0.0)

## Hurts everyone standing in a "lane" mark.
func _hurt_lane(from: Vector3, yaw: float, length: float, wide: float, amount: float, push: float) -> void:
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	for t in world.host_targets():
		var at: Vector3 = (t.pos - from) * Vector3(1, 0, 1)
		var along := at.dot(dir)
		if along > -0.2 and along < length + 0.1 and absf(at.cross(dir).y) < wide * 0.5 + 0.1 and absf(t.pos.y - from.y) < 2.0:
			world.host_hurt_player(t.id, amount, t.pos - dir, push)

## Hurts everyone standing in a "fan" mark that opens at `from`. Cold air is magic.
func _hurt_wedge(from: Vector3, yaw: float, radius: float, arc: float, amount: float, push: float) -> void:
	for t in world.host_targets():
		var to: Vector3 = (t.pos - from) * Vector3(1, 0, 1)
		if to.length() < radius + 0.1 and (to.length() < 0.4 or absf(angle_difference(yaw, atan2(to.x, to.z))) < deg_to_rad(arc) / 2.0 + 0.04) and absf(t.pos.y - from.y) < 2.0:
			world.host_hurt_player(t.id, amount, from, push, "magic")
