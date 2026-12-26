class_name HauntedGhostLook
## A bedsheet with two eyes cut out, over nothing at all.

const SHEET := Color("f1ecff")
const SHADE := Color("b9a8ea")
const SEE_THROUGH := Color(0.80, 0.88, 1.0, 0.5)

var toy := Node3D.new()          ## floats, leans and shrinks as a whole
var _sheet: MeshInstance3D
var _solid: ShaderMaterial
static var _thin: ShaderMaterial

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	_solid = HauntedKit.paint(visual, 0.026, 0.1)
	_sheet = HauntedKit.put(toy, HauntedKit.once("ghost", _build), _solid)
	HauntedKit.put(toy, HauntedKit.once("ghost_face", _face), HauntedKit.paint(visual, 0.0), Vector3.ZERO, false)
	HauntedKit.move_key(visual, toy, Vector3(0, 1.05, -0.66))
	if _thin == null:
		_thin = Toy.flat(SEE_THROUGH)

## While it floats around you can look through it; it gets solid when it means business.
func fade(on: bool) -> void:
	_sheet.material_override = _thin if on else CraftThings.paint_for(_sheet.mesh, _solid)

func _build() -> Mesh:
	var kit := HauntedKit.new()
	# The hem hangs in soft waves.
	kit.sheet(func(u: float, v: float) -> Vector3:
		var a := -u * TAU
		var wide := 0.56 * sin(minf(v * 2.3, 1.0) * PI / 2.0) + maxf(v - 0.42, 0.0) * 0.34
		var wave := maxf(v - 0.5, 0.0) * 2.0
		wide += sin(a * 7.0) * 0.07 * wave
		var y := 1.78 - (1.0 - cos(minf(v * 2.3, 1.0) * PI / 2.0)) * 0.55 - maxf(v - 0.42, 0.0) * 1.75 + cos(a * 7.0) * 0.07 * wave
		return Vector3(sin(a) * wide, y, cos(a) * wide),
		func(_u: float, v: float) -> Color: return SHEET.lerp(SHADE, smoothstep(0.45, 1.0, v)), 42, 14)
	# Two stubby arms under the cloth, raised to say boo.
	for side: float in [-1.0, 1.0]:
		kit.ball(0.19, SHEET, Vector3(side * 0.6, 1.02, 0.24), Vector3(1.25, 0.85, 0.95), Vector3(0, -side * 0.6, side * 0.5))
	# A stitched patch: somebody loved this sheet.
	kit.ball(0.15, Color("ff9ecb"), Vector3(0.36, 0.7, 0.55), Vector3(1.0, 1.0, 0.35), Vector3(0, 0.55, 0.2))
	return kit.mesh()

func _face() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.105, HauntedKit.INK, Vector3(side * 0.19, 1.36, 0.485), Vector3(0.85, 1.35, 0.4), Vector3(0, side * 0.35, 0))
		kit.ball(0.034, Color.WHITE, Vector3(side * 0.19 + 0.03, 1.42, 0.53))
		kit.ball(0.07, Color("ff9ecb"), Vector3(side * 0.34, 1.2, 0.46), Vector3(1.0, 0.6, 0.3), Vector3(0, side * 0.6, 0))
	kit.ball(0.075, HauntedKit.INK, Vector3(0, 1.14, 0.54), Vector3(1.0, 1.25, 0.4))
	return kit.mesh()
