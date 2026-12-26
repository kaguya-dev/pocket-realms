class_name MimicLook
extends FutureToy
## A treasure chest with a lid full of teeth, a long tongue and no legs at all.

const PINK := Color("ff7eb0")
const TOOTH := Color("fff6df")

var _lid := Node3D.new()
var _tongue: MeshInstance3D
var _open := 0.0
var _hold := 0.0               ## a pose has the lid in hand

func _build() -> void:
	if handmade("foe_mimic"):
		var clay: Material = paint.get_meta("handmade")
		FoeLook.part_on(root, "foe_mimic", Vector3.ZERO, Vector3.ZERO, clay)
		_lid.position = Vector3(0, 0.62, -0.42)
		root.add_child(_lid)
		FoeLook.part_on(_lid, "foe_mimic_lid", _lid.position, Vector3.ZERO, clay)
		_tongue = FoeLook.part_on(root, "foe_mimic_tongue", Vector3(0.08, 0.64, 0.30), Vector3(0.08, 0.64, 0.30), clay)
		FoeLook.new_key(visual, "foe_mimic", Vector3(0, 0.523, 0), clay, root)
		return
	piece("box", root, Vector3.ZERO, func(wood: LevelKit, _light: LevelKit):
		EggModels.biter_box(wood)
		for i in 5:
			_tooth(wood, Vector3(-0.44 + i * 0.22, 0.6, 0.36), 1.0)
		for side: float in [-1.0, 1.0]:
			_tooth(wood, Vector3(side * 0.55, 0.6, 0.1), 1.0))
	_lid.position = Vector3(0, 0.62, -0.42)
	root.add_child(_lid)
	piece("lid", _lid, Vector3.ZERO, func(wood: LevelKit, light: LevelKit):
		EggModels.biter_lid(wood)
		for i in 4:
			_tooth(wood, Vector3(-0.33 + i * 0.22, 0.03, 0.8), -1.0)
		for side: float in [-1.0, 1.0]:      # two eyes on top, looking down its nose
			wood.ball(0.17, Vector3(side * 0.26, 0.38, 0.62), TOOTH, 14).ball(0.08, Vector3(side * 0.24, 0.39, 0.77), Color("3b2140"), 10, Vector3(1, 1.2, 0.5))
			wood.at(Vector3(side * 0.27, 0.53, 0.66), Basis(Vector3.BACK, side * 0.35)).box(Vector3(0.32, 0.08, 0.2), Vector3.ZERO, Color("7a3f28"), 0.03).at(Vector3.ZERO)
			light.ball(0.028, Vector3(side * 0.24 + 0.03, 0.44, 0.805), Color.WHITE, 6))
	_tongue = piece("tongue", root, Vector3(0.08, 0.64, 0.3), func(wood: LevelKit, _light: LevelKit):
		wood.at(Vector3(0, -0.02, 0.22), Basis(Vector3.RIGHT, 0.2)).box(Vector3(0.36, 0.07, 0.6), Vector3.ZERO, PINK, 0.03).box(Vector3(0.04, 0.02, 0.5), Vector3(0, 0.04, 0), PINK.darkened(0.2), 0.005)
		wood.at(Vector3.ZERO).ball(0.18, Vector3(0, -0.09, 0.52), PINK, 12, Vector3(1, 0.3, 0.8)))
	visual.key.position = Vector3(0, -0.45, -0.95)

static func _tooth(kit: LevelKit, foot: Vector3, up: float) -> void:
	var tip := foot + Vector3(0, 0.17 * up, 0.02)
	var corners := [foot + Vector3(-0.09, 0, 0.05), foot + Vector3(0.09, 0, 0.05), foot + Vector3(0.09, 0, -0.05), foot + Vector3(-0.09, 0, -0.05)]
	for i in 4:
		kit.tri(corners[i], corners[(i + 1) % 4], tip, TOOTH, (corners[i] + corners[(i + 1) % 4]) / 2.0 - foot)

func move(delta: float, speed: float) -> void:
	_time += delta * (3.0 + speed * 1.7)
	var gait := minf(speed / 3.0, 1.0)
	_hold = maxf(_hold - delta, 0.0)
	if _hold <= 0.0:
		root.position.y = absf(sin(_time)) * 0.42 * gait
		root.rotation.x = sin(_time * 2.0) * 0.1 * gait
		_open = 0.22 + 0.14 * sin(_time * 2.0)
	_lid.rotation.x = -_open
	_tongue.scale.z = 0.7 + _open * 0.6
	_tongue.rotation.y = sin(_time * 1.3) * 0.25

func pose(what: String, seconds: float) -> void:
	_hold = seconds + 0.35
	var tw := root.create_tween()
	if what == "leap":
		tw.tween_property(root, "scale", Vector3(1.15, 0.75, 1.15), 0.22)
		tw.tween_property(root, "scale", Vector3.ONE, 0.1)
		tw.parallel().tween_property(root, "position:y", 1.7, (seconds - 0.22) / 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "position:y", 0.0, (seconds - 0.22) / 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		return
	tw.tween_property(self, "_open", 1.35, seconds * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(root, "position:z", -0.25, seconds * 0.55)
	tw.tween_interval(seconds * 0.32)
	tw.tween_property(self, "_open", 0.0, seconds * 0.13)
	tw.parallel().tween_property(root, "position:z", 0.45, seconds * 0.13)
	tw.tween_property(root, "position:z", 0.0, 0.3)

func fall() -> void:
	_hold = 9.0
	var tw := root.create_tween().set_parallel()
	tw.tween_property(self, "_open", 2.3, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "rotation:x", -0.35, 0.3)
	tw.tween_property(root, "position:y", 0.12, 0.3)
