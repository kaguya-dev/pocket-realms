class_name BossCarpet
extends Node3D
## A flying carpet that whizzes along a full lane, starting here and running toward +Z.
## Only a picture; the host decides who gets hurt.

const TIME := 0.45

var _length := 1.0

func _init(length: float) -> void:
	_length = length

## Wavy, with a border, a diamond and fringes.
static func _weave() -> Mesh:
	var kit := HauntedKit.new()
	var red := Color("d8436a")
	for flip: float in [0.0, 1.0]:
		kit.sheet(func(u: float, v: float) -> Vector3:
			var x := (1.0 - u if flip > 0.0 else u) - 0.5
			return Vector3(-x * 2.3, sin(v * 9.0) * 0.16 - flip * 0.08, (v - 0.5) * 3.6),
			func(u: float, v: float) -> Color:
				var edge := minf(minf(u, 1.0 - u) * 2.3, minf(v, 1.0 - v) * 3.6)
				if edge < 0.28:
					return DesertKit.SUN
				return DesertKit.TEAL if absf(u - 0.5) * 2.3 + absf(v - 0.5) * 2.2 < 0.75 else red, 14, 22)
	for end: float in [-1.0, 1.0]:
		for i in 8:
			kit.tube(0.05, 0.02, 0.4, DesertKit.CREAM, Vector3((i - 3.5) * 0.3, sin((end * 0.5 + 0.5) * 9.0) * 0.16 - 0.04, end * 1.95), Vector3(PI / 2, 0, 0))
	return kit.mesh()

func _ready() -> void:
	var rug := HauntedKit.put(self, HauntedKit.once("boss_carpet", _weave), BossBits.clay(0.05))
	rug.position = Vector3(0, 0.9, 0)
	var tw := create_tween()
	tw.tween_property(rug, "position:z", _length, TIME)
	tw.tween_property(rug, "position", Vector3(0, 6.0, _length + 5.0), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(rug, "scale", Vector3.ONE * 0.05, 0.3)
	tw.tween_callback(queue_free)

func clear() -> void:
	queue_free()
