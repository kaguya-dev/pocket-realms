class_name FrozenRise
extends Node3D
## Things of ice that shoot up through the floor and sink back: the maestro's organ pipes, and the
## crystals of a wedge. Only a picture; the host decides who gets hurt.

var _what := ""
var _spots: Array = []           ## [place, size, turn]
var _wait := 0.0                 ## until they come up
var _stay := 0.4
var _age := 0.0
var _many := MultiMeshInstance3D.new()

func _init(what: String, spots: Array, wait: float, stay: float) -> void:
	_what = what
	_spots = spots
	_wait = wait
	_stay = stay

## A handful of organ pipes on one round mark.
static func pipes(radius: float, wait: float) -> FrozenRise:
	var spots := [[Vector3.ZERO, 1.25, 0.4]]
	for i in 5:
		spots.append([LevelPlan.toward(i * TAU / 5.0 + 0.3) * radius * 0.58, 0.7 + 0.12 * (i * 2 % 5), i * 1.1])
	return FrozenRise.new("pipe", spots, wait, 0.45)

## Crystals all over the wedges of one round.
static func field(yaws: Array, arc: float, reach: float) -> FrozenRise:
	var spots := []
	for yaw: float in yaws:
		for ring in range(1, 7):
			for k in ring:
				var a := yaw + deg_to_rad(arc) * ((k + 0.5) / ring - 0.5) * 0.92
				spots.append([LevelPlan.toward(a) * (reach * (ring - 0.35) / 6.2), 1.15 + 0.5 * absf(sin(ring * 3.7 + k * 1.9)), a + k])
	return FrozenRise.new("crystal", spots, 0.0, 0.3)

func _ready() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = shape(_what)
	multi.instance_count = _spots.size()
	_many.multimesh = multi
	_many.material_override = FrozenKit.scenery_ice() if _what == "crystal" else null
	_many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_many.custom_aabb = AABB(Vector3(-17, -6, -17), Vector3(34, 14, 34))
	add_child(_many)
	_place()

static func shape(what: String) -> Mesh:
	return HauntedKit.once("frozen_rise " + what, func():
		var kit := FrozenKit.new()
		if what == "crystal":
			kit.crystal(0.24, 1.5, Color("a8e6ff"), Vector3.ZERO, Vector3(0.1, 0, 0.08))
			kit.crystal(0.15, 0.9, Color("d2f4ff"), Vector3(0.26, 0, 0.1), Vector3(0.1, 0, -0.4))
			return kit.mesh()
		# An organ pipe: ice-blue tin, a dark mouth, a brass lip and rim.
		kit.tube(0.2, 0.34, 0.5, FrozenKit.ICE, Vector3(0, 0.25, 0))
		kit.tube(0.34, 0.34, 1.9, FrozenKit.ICE, Vector3(0, 1.45, 0))
		kit.ring(0.34, 0.06, FrozenKit.GOLD, Vector3(0, 0.52, 0))
		kit.ring(0.34, 0.07, FrozenKit.GOLD, Vector3(0, 2.4, 0))
		kit.ball(0.31, HauntedKit.INK, Vector3(0, 2.4, 0), Vector3(1, 0.1, 1))
		kit.ball(0.2, HauntedKit.INK, Vector3(0, 0.85, 0.24), Vector3(0.95, 0.75, 0.65))
		kit.box(Vector3(0.42, 0.07, 0.12), FrozenKit.GOLD, Vector3(0, 0.68, 0.32))
		var mesh := kit.mesh()
		mesh.surface_set_material(0, LevelKit.tinted(false, 0.0, 0.12, 0.8))
		return CraftThings.dressed(mesh))

func _process(delta: float) -> void:
	_age += delta
	if _age > _wait + _stay + 0.45:
		queue_free()
		return
	_place()

func _place() -> void:
	var t := _age - _wait
	var up := smoothstep(0.0, 0.09, t) + 0.16 * sin(clampf(t / 0.3, 0.0, 1.0) * PI)
	up *= 1.0 - smoothstep(_stay, _stay + 0.4, t)
	for i in _spots.size():
		var size: float = _spots[i][1]
		var tall := maxf(up, 0.001) * size
		var turn := Basis(Vector3.UP, _spots[i][2] if _what == "crystal" else GameCamera.YAW)
		_many.multimesh.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(size, tall, size) if up > 0.01 else Vector3.ONE * 0.001), _spots[i][0]))

func clear() -> void:
	if _age < _wait:
		queue_free()
