class_name ArcherBow
extends Node3D
## The living part of a bow: a rubber band between its two ends that the other hand pulls back,
## and the dart that lies on it meanwhile. A child of the bow's model, see tools/looks/archer.py.

## Where the band is tied: (toward the toy, half the height).
const TIPS := {"rubber_bow": Vector2(0.300, 0.855), "hanger_bow": Vector2(0.275, 0.735)}
## Handmade bows are carried level at the toy's side, and held slanted while they are drawn, so that neither end goes through
## the body or the big head: [turn around the grip, place], in the hand's space.
const CARRIED := {"rubber_bow": [220.0, Vector3(0, 0, 0.08)], "hanger_bow": [260.0, Vector3(0.08, 0, 0.14)]}
const DRAWN := Vector3(0, -0.04, -0.08)
const BAND := Color("fff0d8")

var part := 0.0:             ## 0 = straight, 1 = fully drawn
	set(value):
		if part > 0.4 and value <= 0.0:
			_swing = 1.0
		part = value
		set_process(is_inside_tree())
var _tip := Vector2.ZERO
var _hand: Node3D            ## what pulls: the other hand, or null
var _halves: Array[MeshInstance3D] = []
var _dart := MeshInstance3D.new()
var _swing := 0.0            ## the band still trembles after a shot

func _init(item: Dictionary, hand: Node3D, bend: float) -> void:
	_tip = TIPS[GameData.items()[item.id].model]
	_hand = hand
	var band: ShaderMaterial = Toy.solid(BAND, 0.3)
	if bend != 1.0:
		band = band.duplicate()
		band.set_shader_parameter("bend", bend)
	for side in 2:
		var half := MeshInstance3D.new()
		half.mesh = Fx._once(["bow_band"], func():
			var tube := CylinderMesh.new()
			tube.top_radius = 0.024
			tube.bottom_radius = 0.024
			tube.height = 1.0
			tube.radial_segments = 6
			tube.rings = 0
			return tube)
		half.material_override = band
		half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(half)
		_halves.append(half)
	_dart.mesh = ArcherDart.mesh("dart")
	_dart.visible = false
	add_child(_dart)

func _ready() -> void:
	_pull(_rest())

func _rest() -> Vector3: return Vector3(0, _tip.x, 0)

func _process(delta: float) -> void:
	_swing = move_toward(_swing, 0.0, delta * 3.0)
	var at := _rest()
	if part > 0.0 and is_instance_valid(_hand):
		at = at.lerp(to_local(_hand.global_position), ease(part, 0.6))
	elif _swing > 0.0:
		at.y += sin(_swing * 40.0) * 0.12 * _swing
	_pull(at)
	_dart.visible = part > 0.0
	if _dart.visible:
		var ahead := (Vector3(0, -0.05, 0) - at).normalized()
		_dart.transform = Transform3D(Basis.looking_at(-ahead, Vector3.RIGHT), at + ahead * 0.55)
	if part <= 0.0 and _swing <= 0.0:
		set_process(false)

func _pull(at: Vector3) -> void:
	for side in 2:
		var tip := Vector3(0, _tip.x, _tip.y * (1.0 if side else -1.0))
		var way := at - tip
		var up := way.normalized()
		var right := up.cross(Vector3.RIGHT).normalized()
		_halves[side].transform = Transform3D(Basis(right, up * way.length(), right.cross(up)), (tip + at) / 2.0)

## How the bow lies in the hand. up: 0 = carried, 1 = drawn.
static func held(model: String, up: float) -> Transform3D:
	var side: Array = CARRIED[model]
	var low := Transform3D(Basis(Vector3.UP, deg_to_rad(side[0])) * Basis(Vector3.RIGHT, -PI / 2.0), side[1])
	return low.interpolate_with(Transform3D(Basis(Vector3.UP, deg_to_rad(-60.0)), DRAWN), up)

## A perfect shot: a small golden glint where the dart left.
static func twang(player: Player) -> void:
	Fx.star(player.get_parent(), player.global_position + Vector3.UP * 1.3 + player.visual.basis.z * 1.1, 1.5, ArcherDart.GOLD)
	player.visual.squash(-0.7)
