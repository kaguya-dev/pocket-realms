class_name CircusWorn
## What toys can wear and wield from the Wind-Up Circus, made in code out of the same shapes as its islands and brought into the form
## of the sculpted pieces (LookParts). Built when somebody first puts it on. Hats are made upright around their seat, everything else
## where it sits on the doll, weapons around the hand with the blade along +Y.

const K = preload("res://scripts/circus_kit.gd")
const SEAT := Vector3(0, 1.80, 0)
const TILT := -0.178                     ## hats lean back a little
const SLOTS := {"hat": 6, "extra": 8, "trim": 9, "gear": 10, "face": 12, "back": 14}
## name -> [bone, {colour as made: the dye it takes}]
const PIECES := {
	"hat_bigtop": ["head", {"dc4640": "hat"}],
	"face_clown": ["head", {"e23c34": "face"}],
	"horns_juggle": ["head", {}],
	"back_drum": ["chest", {"dc4640": "back"}],
	"weapon_club": ["handslot.r", {"dc4640": "gear"}], "weapon_club_1": ["handslot.r", {"f5b83c": "trim"}], "weapon_club_2": ["handslot.r", {"f5b83c": "trim"}], "weapon_club_3": ["handslot.r", {}],
	"weapon_barbell": ["handslot.r", {"6a5f8a": "gear"}], "weapon_barbell_1": ["handslot.r", {"f5b83c": "trim"}], "weapon_barbell_2": ["handslot.r", {"f5b83c": "trim"}], "weapon_barbell_3": ["handslot.r", {}]}

static func has(name: String) -> bool: return PIECES.has(name)

static func make(name: String) -> Dictionary:
	var kit := LevelKit.new()
	match name:
		"hat_bigtop": _bigtop(kit)
		"face_clown": kit.ball(0.098, Vector3(0, 1.455, 0.515), Color("e23c34"), 14, Vector3(1.05, 1, 0.95)).ball(0.024, Vector3(0.034, 1.492, 0.592), Color.WHITE, 6, Vector3(1, 1.2, 0.5))
		"horns_juggle": _juggle(kit)
		"back_drum": _drum(kit)
		"weapon_club", "weapon_club_1", "weapon_club_2", "weapon_club_3": _club(kit, name.right(1).to_int())
		_: _barbell(kit, name.right(1).to_int())
	return _model(kit, name)

static func _bigtop(kit: LevelKit) -> void:
	var red := K.RED
	var wall := K.stripes(red, K.CREAM, 20)
	kit.lathe([[0.53, -0.06, K.GOLD], [0.63, -0.05, K.GOLD], [0.62, 0.02, wall], [0.575, 0.36, wall]], 20)
	K.roof(kit, 0.69, 0.36, 0.5, red, K.CREAM, Vector3.ZERO, 20, 2)
	K.roof(kit, 0.2, 0.76, 0.24, K.NAVY, K.GOLD, Vector3.ZERO, 10, 1)
	K.pennant(kit, 0.3, K.GOLD, Vector3(0, 0.95, 0), 0.36)
	# Two curtains in front, and the evening star over them.
	kit.box(Vector3(0.24, 0.3, 0.04), Vector3(0, 0.14, 0.605), K.INK, 0.01)
	for side: float in [-1.0, 1.0]: kit.at(Vector3(side * 0.12, 0.15, 0.62), Basis(Vector3.BACK, side * 0.24)).box(Vector3(0.09, 0.34, 0.05), Vector3.ZERO, K.WINE, 0.02).at(Vector3.ZERO)
	K.star(kit, 0.11, Vector3(0, 0.42, 0.7), Basis(Vector3.RIGHT, -0.5), K.GOLD)

## Three balls on springs that somebody forgot to catch.
static func _juggle(kit: LevelKit) -> void:
	for i in 3:
		var x := (i - 1) * 0.3
		var top := Vector3(x * 1.25, 2.62 + (0.16 if i == 1 else 0.0), -0.02)
		var from := Vector3(x * 0.42, 2.12, 0)
		for k in 9:
			var t := (k + 0.5) / 9.0
			kit.ball(0.026, from.lerp(top, t) + Vector3(sin(k * 1.9), 0, cos(k * 1.9)) * 0.035, K.GOLD, 5)
		K.play_ball(kit, 0.135, top, [K.RED, K.TEAL, K.PINK][i], K.CREAM, 12)

