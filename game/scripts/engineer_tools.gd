class_name EngineerTools
## The Engineer's two weapons, built in code: a tin wrench and a gun that shoots corks. Like the sculpted ones
## they grow with their rarity (_1, _2, _3 are added), and take its colours: GEAR, TRIM and WRAP in LookPlan.
## LookParts asks for them by name. The grip is at 0,0,0; a wrench goes up from there, a gun forward along +y.

## Colours that stand for a dye, told apart by their hue alone, for LevelKit lightens some corners: slot 10 changes
## with the item, 9 is its trim, 8 what is wrapped around the grip.
const GEAR := Color(1, 0, 1)
const TRIM := Color(0, 1, 0)
const WRAP := Color(0, 0, 1)
const SLOTS := {GEAR: 10, TRIM: 9, WRAP: 8}
const WOOD := Color("b57f4a")
const CREAM := Color("fff4dc")
const NAVY := Color("3b3f6b")
const DARK := Color("6f86a6")
const CORK := Color("dba268")

static func knows(name: String) -> bool:
	return name.begins_with("weapon_tin_wrench") or name.begins_with("weapon_cork_popper")

static func make(name: String) -> Dictionary:
	var kit := LevelKit.new()
	var rank := int(name.right(1)) if name[-2] == "_" else 0
	if name.begins_with("weapon_tin_wrench"):
		[_wrench, _wrench_1, _wrench_2, _wrench_3][rank].call(kit)
	else:
		[_popper, _popper_1, _popper_2, _popper_3][rank].call(kit)
	return _model(kit.mesh())

## From a mesh to the arrays a toy is put together from.
static func _model(raw: Mesh) -> Dictionary:
	var made := CraftThings.dressed(raw, CraftThings.Stuff.TIN, 0.5)
	var a := made.surface_get_arrays(0)
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var k: PackedByteArray = a[Mesh.ARRAY_CUSTOM1]
	for i in c.size():
		for mark: Color in SLOTS:
			if c[i].s > 0.6 and absf(c[i].h - mark.h) < 0.02:
				c[i] = Color(1, 1, 1, SLOTS[mark] / 255.0)
				# The thickness of the ink line sits beside the kind of stuff, and the top bit says "second side".
				var kind: int = {10: CraftThings.Stuff.PLASTIC, 9: CraftThings.Stuff.TIN, 8: CraftThings.Stuff.KNIT}[SLOTS[mark]]
				k[i * 4 + 3] = (k[i * 4 + 3] & 0xf0) + kind
				break
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	return {"v": a[Mesh.ARRAY_VERTEX], "n": a[Mesh.ARRAY_NORMAL], "o": a[Mesh.ARRAY_TANGENT], "c": c, "s": a[Mesh.ARRAY_TEX_UV], "k": k,
		"b": PackedInt32Array(), "w": PackedFloat32Array(), "i": index, "i1": index, "i2": index}

# --- The wrench ---------------------------------------------------------------------------------------

static func _wrench(kit: LevelKit) -> void:
	kit.lathe([[0.0, -0.34, GEAR], [0.09, -0.32, GEAR], [0.1, -0.24, WRAP], [0.085, 0.24, WRAP], [0.1, 0.26, GEAR], [0.075, 0.34, GEAR], [0.085, 0.9, GEAR], [0.0, 0.92, GEAR]], 10)
	# The jaw: a fat C of blocks, open at the top.
	for i in 20:
		var a := lerpf(0.62, TAU - 0.62, i / 19.0)
		kit.at(Vector3(sin(a) * 0.27, 1.16 + cos(a) * 0.27, 0), Basis(Vector3.BACK, -a)).box(Vector3(0.12, 0.2, 0.2), Vector3.ZERO, GEAR, 0.012)
	kit.at(Vector3.ZERO)
	kit.box(Vector3(0.12, 0.2, 0.22), Vector3(-0.2, 1.46, 0), GEAR, 0.03)
	kit.box(Vector3(0.12, 0.2, 0.22), Vector3(0.2, 1.46, 0), GEAR, 0.03)

static func _wrench_1(kit: LevelKit) -> void:      # a nut on the shaft
	kit.lathe([[0.0, 0.5, TRIM], [0.17, 0.5, TRIM], [0.17, 0.64, TRIM], [0.0, 0.64, TRIM]], 6)

