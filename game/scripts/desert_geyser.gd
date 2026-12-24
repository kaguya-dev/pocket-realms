class_name DesertGeyser
extends Node3D
## One sand geyser: first the floor bubbles, then a column of sand shoots up. Only a picture; the
## twist decides who is standing on it.

const SPOUT := 0.9               ## seconds the column stands

var _wait := 2.4
var _age := 0.0
var _heap: MeshInstance3D
var _grains: Array[MeshInstance3D] = []
var _column: MeshInstance3D
var _blown := false

func _init(wait: float) -> void:
	_wait = wait

func _ready() -> void:
	_heap = HauntedKit.put(self, DesertKit.mound(), DesertKit.clay())
	_heap.scale = Vector3.ONE * 0.1
	for i in 5:
		_grains.append(HauntedKit.put(self, HauntedKit.once("d_grain", func(): return HauntedKit.new().ball(0.17, DesertKit.SAND.lightened(0.15)).mesh()), DesertKit.clay(0.03), Vector3.ZERO, false))
	_column = HauntedKit.put(self, HauntedKit.once("d_spout", _build), DesertKit.clay(0.06))
	_column.visible = false

func _process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / _wait, 0.0, 1.0)
	if not _blown:
		# Bubbles faster and faster, so ears and eyes both know when it comes.
		var beat := sin(_age * lerpf(9.0, 26.0, t)) * 0.08
		_heap.scale = Vector3(0.5 + t * 0.55 + beat, 0.4 + t * 1.0 - beat, 0.5 + t * 0.55 + beat)
		for i in _grains.size():
			var hop := fmod(_age * (1.3 + t) + i * 0.37, 1.0)
			var way := Vector3.RIGHT.rotated(Vector3.UP, i * 1.9 + floorf(_age * 1.3 + i * 0.37))
			_grains[i].position = way * hop * 0.95 + Vector3.UP * (0.3 + sin(hop * PI) * (0.5 + t * 0.9))
			_grains[i].scale = Vector3.ONE * maxf(1.0 - hop * 0.6, 0.05)
	else:
		_column.rotation.y += delta * 9.0

## Everybody hears from the host when it blows, so this always fits what happens.
func blow() -> void:
	if _blown:
		return
	_blown = true
	for grain in _grains:
		grain.visible = false
	_column.visible = true
	_column.scale = Vector3(0.7, 0.05, 0.7)
	var tw := create_tween()
	tw.tween_property(_column, "scale", Vector3(1.0, 1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_heap, "scale", Vector3(1.7, 0.7, 1.7), 0.16)
	tw.tween_interval(SPOUT - 0.35)
	# It sinks back into the hole. Pressed flat, only its outlines would be left.
	tw.tween_property(_column, "position:y", -3.4, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_heap, "position:y", -0.6, 0.45)
	tw.tween_callback(queue_free)

## A twisted jet that falls apart at the top: five streams of lumps bend over and drop.
static func _build() -> Mesh:
	var kit := HauntedKit.new()
	for i in 6:
		kit.ball(0.5 - 0.055 * i, DesertKit.SAND if i % 2 else DesertKit.PACKED, Vector3(sin(i * 1.7) * 0.1, i * 0.42, cos(i * 1.7) * 0.1), Vector3(1, 1.05, 1))
	for i in 5:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 5.0)
		var high := 0.75 + 0.3 * (i % 2)
		for k in 7:         # close together, so they read as one stream; only the last ones come loose
			var out := 0.1 + k * 0.16 + maxf(k - 4, 0.0) * 0.1
			kit.ball(0.33 - k * 0.036, DesertKit.SAND.lightened(0.045 * k), way * out + Vector3.UP * (2.2 + high * (1.0 - pow(out - 0.6, 2.0) * 2.6)))
	return kit.mesh()