## A big drum with cymbals on top, and a mallet that he works with his knee.
static func _drum(kit: LevelKit) -> void:
	var turn := Basis(Vector3.RIGHT, PI / 2.0)
	kit.at(Vector3(0, 0.84, -0.40), turn).lathe([[0.0, -0.3, K.CREAM], [0.3, -0.3, K.CREAM], [0.335, -0.28, K.GOLD], [0.335, -0.22, K.RED], [0.335, -0.02, K.GOLD], [0.335, 0.04, K.GOLD], [0.0, 0.04, K.CREAM]], 20)
	kit.at(Vector3.ZERO)
	for i in 8:
		var a := TAU * i / 8.0
		kit.at(Vector3(sin(a) * 0.34, 0.84 + cos(a) * 0.34, -0.53), Basis(Vector3.BACK, -a) * Basis(Vector3.UP, 0.4 if i % 2 else -0.4)).box(Vector3(0.03, 0.03, 0.2), Vector3.ZERO, K.CREAM, 0.006)
	kit.at(Vector3.ZERO)
	K.star(kit, 0.17, Vector3(0, 0.84, -0.71), Basis(Vector3.UP, PI), K.NAVY, 0.06)
	for y: float in [1.24, 1.31]:
		kit.at(Vector3(0, y, -0.62), Basis(Vector3.RIGHT, 0.1 if y > 1.3 else -0.04)).lathe([[0.04, -0.01, K.GOLD], [0.2, 0.0, K.GOLD.lightened(0.16)], [0.05, 0.035, K.GOLD], [0.0, 0.05, K.GOLD]], 14)
	kit.at(Vector3.ZERO).post(0.025, 0.2, Vector3(0, 1.13, -0.62), K.DARK, 6)
	kit.at(Vector3(0.36, 0.94, -0.54), Basis(Vector3.BACK, -0.5)).post(0.02, 0.4, Vector3.ZERO, K.WOOD, 5).ball(0.075, Vector3(0, 0.42, 0), K.CREAM, 8).at(Vector3.ZERO)

static func _club(kit: LevelKit, rank: int) -> void:
	match rank:
		0:
			var red := K.RED
			kit.lathe([[0.0, -0.27, K.CREAM], [0.062, -0.25, K.CREAM], [0.062, -0.2, K.CREAM], [0.036, -0.16, K.INK], [0.04, 0.2, K.CREAM], [0.055, 0.32, red], [0.115, 0.56, K.CREAM], [0.145, 0.68, red], [0.14, 0.84, K.CREAM], [0.1, 0.96, red], [0.05, 1.02, red], [0.0, 1.03, red]], 14)
		1:
			for y: float in [0.26, 0.9]: kit.lathe([[0.062 if y < 0.5 else 0.128, y, K.GOLD], [0.066 if y < 0.5 else 0.118, y + 0.045, K.GOLD]], 12)
		2:
			for i in 4: K.star(kit, 0.085, LevelPlan.toward(i * PI / 2.0) * 0.146 + Vector3.UP * 0.7, Basis(Vector3.UP, i * PI / 2.0), K.GOLD, 0.3)
			kit.ball(0.06, Vector3(0, 1.05, 0), K.GOLD, 9)
		_:
			for i in 5: kit.ball(0.026, Vector3(sin(i * 2.4) * 0.19, 0.5 + i * 0.13, cos(i * 2.4) * 0.19), Color("ffe98a"), 6)