static func _wrench_2(kit: LevelKit) -> void:      # a cog where the jaw begins
	for i in 8:
		kit.at(Vector3(0, 1.0, 0) + Vector3(sin(TAU * i / 8.0), cos(TAU * i / 8.0), 0) * 0.19, Basis(Vector3.BACK, -TAU * i / 8.0)).box(Vector3(0.085, 0.1, 0.32), Vector3.ZERO, TRIM, 0.015)
	kit.at(Vector3(0, 1.0, -0.15), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, 0.0, TRIM], [0.18, 0.0, TRIM], [0.18, 0.3, TRIM], [0.0, 0.3, TRIM]], 14)
	kit.at(Vector3.ZERO)

static func _wrench_3(kit: LevelKit) -> void:      # a little wind-up key at the end of the grip
	kit.lathe([[0.0, -0.46, TRIM], [0.045, -0.46, TRIM], [0.045, -0.3, TRIM]], 8)
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.11, -0.52, -0.035), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.06, 0.0, TRIM], [0.12, 0.0, TRIM], [0.12, 0.07, TRIM], [0.06, 0.07, TRIM], [0.06, 0.0, TRIM]], 12)
	kit.at(Vector3.ZERO)

# --- The cork popper ------------------------------------------------------------------------------------

static func _popper(kit: LevelKit) -> void:
	# A wooden stock behind, a fat barrel that opens like a trumpet, and a cork that looks out.
	kit.box(Vector3(0.17, 0.5, 0.24), Vector3(0, -0.42, -0.05), WOOD, 0.06)
	kit.box(Vector3(0.18, 0.12, 0.34), Vector3(0, -0.66, -0.08), NAVY, 0.04)
	kit.at(Vector3(0, -0.02, -0.17), Basis(Vector3.RIGHT, 0.35)).box(Vector3(0.14, 0.17, 0.34), Vector3.ZERO, WRAP, 0.04)
	kit.at(Vector3.ZERO)
	kit.lathe([[0.0, -0.24, GEAR], [0.17, -0.22, GEAR], [0.19, 0.2, GEAR], [0.14, 0.26, GEAR], [0.14, 0.72, GEAR], [0.27, 0.98, CREAM], [0.27, 1.05, CREAM], [0.18, 1.03, NAVY], [0.0, 0.94, NAVY]], 14)
	for i in 5:
		var out := Vector3(sin(TAU * i / 5.0), 0, cos(TAU * i / 5.0)) * 0.12
		kit.lathe([[0.0, 0.9, CORK], [0.055, 0.9, CORK], [0.065, 1.1, CORK.lightened(0.2)], [0.0, 1.12, CORK.lightened(0.2)]], 8, out)
	kit.box(Vector3(0.1, 0.3, 0.12), Vector3(0, 0.5, -0.17), WOOD, 0.04)

static func _popper_1(kit: LevelKit) -> void:
	for y: float in [0.3, 0.62]:
		kit.lathe([[0.14, y, TRIM], [0.18, y + 0.01, TRIM], [0.18, y + 0.08, TRIM], [0.14, y + 0.09, TRIM]], 14)

static func _popper_2(kit: LevelKit) -> void:      # a rim for the mouth and a sight on top
	kit.lathe([[0.27, 0.95, TRIM], [0.32, 0.97, TRIM], [0.32, 1.07, TRIM], [0.27, 1.09, TRIM], [0.27, 0.95, TRIM]], 16)
	kit.box(Vector3(0.06, 0.12, 0.16), Vector3(0, 0.68, 0.2), TRIM, 0.02)

static func _popper_3(kit: LevelKit) -> void:      # a wind-up key at the side
	kit.at(Vector3(0.17, 0.0, 0), Basis(Vector3.BACK, -PI / 2.0)).lathe([[0.0, 0.0, TRIM], [0.04, 0.0, TRIM], [0.04, 0.15, TRIM], [0.0, 0.15, TRIM]], 8)
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(0.36, side * 0.1, -0.03), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.05, 0.0, TRIM], [0.11, 0.0, TRIM], [0.11, 0.06, TRIM], [0.05, 0.06, TRIM], [0.05, 0.0, TRIM]], 12)
	kit.at(Vector3.ZERO)
