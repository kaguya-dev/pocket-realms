class_name CircusGold
extends Node3D
## "Only the gold counts": the whole floor is a warning that fills up, but for a few golden stars with a light on each. Stands in the
## middle of the ring. covers() tells bots and tests what is dangerous, and refuge() where to go.

const EDGE := 0.35                 ## metres from the rim of a star that still feel like danger

var _spots: Array = []             ## in the world
var _r := 2.5
var _wait := 2.0
var _wide := 14.0
var _age := 0.0
var _fill: MeshInstance3D
var _stars: Array[MeshInstance3D] = []

func _init(spots: Array, r: float, wait: float, wide: float) -> void:
	_spots = spots
	_r = r
	_wait = wait
	_wide = wide

func _ready() -> void:
	var floor_ := MeshInstance3D.new()
	floor_.mesh = sheet(_wide)
	floor_.material_override = FoeMark.filling(Color(FoeMark.DANGER, 0.42))
	floor_.position.y = 0.06
	add_child(floor_)
	_fill = MeshInstance3D.new()
	_fill.mesh = floor_.mesh
	_fill.material_override = FoeMark.filling(Color(FoeMark.DANGER, 0.6))
	_fill.position.y = 0.075
	add_child(_fill)
	for spot: Vector3 in _spots:
		var star := HauntedKit.put(self, Fx._once(["c_gold", _r], _disc.bind(_r)), Toy.shared_flat(Color.WHITE), spot - global_position + Vector3.UP * 0.1, false)
		star.rotation.y = GameCamera.YAW
		var light := HauntedKit.put(star, Fx._once(["c_beam", _r], _beam.bind(_r)), Toy.shared_flat(Color("ffe9a0", 0.16)), Vector3.ZERO, false)
		light.position.y = 0.02
		star.scale = Vector3.ONE * 0.1
		star.create_tween().tween_property(star, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_stars.append(star)

## A flat round sheet with enough points to follow the bend of the world.
static func sheet(r: float) -> Mesh:
	return Fx._once(["c_sheet", r], func():
		var rows := []
		for i in 10: rows.append([r * (1.0 - i / 9.0), 0.0, Color.WHITE])
		return LevelKit.new().lathe(rows, 40).mesh())

static func _disc(r: float) -> Mesh:
	var kit := LevelKit.new().lathe([[r, 0.0, Color("fff3c0").srgb_to_linear()], [r * 0.94, 0.015, Color("e8a52c").srgb_to_linear()], [0.0, 0.015, Color("e8a52c").srgb_to_linear()]], 32)
	return CircusKit.star(kit, r * 0.86, Vector3(0, 0.03, 0), Basis(Vector3.RIGHT, -PI / 2.0), Color("ffe27a").srgb_to_linear(), 0.02).mesh()

static func _beam(r: float) -> Mesh: return LevelKit.new().lathe([[r * 0.96, 0.0, Color.WHITE], [r * 0.55, 9.0, Color.WHITE]], 24).mesh()

func _process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / _wait, 0.0, 1.0)
	_fill.scale = Vector3(maxf(t, 0.01), 1, maxf(t, 0.01))
	if _age > _wait:
		if Net.world:
			Fx.ring(Net.world, global_position, _wide, FoeMark.DANGER)
			for spot: Vector3 in _spots: Fx.sparkle(Net.world, spot + Vector3.UP, CircusKit.GOLD)
		queue_free()

func covers(at: Vector3) -> bool:
	return ((at - global_position) * Vector3(1, 0, 1)).length() < _wide + 0.4 and _spots.all(func(s): return ((at - s) * Vector3(1, 0, 1)).length() > _r - EDGE)

func refuge(at: Vector3) -> Vector3:
	return _spots.reduce(func(a, b): return a if ((at - a) * Vector3(1, 0, 1)).length() < ((at - b) * Vector3(1, 0, 1)).length() else b)

func clear() -> void: queue_free()
