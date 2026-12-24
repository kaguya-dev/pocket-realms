class_name BossPopBook
extends Node3D
## A closed book that drops onto the floor, rattles, and springs open with a paper burst inside, or with
## nothing: then somebody else comes out. Only a picture; the host decides who gets hurt.

var _wait := 1.0
var _empty := false

func _init(wait: float, empty: bool) -> void:
	_wait = maxf(wait, 0.5)
	_empty = empty

func _ready() -> void:
	var clay := BossPaper.clay()
	var shut := HauntedKit.put(self, HauntedKit.once("lb_shut", func(): return BossPaper.book(HauntedKit.new(), Vector3(2.5, 0.62, 3.2), BossPaper.GREEN, Vector3(0, 0.31, 0)).box(Vector3(1.3, 0.05, 1.3), BossPaper.BRASS, Vector3(0.1, 0.63, 0), Vector3(0, PI / 4.0, 0)).mesh()), clay, Vector3.UP * 9.0)
	var open := HauntedKit.put(self, HauntedKit.once("lb_open", _spread), clay)
	open.visible = false
	var tw := create_tween()
	tw.tween_property(shut, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var shakes := maxi(int((_wait - 0.4) / 0.12), 1)
	for i in shakes:      # harder and harder
		tw.tween_property(shut, "rotation:z", (0.03 + 0.09 * i / shakes) * (1.0 if i % 2 else -1.0), (_wait - 0.3) / shakes)
	tw.tween_callback(func():
		shut.visible = false
		open.visible = true
		open.scale = Vector3(0.45, 1, 1))
	tw.tween_property(open, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not _empty:
		var burst := HauntedKit.put(self, HauntedKit.once("lb_burst", _burst), clay)
		burst.scale = Vector3.ONE * 0.02
		var pop := create_tween()
		pop.tween_interval(_wait)
		pop.tween_property(burst, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_interval(0.4)
		pop.tween_property(burst, "scale", Vector3(1, 0.02, 1), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.55)
	tw.tween_property(open, "scale", Vector3(0.02, 1, 1), 0.2)
	tw.tween_callback(queue_free)

## Lying open, 5 m from side to side.
static func _spread() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(2.6, 0.12, 3.3), BossPaper.GREEN, Vector3(side * 1.32, 0.08, 0)).box(Vector3(2.42, 0.16, 3.08), BossPaper.PAPER, Vector3(side * 1.24, 0.18, 0), Vector3(0, 0, side * 0.03))
		for i in 5:
			kit.box(Vector3(1.7, 0.02, 0.12), BossPaper.PAGE.darkened(0.12), Vector3(side * 1.25, 0.28, -1.0 + i * 0.5), Vector3(0, 0, side * 0.03))
	return kit.mesh()

## Folded spikes of paper in three colours: a very surprised flower.
static func _burst() -> Mesh:
	var kit := HauntedKit.new()
	for ring in 3:
		for i in 9 - ring * 2:
			var a := TAU * (i + 0.5 * ring) / (9 - ring * 2)
			var lean := 0.95 - ring * 0.36
			var turn := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean)
			var tall := 2.3 + ring * 0.35
			kit.tube(0.42, 0.01, tall, [BossPaper.OCHRE, BossPaper.PAPER, BossPaper.GREEN.lightened(0.15)][ring], turn * Vector3(0, tall * 0.5, 0) + Vector3.UP * 0.2, turn.get_euler(), Vector3(1, 1, 0.16))
	return kit.mesh()

func clear() -> void:
	queue_free()
