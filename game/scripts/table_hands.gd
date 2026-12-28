class_name TableHands
extends Node3D
## The two hands of a game clock, lying on the Baron's board. They wait on their marks and jump on with
## every tick. Only a picture; the host asks angles() where they are and decides who gets hurt.

const SHORT := 8.6
const WIDE := 2.3
const STEP := PI / 6.0

var _start := 0.0
var _way := 1.0
var _each := 1.2
var _ticks := 6
var _long := 13.2
var _age := 0.0
var _at := -1
var _hands: Array[MeshInstance3D] = []

## Each tick takes `each` seconds: first the marks fill up, then the hands come down on them.
func _init(start: float, way: float, each: float, ticks := 6, long := 13.2) -> void:
	_start = start
	_way = way
	_each = each
	_ticks = ticks
	_long = long

## Where the long and the short hand come down at this tick.
static func angles(start: float, way: float, tick: int) -> Array:
	return [start + way * STEP * tick, start + PI * 0.75 - way * STEP * 0.5 * tick]

func _ready() -> void:
	for i in 2:
		var hand := HauntedKit.put(self, HauntedKit.once("t_hand", _build), DesertKit.clay(0.05), Vector3.UP * 2.6)
		hand.scale = Vector3(1, 1, _long if i == 0 else SHORT)
		hand.rotation.y = angles(_start, _way, 0)[i]
		_hands.append(hand)
	scale = Vector3.ONE * 0.05
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_age += delta
	var tick := int(_age / _each) - 1
	if tick <= _at:
		return
	_at = tick
	if tick >= _ticks:
		clear()
		return
	var next := angles(_start, _way, tick + 1)
	for i in 2:
		var hand := _hands[i]
		var tw := hand.create_tween()
		tw.tween_property(hand, "position:y", 0.12, 0.05)
		tw.tween_interval(0.12)
		tw.tween_property(hand, "position:y", 2.6 if tick < _ticks - 1 else 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(hand, "rotation:y", next[i], 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func clear() -> void:
	set_process(false)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.03, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

## A hand 1 m long that points to +Z.
static func _build() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.5, 0.2, 0.8), TableKit.NAVY, Vector3(0, 0, 0.42))
	kit.tube(0.95, 0.0, 0.2, TableKit.NAVY, Vector3(0, 0, 0.9), Vector3(PI / 2, 0, 0), Vector3(1, 1, 0.11))
	return kit.box(Vector3(0.16, 0.24, 0.72), TableKit.BRASS, Vector3(0, 0, 0.42)).mesh()
