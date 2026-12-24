class_name TableGlassLook
extends TableLook
## A sand timer with a stern face. Its glass is not see-through, only pale: that stays cheap and clear.

const SAND := Color("e8c4e0")
const GLASS := Color("cdeaf2")

var _sand: MeshInstance3D        ## what is left in the upper half
var _heap: MeshInstance3D        ## and what has run down
var _flipped := false

func _build(visual: CharacterVisual) -> void:
	_part("glass", _body, Vector3(0, 0.95, 0))
	_sand = _part("glass_sand", _grain, Vector3(0, 1.0, 0))
	_heap = _part("glass_sand", _grain, Vector3(0, 0.88, 0))
	_heap.rotation.x = PI
	_part("glass_feet", _feet)
	_fill(0.0)
	HauntedKit.move_key(visual, toy, Vector3(0, 0.95, -0.42), Vector3.ZERO, 0.95)

func _fill(t: float) -> void:
	_sand.scale = Vector3.ONE * maxf(1.0 - t, 0.05)
	_heap.scale = Vector3.ONE * maxf(t, 0.05)
	_heap.position.y = 0.28 + 0.6 * t

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 2.5, 0.0, 1.2)
	if not _flipped:
		toy.rotation.z = sin(age * 8.0) * 0.14 * fast + (sin(age * 5.0) * 0.2 if dizzy else 0.0)
	toy.position.y = absf(sin(age * 8.0)) * 0.1 * fast

## The sand runs. When it is through, time is up.
func run_down(seconds: float) -> void:
	_fill(0.0)
	var tw := _new_tween()
	tw.tween_method(_fill, 0.0, 1.0, seconds)
	tw.parallel().tween_property(toy, "scale", Vector3(1.12, 1.16, 1.12), seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(toy, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Somersault: the sand is on top again.
func turn_over() -> void:
	_flipped = true
	var tw := _new_tween()
	tw.tween_property(toy, "position:y", 1.2, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "rotation:x", TAU, 0.4)
	tw.parallel().tween_method(_fill, 1.0, 0.0, 0.4)
	tw.tween_callback(rest)

func rest() -> void:
	_flipped = false
	toy.rotation.x = 0.0
	_fill(0.0)
	super()

static func _body() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.tube(0.5, 0.5, 0.12, TableKit.WOOD, Vector3(0, side * 0.72, 0)).tube(0.44, 0.44, 0.08, TableKit.DARK, Vector3(0, side * 0.63, 0))
		# The back half of each bulb is closed; the front shows the sand.
		kit.tube(0.36 if side < 0.0 else 0.09, 0.09 if side < 0.0 else 0.36, 0.56, GLASS, Vector3(0, side * 0.31, -0.06), Vector3.ZERO, Vector3(1, 1, 0.8))
		for x: float in [-1.0, 1.0]:
			kit.ball(0.07, TableKit.BRASS, Vector3(x * 0.4, side * 0.55, 0))
	for x: float in [-1.0, 1.0]:
		kit.tube(0.045, 0.045, 1.2, TableKit.WOOD, Vector3(x * 0.4, 0, 0))
	kit.ring(0.1, 0.05, TableKit.BRASS)
	# The face is on the lid, so it never gets hidden by the sand.
	DesertKit.eyes(kit, 0.17, 0.13, Vector3(0, 0.4, 0.34))
	TableLook.brows(kit, 0.17, 0.13, Vector3(0, 0.4, 0.36), TableKit.DARK)
	return kit.ball(0.09, HauntedKit.INK, Vector3(0, 0.16, 0.24), Vector3(1.3, 0.5, 0.5)).mesh()

## A cone of sand, its tip at the waist.
static func _grain() -> Mesh:
	return HauntedKit.new().tube(0.04, 0.33, 0.48, SAND, Vector3(0, 0.26, 0.03)).ball(0.32, SAND.lightened(0.12), Vector3(0, 0.5, 0.03), Vector3(1, 0.22, 1)).mesh()

static func _feet() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.tube(0.06, 0.06, 0.2, TableKit.DARK, Vector3(side * 0.2, 0.12, 0)).ball(0.14, TableKit.DARK, Vector3(side * 0.2, 0.06, 0.07), Vector3(1, 0.6, 1.4))
	return kit.mesh()
