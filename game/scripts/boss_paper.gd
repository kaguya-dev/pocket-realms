class_name BossPaper
## Colours and shapes that the bosses of the library share: books, sheets, letters and wet ink.

const PAPER := Color("fff1d2")
const PAGE := Color("f1dcae")
const WALNUT := Color("8a5238")
const DARK := Color("5b3530")
const BRASS := Color("f0b440")
const GREEN := Color("2f9a70")
const NAVY := Color("3d5596")
const WINE := Color("a23f5c")
const OCHRE := Color("d99440")
const PINE := Color("3f8a72")
const WET := Color("4650b8")             ## ink that is still wet: blue, never red
const SHINE := Color("93a3f2")
const DRYING := Color("b9c8f6")          ## prints on the dark floor of the hall
const INK := HauntedKit.INK
const COVERS := [WINE, NAVY, OCHRE, PINE]

## A closed book lying flat: `size` is how wide, how thick and how deep it is. The spine is at -X.
static func book(kit: HauntedKit, size: Vector3, color: Color, pos: Vector3, turn := Vector3.ZERO) -> HauntedKit:
	var face := Basis.from_euler(turn)
	var board := size.y * 0.16
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(size.x, board, size.z), color, pos + face * Vector3(0, side * (size.y - board) * 0.5, 0), turn)
	kit.box(Vector3(size.x * 0.93, size.y * 0.74, size.z * 0.93), PAPER, pos + face * Vector3(-size.x * 0.02, 0, 0), turn)
	kit.box(Vector3(size.x * 0.07, size.y * 1.04, size.z * 1.01), color.lightened(0.1), pos + face * Vector3(-size.x * 0.49, 0, 0), turn)
	for end: float in [-0.3, 0.3]:
		kit.box(Vector3(size.x * 0.085, size.y * 1.08, size.z * 0.06), BRASS, pos + face * Vector3(-size.x * 0.49, 0, size.z * end), turn)
	return kit

## A heap of books and loose sheets, 1 m across at scale 1: somebody is underneath.
static func heap() -> Mesh:
	return HauntedKit.once("lb_heap", func():
		var kit := HauntedKit.new()
		for i in 8:
			var a := i * TAU / 8.0
			book(kit, Vector3(0.62, 0.17, 0.46), COVERS[i % 4], Vector3(sin(a) * 0.66, 0.1 + 0.05 * (i % 2), cos(a) * 0.66), Vector3(0.18 * sin(i * 2.0), a, 0.3))
		for i in 4:
			book(kit, Vector3(0.6, 0.17, 0.44), COVERS[(i + 2) % 4], Vector3(sin(i * 1.7) * 0.26, 0.24 + i * 0.09, cos(i * 1.7) * 0.26), Vector3(0.16, i * 1.9, -0.14))
		for i in 6:
			var a := i * 1.05 + 0.4
			kit.box(Vector3(0.34, 0.012, 0.26), PAPER, Vector3(sin(a) * 0.92, 0.05 + 0.2 * (i % 2), cos(a) * 0.92), Vector3(0.3, a, 0.3))
		return kit.mesh())

## Clay for loose things. Shared, so nothing new is made in a fight.
static func clay() -> ShaderMaterial:
	return HauntedKit.once_mat("lb_clay", DesertKit.clay.bind(0.05))

## A curl of paper that hangs over an edge, for skirts, cuffs and long receipts.
static func strip(kit: HauntedKit, wide: float, long: float, color: Color, pos: Vector3, yaw := 0.0, folds := 5) -> HauntedKit:
	var turn := Basis(Vector3.UP, yaw)
	for i in folds:
		var bend := 0.42 * (1.0 if i % 2 else -1.0)
		kit.box(Vector3(wide, long / folds * 1.12, 0.03), color if i % 2 else color.darkened(0.07), pos + turn * Vector3(0, -(i + 0.5) * long / folds, 0.0), (turn * Basis(Vector3.RIGHT, bend)).get_euler())
	return kit

## A feather that points up, `tall` long, flat toward +Z.
static func feather(kit: HauntedKit, tall: float, color: Color, pos: Vector3, turn := Vector3.ZERO) -> HauntedKit:
	var face := Basis.from_euler(turn)
	for i in 6:
		var v := (i + 0.5) / 6.0
		kit.ball(tall * 0.17 * sin(PI * lerpf(0.22, 0.9, v)), color.lightened(0.08 * (i % 2)), pos + face * Vector3(tall * 0.05 * sin(v * 3.0), tall * lerpf(0.2, 0.98, v), 0), Vector3(1.0, 1.25, 0.3), turn + Vector3(0, 0, 0.1 - v * 0.35))
	return kit.tube(tall * 0.022, tall * 0.012, tall * 0.98, PAPER, pos + face * Vector3(0, tall * 0.42, tall * 0.02), turn)

# --- Letters ---------------------------------------------------------------------------------

## A thick standing letter, about 2.4 m high, that looks toward +Z.
static func letter(sign: String) -> Mesh:
	return HauntedKit.once("lb_letter_" + sign, func():
		var out := TextMesh.new()
		out.font = UiKit.title_font()
		out.text = sign
		out.font_size = 96
		out.pixel_size = 0.032
		out.depth = 0.6
		out.curve_step = 6.0
		return out)

static func letter_paint(i: int) -> ShaderMaterial:
	return HauntedKit.once_mat("lb_letter%d" % (i % 4), func():
		var mat := DesertKit.clay(0.0)
		mat.next_pass = null
		mat.set_shader_parameter("vertex_tint", false)
		mat.set_shader_parameter("tint", [PAPER, BRASS, Color("9fd3c0"), Color("a9bdf0")][i % 4])
		return mat)

## Flat colour on the floor, bent like the floor.
static func floor_paint() -> ShaderMaterial: return FoeMark.paint()

## See Warmup: draws one of everything, and prepares every letter somebody may throw.
static func warm(stage: Node3D) -> void:
	var at := stage.global_position
	Warmup.stand_still(stage, [BossHush.new(0.0, 1.0), BossLadder.new(8.0, 1.0, 1.0), BossPage.new(1.0), BossBlobs.new([[Vector3.ZERO, Vector3.RIGHT, 1.0]], 1.0),
		BossPrint.new([["circle", Vector3.ZERO, 0.0, 1.0, 0.0]], 0.0), BossPopBook.new(1.0, false), BossScenery.new(4.0, 1.0, 0, 1.0), BossScenery.new(4.0, 1.0, 1, 1.0), BossScenery.new(4.0, 1.0, 2, 1.0), BossStamp.new(1.0), BossTrolley.new(4.0, 1.0, true)])
	var seen := {}
	for word: String in LibraryKeeper.WORDS:
		for sign in String(TranslationServer.translate(word)):
			if not seen.has(sign):
				seen[sign] = true
				HauntedKit.put(stage, letter(sign), letter_paint(seen.size()))
	for shape: Mesh in [heap(), LibraryKeeperLook.worm(), BossBlotchLook.puddle()]:
		HauntedKit.put(stage, shape, clay())
	for word in [LibraryKeeper.HUSH, "LATE!"]:
		Fx.pop_text(stage, at, TranslationServer.translate(word), Color.WHITE, 92)