static func _barbell(kit: LevelKit, rank: int) -> void:
	var iron := Color("6a5f8a")
	match rank:
		0:
			kit.lathe([[0.045, -0.5, Color("c9d3e6")], [0.045, 1.05, Color("c9d3e6")]], 9).lathe([[0.056, -0.14, K.RED.darkened(0.1)], [0.056, 0.22, K.RED.darkened(0.1)]], 9)
			kit.ball(0.17, Vector3(0, -0.6, 0), iron, 12).ball(0.33, Vector3(0, 1.28, 0), iron, 16).ball(0.075, Vector3(-0.12, 1.42, 0.24), Color("b3a8d4"), 7, Vector3(1.3, 0.8, 0.5))
			for face: float in [-1.0, 1.0]: kit.at(Vector3(0, 1.28, face * 0.325)).box(Vector3(0.2, 0.05, 0.03), Vector3(0, 0, 0), K.CREAM, 0.008).box(Vector3(0.05, 0.13, 0.03), Vector3(-0.07, 0, 0), K.CREAM, 0.008).box(Vector3(0.05, 0.13, 0.03), Vector3(0.07, 0, 0), K.CREAM, 0.008).at(Vector3.ZERO)
		1:
			for y: float in [-0.44, 0.92]: kit.lathe([[0.085, y, K.GOLD], [0.1, y + 0.04, K.GOLD], [0.085, y + 0.08, K.GOLD]], 12)
		2:
			kit.lathe([[0.335, 1.24, K.GOLD], [0.355, 1.28, K.GOLD], [0.335, 1.32, K.GOLD]], 18)
			for i in 6: K.star(kit, 0.09, LevelPlan.toward(i * TAU / 6.0) * 0.35 + Vector3.UP * 1.28, Basis(Vector3.UP, i * TAU / 6.0), K.GOLD, 0.3)
		_:
			for i in 7: kit.ball(0.032, Vector3(sin(i * 0.9) * 0.4, 1.28 + cos(i * 0.9) * 0.4, 0.12 * (i % 3 - 1)), Color("ffe98a"), 6)

## Into arrays as the sculptors' tools make them: soft light, the way of the ink line, what it is made of, dyes and bones.
static func _model(kit: LevelKit, name: String) -> Dictionary:
	var how: Array = PIECES[name]
	var arrays := CraftThings.dressed(kit.mesh(), CraftThings.Stuff.PLASTIC if name.begins_with("weapon") else CraftThings.Stuff.FELT, 0.4).surface_get_arrays(0)
	var out := {"v": arrays[Mesh.ARRAY_VERTEX], "n": arrays[Mesh.ARRAY_NORMAL], "o": arrays[Mesh.ARRAY_TANGENT], "c": arrays[Mesh.ARRAY_COLOR], "s": arrays[Mesh.ARRAY_TEX_UV], "k": arrays[Mesh.ARRAY_CUSTOM1], "i": arrays[Mesh.ARRAY_INDEX]}
	for level in ["i1", "i2"]: out[level] = out.i
	var many: int = out.v.size()
	var c: PackedColorArray = out.c
	var s: PackedVector2Array = out.s
	for i in many:
		for made: String in how[1]:
			var dark := _shade_of(c[i], Color(made))
			if dark > 0.0:             # the dye takes the colour's place, so its shade goes into the light
				c[i].a = (SLOTS[how[1][made]] + 0.4) / 255.0
				s[i].x *= dark
	out.c = c
	out.s = s
	if name.ends_with("_3"):          # these shine by themselves
		var k: PackedByteArray = out.k
		for i in many: k[i * 4 + 3] = CraftThings.Stuff.GLOW + 16
		out.k = k
	if name.begins_with("hat_"):
		var to := Transform3D(Basis(Vector3.RIGHT, TILT), SEAT)
		out.v = to * (out.v as PackedVector3Array)
		out.n = Transform3D(to.basis, Vector3.ZERO) * (out.n as PackedVector3Array)
		out.o = LookParts._turned(out.o, to.basis)
		var k: PackedByteArray = out.k
		for i in many:
			for a in 3: k.encode_s8(i * 4 + a, roundi(out.n[i][a] * 127.0))
		out.k = k
	var bones := PackedInt32Array()
	bones.resize(many * 4)
	var weights := PackedFloat32Array()
	weights.resize(many * 4)
	var bone := maxi(LookParts.rig_bones().find(how[0]), 0)
	for i in many:
		bones[i * 4] = bone
		weights[i * 4] = 1.0
	out.b = bones
	out.w = weights
	return out

## How dark this is as a shade of that colour, or 0 if it is another one.
static func _shade_of(what: Color, of: Color) -> float:
	var by := what.v / maxf(of.v, 0.01)
	return by if by > 0.5 and by < 1.02 and absf(what.r - of.r * by) + absf(what.g - of.g * by) + absf(what.b - of.b * by) < 0.03 else 0.0
