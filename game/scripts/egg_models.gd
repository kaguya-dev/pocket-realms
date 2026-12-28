class_name EggModels
## The shapes of the small jokes. Everything faces +Z, the camera. Returns the parts EggProp moves.

const INK := Color("3b2140")
const CREAM := Color("fff0d2")
const GOLD := Color("ffc53d")
const RED := Color("ff6b52")
const TEAL := Color("2bb8ae")
const PINK := Color("ff7eb0")
const SKY := Color("6fc3ff")
const WOOD := Color("c98a4e")
const DARK_WOOD := Color("8a5a3c")
const CARD := Color("d9a866")
const STEEL := Color("c9d6e2")
const PLUM := Color("8a3f74")
const BEAT := 1.4              ## beats of Orla's song per second, as in tools/make_audio.py
const DIE := 0.95              ## how high the middle of the die is

static func build(kind: String, prop: EggProp) -> Dictionary:
	if kind in EggCircus.KINDS: return EggCircus.build(kind, prop)
	return EggLibrary.build(kind, prop) if kind in EggLibrary.KINDS else Callable(EggModels, "_" + kind).call(prop.thing, prop)

## Flat letters, never wider than `wide`.
static func letters(text: String, size: float, wide: float, color := INK) -> MeshInstance3D:
	var words := TextMesh.new()
	words.text = text
	words.font = UiKit.title_font()
	words.font_size = 48
	words.pixel_size = size / 48.0
	words.depth = 0.04
	words.curve_step = 4.0
	words.material = Toy.solid(color, 0.0)
	var long := words.get_aabb().size.x
	if long > wide:
		words.pixel_size *= wide / long
	var node := MeshInstance3D.new()
	node.mesh = words
	return node

static func _write(on: Node3D, text: String, size: float, wide: float, pos: Vector3, color := INK) -> MeshInstance3D:
	var node := letters(on.tr(text), size, wide, color)
	node.position = pos
	on.add_child(node)
	return node

## Something that turns or slides by itself.
static func _part(on: Node3D, key: String, pos: Vector3, make: Callable, width := 0.03, glow := 0.06) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	on.add_child(node)
	Inked.put(node, key, make, Vector3.ZERO, width, glow)
	return node

static func _sign(on: Node3D, key: String, pos: Vector3, size: Vector2, words: Array) -> void:
	Inked.put(on, key, func(kit: LevelKit):
		kit.post(0.07, pos.y, Vector3(0, -pos.y, -0.05), DARK_WOOD)
		kit.box(Vector3(size.x, size.y, 0.12), Vector3.ZERO, DARK_WOOD, 0.04).box(Vector3(size.x - 0.12, size.y - 0.12, 0.06), Vector3(0, 0, 0.06), CREAM, 0.03), pos)
	var row := size.y * 0.8 / words.size()
	for i in words.size():
		_write(on, words[i], row * 0.86, size.x - 0.26, pos + Vector3(0, (words.size() - 1) * row / 2.0 - i * row, 0.1))

# --- Forest -----------------------------------------------------------------------------------

## A notice for a tournament that never ends.
static func _poster(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_poster", func(kit: LevelKit):
		for side: float in [-1.0, 1.0]:
			kit.post(0.1, 2.5, Vector3(side * 0.98, 0, -0.06), DARK_WOOD)
		kit.box(Vector3(2.3, 1.75, 0.12), Vector3(0, 1.55, 0), WOOD, 0.05)
		kit.at(Vector3(0, 2.62, 0.05), Basis(Vector3.RIGHT, 0.35)).box(Vector3(2.7, 0.1, 0.7), Vector3.ZERO, RED, 0.04)
		kit.at(Vector3(0, 1.52, 0.09), Basis(Vector3.BACK, 0.03)).box(Vector3(1.9, 1.5, 0.04), Vector3.ZERO, CREAM, 0.015)
		for side: float in [-1.0, 1.0]:      # two round fighters, nose to nose
			var color := TEAL if side < 0.0 else RED
			kit.ball(0.2, Vector3(side * 0.34, 1.42, 0.11), Color("ffd2a1"), 14, Vector3(1, 1, 0.25))
			kit.box(Vector3(0.4, 0.07, 0.05), Vector3(side * 0.34, 1.5, 0.15), color, 0.02)
			kit.box(Vector3(0.18, 0.05, 0.03), Vector3(side * 0.62, 1.53 , 0.13), color, 0.01)
			kit.ball(0.03, Vector3(side * 0.26, 1.41, 0.17), INK, 8, Vector3(1, 1.3, 0.4))
			kit.at(Vector3(side * 0.3, 1.16, 0.11)).ball(0.11, Vector3.ZERO, color, 12, Vector3(1, 0.9, 0.3)).at(Vector3.ZERO)
		for p in [Vector2(-0.86, 2.17), Vector2(0.86, 2.19), Vector2(-0.84, 0.86), Vector2(0.86, 0.88)]:
			kit.ball(0.05, Vector3(p.x, p.y, 0.13), GOLD, 8))
	var star := HudArt.wavy(Vector2.ZERO, 0.17, 8, 0.45, true)
	_flat(on, star, GOLD, Vector3(0, 1.42, 0.17))
	_write(on, "Great Bonk Tournament", 0.3, 1.7, Vector3(0, 2.0, 0.14))
	_write(on, "847 fighters, 1 small ring", 0.17, 1.7, Vector3(0, 0.92, 0.14), PLUM)
	return {}

## A flat paper shape standing up.
static func _flat(on: Node3D, points: PackedVector2Array, color: Color, pos: Vector3) -> MeshInstance3D:
	var kit := LevelKit.new()
	var cut := Geometry2D.triangulate_polygon(points)
	for i in range(0, cut.size(), 3):
		kit.tri(Vector3(points[cut[i]].x, points[cut[i]].y, 0), Vector3(points[cut[i + 1]].x, points[cut[i + 1]].y, 0), Vector3(points[cut[i + 2]].x, points[cut[i + 2]].y, 0), color, Vector3.BACK)
	return kit.node(on, pos, LevelKit.tinted(true, 0.0, 0.3))

## Only a box. Look away and it has feet.
static func _box(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_box", func(kit: LevelKit):
		kit.box(Vector3(1.15, 0.95, 1.0), Vector3(0, 0.5, 0), CARD, 0.03)
		kit.box(Vector3(0.24, 0.02, 1.03), Vector3(0, 0.98, 0), Color("f3dcae"), 0.005).box(Vector3(0.24, 0.3, 0.02), Vector3(0, 0.83, 0.5), Color("f3dcae"), 0.005)
		for side: float in [-1.0, 1.0]:
			kit.at(Vector3(side * 0.66, 0.93, 0), Basis(Vector3.BACK, side * -0.6)).box(Vector3(0.3, 0.03, 0.96), Vector3.ZERO, CARD.lightened(0.15), 0.01).at(Vector3.ZERO)
			for y: float in [0.0, 0.08]:      # this way up
				kit.box(Vector3(0.06, 0.16, 0.02), Vector3(side * 0.06 - 0.36, 0.22, 0.505), DARK_WOOD, 0.005)
			kit.at(Vector3(side * 0.05 - 0.36, 0.33, 0.505), Basis(Vector3.BACK, side * 0.8)).box(Vector3(0.18, 0.05, 0.02), Vector3.ZERO, DARK_WOOD, 0.005).at(Vector3.ZERO)
		kit.box(Vector3(0.46, 0.15, 0.03), Vector3(0.12, 0.6, 0.5), INK, 0.01))
	var eyes := _part(on, "egg_box_eyes", Vector3(0.12, 0.6, 0.52), func(kit: LevelKit):
		for side: float in [-1.0, 1.0]:
			kit.ball(0.05, Vector3(side * 0.09, 0, 0), CREAM, 10, Vector3(1, 1, 0.3)), 0.0, 0.8)
	var feet := _part(on, "egg_box_feet", Vector3(0, -0.02, 0), func(kit: LevelKit):
		for side: float in [-1.0, 1.0]:
			kit.post(0.08, 0.2, Vector3(side * 0.25, -0.18, 0.05), Color("5b6fae"), 8).ball(0.14, Vector3(side * 0.25, -0.17, 0.12), RED, 10, Vector3(0.9, 0.6, 1.4)))
	feet.visible = false
	return {"eyes": eyes, "feet": feet}

## A spoon that waits for the right one.
static func _spoon(on: Node3D, prop: EggProp) -> Dictionary:
	Inked.put(prop, "egg_stump", func(kit: LevelKit):
		kit.lathe([[0.0, 0.0, DARK_WOOD], [0.74, 0.0, DARK_WOOD], [0.6, 0.2, WOOD.darkened(0.15)], [0.56, 0.6, WOOD.darkened(0.1)], [0.5, 0.64, CREAM], [0.36, 0.64, WOOD.lightened(0.25)], [0.3, 0.645, CREAM], [0.14, 0.645, WOOD.lightened(0.25)], [0.0, 0.645, CREAM]], 14)
		for i in 5:
			var a := i * TAU / 5.0 + 0.3
			kit.ball(0.17, LevelPlan.toward(a) * 0.68 + Vector3.UP * 0.05, DARK_WOOD, 8, Vector3(1, 0.7, 1))
		kit.mushroom(0.3, 0.24, Vector3(0.66, 0, 0.36), RED))
	Inked.put(on, "egg_spoon", func(kit: LevelKit):
		kit.lathe([[0.045, 0.1, STEEL], [0.05, 1.2, STEEL], [0.07, 1.5, STEEL]], 10)
		kit.lathe([[0.09, 0.66, GOLD], [0.11, 0.72, GOLD], [0.09, 0.78, GOLD]], 10)
		kit.ball(0.3, Vector3(0, 1.8, 0), STEEL, 18, Vector3(0.86, 1.2, 0.3)).ball(0.23, Vector3(0, 1.82, 0.05), Color("9fb2c6"), 16, Vector3(0.86, 1.2, 0.22))
		kit.box(Vector3(0.05, 0.22, 0.03), Vector3(-0.1, 1.9, 0.1), Color.WHITE, 0.01), Vector3.ZERO, 0.03, 0.16)
	return {}

# --- Haunted ----------------------------------------------------------------------------------

## A teapot has tea while the paper fire burns.
static func _tea(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_tea", func(kit: LevelKit):
		kit.lathe([[1.5, 0.0, PLUM], [1.5, 0.05, PLUM], [1.3, 0.055, PINK], [1.15, 0.055, PLUM], [0.0, 0.055, PLUM]], 24)
		# The armchair.
		kit.box(Vector3(1.15, 0.45, 0.95), Vector3(-0.35, 0.3, -0.1), TEAL.darkened(0.2), 0.12).box(Vector3(1.15, 1.35, 0.28), Vector3(-0.35, 0.85, -0.55), TEAL, 0.12)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.24, 0.72, 0.95), Vector3(-0.35 + side * 0.58, 0.42, -0.08), TEAL, 0.1)
		# The teapot, very much at ease.
		var pot := CREAM
		kit.lathe([[0.0, 0.52, pot], [0.26, 0.52, pot], [0.4, 0.7, pot], [0.42, 0.88, PINK], [0.41, 0.95, pot], [0.3, 1.13, pot], [0.32, 1.15, PINK], [0.2, 1.25, PINK], [0.0, 1.28, PINK]], 18, Vector3(-0.35, 0, 0.05))
		kit.ball(0.07, Vector3(-0.35, 1.32, 0.05), GOLD, 10)
		kit.at(Vector3(-0.78, 0.9, 0.08), Basis(Vector3.BACK, 0.75)).lathe([[0.12, -0.2, pot], [0.06, 0.2, pot], [0.08, 0.24, pot]], 10).at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.1, 0.035, 0.03), Vector3(-0.35 + side * 0.13, 0.9, 0.46), INK, 0.01)      # eyes shut, all good
			kit.ball(0.05, Vector3(-0.35 + side * 0.22, 0.82, 0.43), PINK, 8, Vector3(1, 0.7, 0.4))
			kit.ball(0.11, Vector3(-0.35 + side * 0.17, 0.55, 0.45), PLUM, 10, Vector3(0.9, 1, 1.2))
		kit.box(Vector3(0.12, 0.03, 0.03), Vector3(-0.35, 0.81, 0.47), INK, 0.01)
		kit.lathe([[0.3, 0.06, DARK_WOOD], [0.06, 0.12, DARK_WOOD], [0.06, 0.55, DARK_WOOD], [0.36, 0.58, WOOD], [0.36, 0.64, WOOD], [0.0, 0.64, WOOD]], 14, Vector3(0.7, 0, 0.35)))
	var flames := []
	for i in 7:
		var a := LevelPlan.UP - GameCamera.YAW + (i - 3) * 0.52
		var tall: float = [0.9, 1.3, 1.0, 1.5, 1.1, 1.4, 0.8][i]
		flames.append(_part(on, "egg_flame_%d" % i, LevelPlan.toward(a) * 1.35, func(kit: LevelKit):
			for layer: Array in [[1.0, Color("ff7a45"), 0.0], [0.62, GOLD, 0.05]]:
				var s: float = layer[0]
				_flame(kit, tall * s, 0.42 * s, layer[1], layer[2]), 0.025, 0.45))
	var cup := _part(on, "egg_cup", Vector3(0.12, 1.02, 0.42), func(kit: LevelKit):
		kit.lathe([[0.0, -0.09, CREAM], [0.07, -0.09, CREAM], [0.12, 0.06, PINK], [0.1, 0.06, Color("a9603a")], [0.0, 0.05, Color("a9603a")]], 12))
	_sign(on, "egg_tea_sign", Vector3(1.05, 0.95, 0.75), Vector2(1.15, 0.6), ["A little", "warm today."])
	return {"flames": flames, "cup": cup}

## A paper flame, as thick as cardboard.
static func _flame(kit: LevelKit, tall: float, wide: float, color: Color, ahead: float) -> void:
	var edge := [Vector2(-0.6, 0), Vector2(-1, 0.3), Vector2(-0.75, 0.55), Vector2(-0.8, 0.8), Vector2(-0.25, 0.6), Vector2(0.1, 1.0), Vector2(0.4, 0.55), Vector2(0.75, 0.7), Vector2(1, 0.3), Vector2(0.6, 0)]
	var points := PackedVector2Array(edge.map(func(p): return p * Vector2(wide, tall)))
	kit.at(Vector3(0, 0.02, ahead), Basis(Vector3.UP, PI / 2))
	FutureToy.slab(kit, points, -0.04, 0.04, color, color.darkened(0.1))
	kit.at(Vector3.ZERO)

## A chest like any other. Nearly.
static func _biter(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_biter", func(kit: LevelKit): biter_box(kit))
	var lid := _part(on, "egg_biter_lid", Vector3(0, 0.62, -0.42), func(kit: LevelKit): biter_lid(kit))
	var tongue := _part(on, "egg_tongue", Vector3(0.1, 0.6, 0.36), func(kit: LevelKit):
		kit.box(Vector3(0.34, 0.05, 0.5), Vector3.ZERO, PINK, 0.02).ball(0.17, Vector3(0, 0, 0.25), PINK, 12, Vector3(1, 0.17, 0.8)), 0.02)
	return {"lid": lid, "tongue": tongue}

static func biter_box(kit: LevelKit) -> void:
	kit.box(Vector3(1.3, 0.6, 0.86), Vector3(0, 0.32, 0), Color("a9603a"), 0.05)
	for x: float in [-0.5, 0.5]:
		kit.box(Vector3(0.16, 0.64, 0.92), Vector3(x, 0.32, 0), GOLD, 0.03)
	kit.box(Vector3(1.14, 0.03, 0.7), Vector3(0, 0.62, 0), Color("6b1f3f"), 0.01)

static func biter_lid(kit: LevelKit) -> void:
	kit.box(Vector3(1.34, 0.3, 0.9), Vector3(0, 0.17, 0.42), Color("c1703f"), 0.12)
	for x: float in [-0.5, 0.5]:
		kit.box(Vector3(0.17, 0.33, 0.95), Vector3(x, 0.17, 0.42), GOLD, 0.05)
	kit.box(Vector3(0.24, 0.26, 0.1), Vector3(0, 0.06, 0.88), GOLD, 0.04).ball(0.045, Vector3(0, 0.06, 0.94), INK, 8)

## An old set, and somebody inside who knows one dance.
static func _tv(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_tv", func(kit: LevelKit):
		kit.box(Vector3(1.5, 0.5, 0.75), Vector3(0, 0.32, 0), DARK_WOOD, 0.05)
		for x: float in [-0.35, 0.35]:
			kit.box(Vector3(0.62, 0.34, 0.03), Vector3(x, 0.32, 0.38), WOOD, 0.02).ball(0.045, Vector3(x * 0.4, 0.32, 0.42), GOLD, 8)
		kit.box(Vector3(1.4, 1.15, 0.7), Vector3(0, 1.2, 0), Color("d9764a"), 0.12)
		kit.box(Vector3(1.02, 0.88, 0.06), Vector3(-0.12, 1.2, 0.35), INK, 0.12)
		for y: float in [1.45, 1.2]:
			kit.at(Vector3(0.53, y, 0.37), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.09, -0.02, CREAM], [0.09, 0.05, CREAM], [0.0, 0.05, CREAM]], 10).at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			kit.at(Vector3(0, 1.75, 0), Basis(Vector3.BACK, side * -0.5)).post(0.025, 0.8, Vector3.ZERO, STEEL, 6).ball(0.06, Vector3(0, 0.82, 0), RED, 8).at(Vector3.ZERO))
	var light := _part(on, "egg_tv_light", Vector3(-0.12, 1.2, 0.4), func(kit: LevelKit):
		kit.box(Vector3(0.94, 0.8, 0.02), Vector3.ZERO, Color("8fe8dc"), 0.09), 0.0, 0.9)
	var bones := _part(on, "egg_bones", Vector3(0, 1.3, 0.47), func(kit: LevelKit):
		kit.ball(0.13, Vector3(0, 0.12, 0), CREAM, 12, Vector3(1.1, 1, 0.5))
		for side: float in [-1.0, 1.0]:
			kit.ball(0.035, Vector3(side * 0.055, 0.12, 0.06), INK, 8, Vector3(1, 1.2, 0.4))
		kit.box(Vector3(0.05, 0.3, 0.05), Vector3(0, -0.12, 0), CREAM, 0.01)
		for y: float in [-0.05, -0.13]:
			kit.box(Vector3(0.2, 0.04, 0.05), Vector3(0, y, 0), CREAM, 0.01)
		kit.box(Vector3(0.14, 0.06, 0.06), Vector3(0, -0.26, 0), CREAM, 0.02), 0.012, 0.3)
	bones.scale = Vector3.ONE * 0.86
	var out := {"light": light, "bones": bones}
	for side: float in [-1.0, 1.0]:
		out["arm%d" % side] = _part(bones, "egg_bone_arm", Vector3(side * 0.09, -0.04, 0), func(kit: LevelKit):
			kit.box(Vector3(0.045, 0.24, 0.045), Vector3(0, -0.12, 0), CREAM, 0.01).ball(0.04, Vector3(0, -0.24, 0), CREAM, 8), 0.012, 0.3)
		out["leg%d" % side] = _part(bones, "egg_bone_arm", Vector3(side * 0.05, -0.26, 0), Callable(), 0.012, 0.3)
	return out

# --- Neon -------------------------------------------------------------------------------------

## A place kept free for somebody enormous.
static func _parking(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_parking", func(kit: LevelKit):
		for x: float in [-1.45, 1.45]:
			kit.box(Vector3(0.14, 0.04, 2.9), Vector3(x, 0.03, 0), GOLD, 0.01)
		kit.box(Vector3(3.04, 0.04, 0.14), Vector3(0, 0.03, -1.45), GOLD, 0.01)
		# The footprint of the last guest.
		var deep := Color("4a4568")
		kit.box(Vector3(1.0, 0.03, 0.8), Vector3(0, 0.025, 0.5), deep, 0.01)
		for x: float in [-0.42, 0.0, 0.42]:
			kit.box(Vector3(0.32, 0.03, 0.9), Vector3(x, 0.025, -0.45), deep, 0.01)
		for z: float in [0.3, 0.5, 0.7]:
			kit.box(Vector3(0.8, 0.035, 0.06), Vector3(0, 0.028, z), deep.lightened(0.18), 0.01), Vector3.ZERO, 0.02, 0.2)
	_sign(on, "egg_parking_sign", Vector3(-1.05, 1.5, -1.3), Vector2(1.7, 0.8), ["Reserved for", "giant robots"])
	return {}

## Orla Bellows: a doll with a concertina for a skirt and a gramophone horn for a hat.
static func _stage(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_stage", func(kit: LevelKit):
		kit.lathe([[1.45, 0.0, PLUM], [1.45, 0.34, [PLUM, Color("a85a90")]], [1.5, 0.36, GOLD], [1.5, 0.46, GOLD], [1.36, 0.5, CREAM], [0.9, 0.5, Color("ffd9c4")], [0.0, 0.5, Color("ffd9c4")]], 24)
		for i in 9:      # little lamps along the edge
			kit.ball(0.07, LevelPlan.toward((i - 4) * 0.3) * 1.5 + Vector3.UP * 0.41, Color("fff6df"), 8), Vector3.ZERO, 0.03, 0.2)
	var doll := Node3D.new()
	on.add_child(doll)
	var out := {"doll": doll, "fans": [], "sticks": []}
	var skin := Color("ffdcb8")
	var coral := Color("ff8a6b")
	Inked.put(doll, "egg_orla", func(kit: LevelKit):
		for side: float in [-1.0, 1.0]:
			kit.post(0.075, 0.42, Vector3(side * 0.14, 0, 0), CREAM, 8).ball(0.12, Vector3(side * 0.14, 0.05, 0.05), PLUM, 10, Vector3(0.9, 0.7, 1.3))
		kit.lathe([[0.2, 0.84, coral], [0.24, 0.95, coral], [0.17, 1.14, CREAM], [0.08, 1.2, skin], [0.08, 1.26, skin]], 14)      # blouse and neck
		kit.ball(0.075, Vector3(0, 1.1, 0.17), GOLD, 8, Vector3(1, 1, 0.5))
		kit.ball(0.33, Vector3(0, 1.5, 0), skin, 18, Vector3(1, 0.95, 0.94))
		# A short bob in the shape of a bell, with a straight fringe.
		kit.lathe([[0.31, 1.22, PLUM], [0.42, 1.24, PLUM], [0.4, 1.42, PLUM], [0.37, 1.62, PLUM.lightened(0.08)], [0.26, 1.8, PLUM.lightened(0.08)], [0.0, 1.87, PLUM.lightened(0.08)]], 18, Vector3(0, 0, -0.09))
		kit.box(Vector3(0.56, 0.15, 0.12), Vector3(0, 1.7, 0.25), PLUM.lightened(0.05), 0.05)
		for side: float in [-1.0, 1.0]:
			kit.ball(0.05, Vector3(side * 0.13, 1.5, 0.3), INK, 10, Vector3(0.85, 1.35, 0.4)).ball(0.018, Vector3(side * 0.13 + 0.015, 1.53, 0.325), Color.WHITE, 6)
			kit.ball(0.05, Vector3(side * 0.22, 1.41, 0.26), Color("ff9e8a"), 8, Vector3(1, 0.6, 0.4))
		# The horn, tilted like a small hat.
		kit.at(Vector3(0.14, 1.82, 0.02), Basis(Vector3.BACK, -0.45)).lathe([[0.05, 0.0, GOLD], [0.06, 0.1, GOLD], [0.11, 0.2, GOLD], [0.24, 0.3, GOLD.lightened(0.15)], [0.2, 0.28, coral], [0.0, 0.14, coral]], 14).at(Vector3.ZERO), Vector3.ZERO, 0.022, 0.12)
	out.skirt = _part(doll, "egg_orla_skirt", Vector3(0, 0.62, 0), func(kit: LevelKit):
		var rows := []
		for i in 9:
			rows.append([(0.5 if i % 2 == 0 else 0.4) - i * 0.027, -0.3 + i * 0.068, CREAM if i % 2 == 0 else coral])
		rows.push_front([0.3, -0.28, coral])
		rows.append([0.0, 0.26, coral])
		kit.lathe(rows, 18), 0.022, 0.12)
	out.mouth = _part(doll, "egg_orla_mouth", Vector3(0, 1.38, 0.3), func(kit: LevelKit):
		kit.ball(0.06, Vector3.ZERO, Color("b03a52"), 10, Vector3(1, 0.9, 0.35)), 0.0)
	for side: float in [-1.0, 1.0]:
		out["arm%d" % side] = _part(doll, "egg_orla_arm", Vector3(side * 0.2, 1.08, 0), func(kit: LevelKit):
			kit.at(Vector3.ZERO, Basis(Vector3.RIGHT, PI)).post(0.055, 0.34, Vector3.ZERO, CREAM, 8).at(Vector3.ZERO).ball(0.08, Vector3(0, -0.38, 0), skin, 10), 0.022, 0.12)
	var key := Toy.wind_up_key(GOLD)
	key.position = Vector3(0, 1.0, -0.42)
	doll.add_child(key)
	out.key = key
	# Her audience: pegs with light sticks.
	for i in 7:
		var a := (i - 3) * 0.36
		var color: Color = [TEAL, RED, SKY, GOLD, PINK, Color("8be36a"), Color("b98ae0")][i]
		var fan := _part(on, "egg_fan_%d" % i, LevelPlan.toward(a) * (2.15 + 0.18 * (i % 2)), func(kit: LevelKit):
			kit.lathe([[0.0, 0.0, color], [0.17, 0.0, color], [0.12, 0.36, color]], 12).ball(0.14, Vector3(0, 0.46, 0), color.lightened(0.15), 12), 0.022)
		out.fans.append(fan)
		out.sticks.append(_part(fan, "egg_stick_%d" % (i % 3), Vector3(0.17, 0.3, 0), func(kit: LevelKit):
			kit.post(0.028, 0.14, Vector3.ZERO, CREAM, 6).post(0.036, 0.34, Vector3(0, 0.13, 0), [Color("fff48a"), Color("ff9ed0"), Color("9ef0ff")][i % 3], 6), 0.014, 1.0))
	return out

## It has been nearly ready for a while.
static func _screen(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_screen", func(kit: LevelKit):
		kit.box(Vector3(1.5, 0.12, 0.8), Vector3(0, 0.7, 0), Color("5b6fae"), 0.04)
		for x: float in [-0.6, 0.6]:
			kit.box(Vector3(0.14, 0.68, 0.6), Vector3(x, 0.34, 0), Color("38406b"), 0.04)
		kit.box(Vector3(1.2, 0.95, 0.62), Vector3(0, 1.28, -0.06), CREAM, 0.1).box(Vector3(0.98, 0.7, 0.04), Vector3(0, 1.32, 0.26), INK, 0.06)
		kit.box(Vector3(0.82, 0.05, 0.24), Vector3(0, 0.79, 0.3), STEEL, 0.02)
		kit.box(Vector3(0.78, 0.16, 0.02), Vector3(0, 1.14, 0.285), Color("38406b"), 0.01))
	var bar := _part(on, "egg_screen_bar", Vector3(-0.37, 1.14, 0.3), func(kit: LevelKit):
		kit.box(Vector3(0.73, 0.11, 0.02), Vector3(0.365, 0, 0), Color("46e8f0"), 0.01), 0.0, 0.8)
	return {"bar": bar, "words": _write(on, "99%", 0.34, 1.0, Vector3(0, 1.45, 0.29), Color("46e8f0"))}

# --- Frozen -----------------------------------------------------------------------------------

## Soup in a snowstorm.
static func _noodles(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_noodles", func(kit: LevelKit):
		kit.box(Vector3(2.0, 0.85, 0.8), Vector3(0, 0.55, -0.2), Color("b5533c"), 0.05).box(Vector3(2.2, 0.1, 1.0), Vector3(0, 1.0, -0.1), WOOD, 0.03)
		for x: float in [-0.95, 0.95]:
			kit.post(0.06, 1.35, Vector3(x, 1.0, -0.5), DARK_WOOD).post(0.06, 1.25, Vector3(x, 1.0, 0.2), DARK_WOOD)
			kit.at(Vector3(x * 1.12, 0.36, -0.2), Basis(Vector3.BACK, PI / 2)).lathe([[0.0, -0.06, DARK_WOOD], [0.36, -0.06, DARK_WOOD], [0.36, 0.06, DARK_WOOD], [0.1, 0.06, GOLD], [0.0, 0.08, GOLD]], 14).at(Vector3.ZERO)
		kit.at(Vector3(0, 2.36, -0.16), Basis(Vector3.RIGHT, 0.16)).box(Vector3(2.5, 0.14, 1.3), Vector3.ZERO, Color("4f6d9e"), 0.05).box(Vector3(2.4, 0.12, 1.15), Vector3(0, 0.11, -0.02), Color.WHITE, 0.06).at(Vector3.ZERO)
		for i in 4:      # a curtain in four strips
			kit.box(Vector3(0.44, 0.36, 0.03), Vector3(-0.72 + i * 0.48, 2.05, 0.3), RED if i % 2 == 0 else CREAM, 0.01)
		# The bowl, with an egg and a leaf.
		kit.lathe([[0.0, 1.05, CREAM], [0.16, 1.05, CREAM], [0.36, 1.3, TEAL], [0.32, 1.3, Color("f2b45c")], [0.0, 1.27, Color("f2b45c")]], 18, Vector3(0, 0, 0.12))
		kit.ball(0.1, Vector3(0.1, 1.3, 0.2), Color.WHITE, 10, Vector3(1, 0.5, 1)).ball(0.05, Vector3(0.1, 1.34, 0.21), GOLD, 8, Vector3(1, 0.5, 1))
		kit.box(Vector3(0.2, 0.2, 0.03), Vector3(-0.14, 1.36, 0.0), Color("2f6b4a"), 0.01)
		for x: float in [0.0, 0.05]:
			kit.at(Vector3(0.36 + x, 1.33, 0.12), Basis(Vector3.BACK, 1.0)).post(0.014, 0.6, Vector3(0, -0.3, 0), DARK_WOOD, 5).at(Vector3.ZERO)
		for x: float in [-0.6, 0.6]:
			kit.lathe([[0.0, 0.0, DARK_WOOD], [0.18, 0.0, DARK_WOOD], [0.16, 0.45, DARK_WOOD], [0.24, 0.48, RED], [0.24, 0.56, RED], [0.0, 0.58, RED]], 12, Vector3(x, 0, 0.72)))
	_part(on, "egg_lantern", Vector3(1.22, 1.8, 0.3), func(kit: LevelKit):
		kit.lathe([[0.0, -0.24, GOLD], [0.1, -0.24, GOLD], [0.19, -0.1, RED], [0.2, 0.05, RED], [0.1, 0.22, GOLD], [0.0, 0.22, GOLD]], 14), 0.03, 0.5)
	var steam := []
	for i in 2:
		steam.append(_part(on, "egg_steam", Vector3(-0.08 + i * 0.16, 1.72, 0.12), func(kit: LevelKit):
			for k in 4:
				kit.ball(0.07 - k * 0.012, Vector3(sin(k * 1.4) * 0.06, k * 0.09 - 0.14, 0), Color.WHITE, 8), 0.0, 0.5))
	_write(on, "Hot soup", 0.24, 1.7, Vector3(0, 0.6, 0.23), CREAM)
	return {"steam": steam}

## Somebody's treasure, still shut.
static func _mint(on: Node3D, prop: EggProp) -> Dictionary:
	Inked.put(prop, "egg_rope", func(kit: LevelKit):
		kit.lathe([[0.72, 0.0, STEEL], [0.72, 0.18, STEEL], [0.66, 0.22, CREAM], [0.0, 0.22, CREAM]], 18)
		for x: float in [-1.0, 1.0]:
			kit.lathe([[0.0, 0.0, GOLD], [0.18, 0.0, GOLD], [0.05, 0.08, GOLD], [0.045, 0.85, GOLD], [0.1, 0.9, GOLD], [0.0, 1.0, GOLD]], 10, Vector3(x, 0, 0.62))
		for i in 9:
			var t := (i / 8.0) * 2.0 - 1.0
			kit.ball(0.07, Vector3(t * 0.94, 0.20 + t * t * 0.62, 0.62), RED, 8))
	Inked.put(on, "egg_mint", func(kit: LevelKit):
		kit.box(Vector3(0.95, 1.25, 0.55), Vector3(0, 0.86, 0), Color("6a5acd"), 0.03).box(Vector3(0.95, 0.24, 0.58), Vector3(0, 0.37, 0), GOLD, 0.02)
		kit.box(Vector3(0.68, 0.78, 0.02), Vector3(0, 0.94, 0.28), Color("cfeaff"), 0.06)
		# A small hero behind the window.
		kit.ball(0.15, Vector3(0, 1.1, 0.29), Color("ffd2a1"), 12, Vector3(1, 1, 0.3)).box(Vector3(0.26, 0.28, 0.05), Vector3(0, 0.8, 0.3), RED, 0.05)
		for side: float in [-1.0, 1.0]:
			kit.ball(0.022, Vector3(side * 0.05, 1.11, 0.34), INK, 6).box(Vector3(0.08, 0.2, 0.05), Vector3(side * 0.19, 0.84, 0.3), RED, 0.03).box(Vector3(0.09, 0.12, 0.05), Vector3(side * 0.07, 0.62, 0.3), SKY, 0.03)
		kit.box(Vector3(0.32, 0.07, 0.06), Vector3(0, 1.2, 0.3), SKY, 0.02))
	_write(on, "Never opened!", 0.2, 0.82, Vector3(0, 0.37, 0.31))
	return {}

## One more strip of tape around the box.
static func tape(on: Node3D, many: int) -> void:
	for i in many:
		if on.has_node("tape%d" % i):
			continue
		var strip := Node3D.new()
		strip.name = "tape%d" % i
		strip.position.y = 0.86
		strip.rotation.z = [0.7, -0.6, 0.06][i]
		on.add_child(strip)
		Inked.put(strip, "egg_tape", func(kit: LevelKit): kit.box(Vector3(1.24, 0.15, 0.62), Vector3.ZERO, Color("f3dcae"), 0.01), Vector3.ZERO, 0.02)

## A hole, a rod and a lot of patience.
static func _fishing(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_hole", func(kit: LevelKit):
		kit.lathe([[0.75, 0.0, Color.WHITE], [0.62, 0.13, Color.WHITE], [0.48, 0.12, Color("d8f0ff")], [0.44, 0.05, Color("2f5f9e")], [0.0, 0.05, Color("2f5f9e")]], 18)
		kit.at(Vector3(-0.66, 0.05, 0.1), Basis(Vector3.BACK, -0.75)).post(0.035, 1.5, Vector3.ZERO, WOOD, 6).at(Vector3.ZERO)
		kit.box(Vector3(0.012, 1.0, 0.012), Vector3(0.34, 0.62, 0.1), INK, 0.001)
		kit.lathe([[0.0, 0.0, SKY], [0.2, 0.0, SKY], [0.26, 0.36, SKY], [0.28, 0.4, CREAM], [0.22, 0.4, INK], [0.0, 0.34, INK]], 12, Vector3(-0.72, 0, 0.62)))
	var bobber := _part(on, "egg_float", Vector3(0.34, 0.1, 0.1), func(kit: LevelKit):
		kit.ball(0.09, Vector3(0, 0.02, 0), RED, 10).ball(0.085, Vector3(0, -0.02, 0), CREAM, 10), 0.02)
	var boot := _part(on, "egg_boot", Vector3(0, 0.1, 0), func(kit: LevelKit):
		kit.box(Vector3(0.3, 0.52, 0.32), Vector3(0, 0.42, -0.1), Color("8a6a3c"), 0.08).box(Vector3(0.32, 0.26, 0.62), Vector3(0, 0.14, 0.06), Color("8a6a3c"), 0.1)
		kit.box(Vector3(0.34, 0.07, 0.68), Vector3(0, 0.02, 0.06), INK, 0.03).box(Vector3(0.34, 0.1, 0.36), Vector3(0, 0.66, -0.1), CREAM, 0.04)
		kit.ball(0.05, Vector3(0.12, 0.72, 0.02), Color("8be36a"), 6))
	boot.visible = false
	return {"float": bobber, "catch": boot, "rest": Vector3(0.95, 0.04, 0.55)}

# --- Desert -----------------------------------------------------------------------------------

## All of summer, without the sea.
static func _beach(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_beach", func(kit: LevelKit):
		kit.at(Vector3(-0.7, 0, -0.4), Basis(Vector3.BACK, 0.12)).post(0.06, 2.5, Vector3.ZERO, CREAM, 8)
		kit.lathe([[1.35, 1.95, [RED, CREAM]], [1.05, 2.25, [RED, CREAM]], [0.5, 2.48, [RED, CREAM]], [0.0, 2.56, RED]], 12).lathe([[0.0, 2.2, CREAM], [1.33, 1.94, CREAM]], 12).ball(0.09, Vector3(0, 2.6, 0), GOLD, 8).at(Vector3.ZERO)
		for i in 6:
			kit.box(Vector3(0.23, 0.05, 1.7), Vector3(-1.1 + i * 0.22, 0.03, 0.2), SKY if i % 2 == 0 else CREAM, 0.01)
		# The melon and the stick. Nobody has hit it so far.
		kit.lathe([[0.0, 0.0, Color("3fa35a")], [0.2, 0.05, [Color("3fa35a"), Color("23713f")]], [0.34, 0.24, [Color("3fa35a"), Color("23713f")]], [0.34, 0.4, [Color("3fa35a"), Color("23713f")]], [0.2, 0.6, [Color("3fa35a"), Color("23713f")]], [0.0, 0.65, Color("23713f")]], 16, Vector3(0.85, 0.02, 0.45))
		kit.at(Vector3(0.5, 0.07, 0.95), Basis(Vector3.UP, 1.1) * Basis(Vector3.RIGHT, PI / 2)).post(0.05, 1.2, Vector3.ZERO, WOOD, 7).at(Vector3.ZERO)
		kit.box(Vector3(0.62, 0.03, 0.12), Vector3(0.15, 0.03, 0.75), Color.WHITE, 0.01)
		# And a drink with a straw.
		kit.lathe([[0.0, 0.05, GOLD], [0.1, 0.05, GOLD], [0.13, 0.32, GOLD], [0.0, 0.32, Color("ffe9a8")]], 10, Vector3(-0.15, 0, -0.35)).post(0.015, 0.5, Vector3(-0.11, 0.05, -0.35), PINK, 5))
	return {}

## The ground gives up first.
static func _phone(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_phone", func(kit: LevelKit):
		kit.box(Vector3(0.78, 1.5, 0.38), Vector3(0, 0.7, 0), Color("4a5a78"), 0.12).box(Vector3(0.66, 1.36, 0.1), Vector3(0, 0.72, 0.17), Color("6d80a3"), 0.05)
		kit.box(Vector3(0.54, 0.42, 0.04), Vector3(0, 1.06, 0.22), Color("b9d38a"), 0.03)
		kit.post(0.07, 0.36, Vector3(0.26, 1.42, 0), INK, 8)
		for i in 12:
			kit.box(Vector3(0.14, 0.085, 0.05), Vector3(-0.18 + (i % 3) * 0.18, 0.68 - floorf(i / 3.0) * 0.13, 0.23), CREAM, 0.02)
		kit.box(Vector3(0.05, 0.16, 0.02), Vector3(-0.16, 1.02, 0.25), INK, 0.005).box(Vector3(0.05, 0.22, 0.02), Vector3(-0.08, 1.05, 0.25), INK, 0.005).box(Vector3(0.05, 0.28, 0.02), Vector3(0.0, 1.08, 0.25), INK, 0.005))
	return {}

static func crack(on: Node3D, by: int) -> void:
	if by > 3 or on.has_node("crack%d" % by):
		return
	var root := Node3D.new()
	root.name = "crack%d" % by
	on.add_child(root)
	var kit := LevelKit.new()
	for i in 3:
		var a := (by - 1) * 0.7 + i * TAU / 3.0
		var from := LevelPlan.toward(a) * 0.45
		for k in 3:
			var to := from + LevelPlan.toward(a + (0.5 if k % 2 == 0 else -0.5)) * (0.42 - k * 0.06)
			var across := (to - from).cross(Vector3.UP).normalized() * (0.06 - k * 0.016)
			kit.quad(from - across, from + across, to + across * 0.6, to - across * 0.6, Color("6b4630"), Vector3.UP)
			from = to
	kit.node(root, Vector3.UP * 0.035, LevelKit.tinted(true))

## Post for whoever finds it.
static func _bottle(on: Node3D, prop: EggProp) -> Dictionary:
	Inked.put(prop, "egg_sand", func(kit: LevelKit):
		kit.lathe([[0.62, 0.0, Color("e8c07a")], [0.4, 0.12, Color("f0cf90")], [0.0, 0.17, Color("f0cf90")]], 14), Vector3.ZERO, 0.02)
	Inked.put(on, "egg_bottle", func(kit: LevelKit):
		var glass := Color("7fcfae")
		kit.at(Vector3(0, 0.02, 0), Basis(Vector3.BACK, 0.75)).lathe([[0.0, -0.1, glass], [0.19, -0.1, glass], [0.2, 0.34, glass], [0.09, 0.5, glass], [0.085, 0.68, glass.lightened(0.2)], [0.0, 0.68, glass]], 14)
		kit.box(Vector3(0.24, 0.2, 0.05), Vector3(0, 0.2, 0.18), CREAM, 0.02).post(0.07, 0.14, Vector3(0, 0.66, 0), WOOD, 8).at(Vector3.ZERO))
	var letter := _part(prop, "egg_letter", Vector3(0, 0.1, 0), func(kit: LevelKit):
		kit.box(Vector3(0.62, 0.03, 0.46), Vector3.ZERO, CREAM, 0.01)
		for i in 3:
			kit.box(Vector3(0.42 - i * 0.08, 0.02, 0.03), Vector3(-0.03 * i, 0.02, -0.12 + i * 0.1), INK, 0.004)
		kit.ball(0.06, Vector3(0.2, 0.02, 0.14), RED, 8, Vector3(1, 0.5, 1)), 0.02)
	letter.visible = false
	return {"catch": letter, "rest": Vector3(0.55, 0.05, 0.7)}

# --- The kitchen table --------------------------------------------------------------------------

## The short version.
static func _rules(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_rules", func(kit: LevelKit):
		for i in 3:
			var color: Color = [Color("4f6d9e"), RED, Color("3fa35a")][i]
			kit.at(Vector3(0, 0.36 + i * 0.68, 0), Basis(Vector3.UP, [0.1, -0.08, 0.03][i]))
			kit.box(Vector3(1.6, 0.08, 1.1), Vector3(0, -0.29, 0), color, 0.03).box(Vector3(1.6, 0.08, 1.1), Vector3(0, 0.29, 0), color, 0.03)
			kit.box(Vector3(1.5, 0.5, 0.98), Vector3(0, 0, -0.03), CREAM, 0.02).box(Vector3(1.6, 0.62, 0.1), Vector3(0, 0, 0.51), color, 0.04)
			kit.box(Vector3(1.6, 0.05, 0.02), Vector3(0, 0.21, 0.565), GOLD, 0.01)
		kit.at(Vector3.ZERO).box(Vector3(0.10, 0.5, 0.03), Vector3(0.69, 1.4, 0.62), PINK, 0.01))
	for i in 3:
		var yaw: float = [0.03, -0.08, 0.1][i]
		_write(on, ["The short rules", "More rules", "Except when"][i], 0.26, 1.2, Vector3(0, 1.7 - i * 0.68, 0) + Vector3(0, 0, 0.59).rotated(Vector3.UP, yaw), CREAM).rotation.y = yaw
	return {}

## It went all the way across. The hat came with it.
static func _pawn(on: Node3D, prop: EggProp) -> Dictionary:
	Inked.put(prop, "egg_tiles", func(kit: LevelKit):
		for i in 4:
			kit.box(Vector3(0.94, 0.05, 0.94), Vector3(0, 0.03, i * 0.95), CREAM if i % 2 == 0 else PLUM, 0.02), Vector3.ZERO, 0.02)
	Inked.put(on, "egg_pawn", func(kit: LevelKit):
		var ivory := Color("ffe9c4")
		kit.lathe([[0.0, 0.05, ivory], [0.42, 0.05, ivory], [0.42, 0.18, ivory], [0.32, 0.26, ivory], [0.2, 0.5, ivory], [0.15, 0.82, ivory], [0.27, 0.88, ivory], [0.27, 0.94, ivory], [0.0, 0.96, ivory]], 18)
		kit.ball(0.27, Vector3(0, 1.16, 0), ivory, 18)
		for side: float in [-1.0, 1.0]:
			kit.ball(0.04, Vector3(side * 0.1, 1.14, 0.25), INK, 8, Vector3(1, 1.4, 0.4)).ball(0.045, Vector3(side * 0.18, 1.06, 0.2), PINK, 8, Vector3(1, 0.6, 0.4))
		# A paper crown, two sizes too big, over one eye nearly.
		kit.at(Vector3(0.03, 1.27, 0), Basis(Vector3.BACK, -0.2)).lathe([[0.36, 0.0, GOLD], [0.38, 0.2, GOLD]], 14).lathe([[0.34, 0.0, GOLD.darkened(0.2)], [0.36, 0.2, GOLD.darkened(0.2)]], 14)
		for i in 7:
			var a := TAU * i / 7.0
			var out := LevelPlan.toward(a)
			var side := out.cross(Vector3.UP) * 0.15
			for way: float in [1.0, -1.0]:
				kit.tri(out * 0.38 + Vector3.UP * 0.19 - side, out * 0.38 + Vector3.UP * 0.19 + side, out * 0.42 + Vector3.UP * 0.42, GOLD, out * way)
			kit.ball(0.04, out * 0.42 + Vector3.UP * 0.43, RED, 6)
		kit.at(Vector3.ZERO))
	return {}

## It was under the rug.
static func _piece(on: Node3D, prop: EggProp) -> Dictionary:
	Inked.put(prop, "egg_rug", func(kit: LevelKit):
		kit.box(Vector3(1.7, 0.05, 1.2), Vector3(0, 0.03, 0), TEAL, 0.02).box(Vector3(1.4, 0.055, 0.9), Vector3(0, 0.032, 0), CREAM, 0.02).box(Vector3(1.2, 0.06, 0.7), Vector3(0, 0.034, 0), PINK, 0.02)
		for x: float in [-0.9, 0.9]:
			for i in 6:
				kit.box(Vector3(0.14, 0.03, 0.05), Vector3(x, 0.02, -0.5 + i * 0.2), CREAM, 0.01), Vector3.ZERO, 0.02)
	Inked.put(on, "egg_bump", func(kit: LevelKit):
		kit.ball(0.4, Vector3(0, 0.02, 0), PINK, 14, Vector3(1, 0.36, 0.8)), Vector3.ZERO, 0.015)
	var found := _part(prop, "egg_jigsaw", Vector3(0, 0.1, 0), func(kit: LevelKit):
		kit.box(Vector3(0.6, 0.1, 0.6), Vector3.ZERO, SKY, 0.02).ball(0.14, Vector3(0.36, 0, 0), SKY, 12, Vector3(1, 0.36, 1)).ball(0.14, Vector3(0, 0, 0.36), SKY, 12, Vector3(1, 0.36, 1))
		kit.ball(0.13, Vector3(-0.24, 0.02, 0), PLUM, 12, Vector3(1, 0.36, 1)).ball(0.1, Vector3(0.08, 0.05, -0.1), CREAM, 10, Vector3(1.5, 0.1, 0.9)))
	found.visible = false
	return {"catch": found, "rest": Vector3(0.95, 0.12, 0.65)}

# --- The die ------------------------------------------------------------------------------------

static var _faces := []        ## [middle, up on the face] of every side

static func _corners() -> Array:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var out := []
	for p in [[0, 1, t], [0, -1, t], [0, 1, -t], [0, -1, -t], [1, t, 0], [-1, t, 0], [1, -t, 0], [-1, -t, 0], [t, 0, 1], [-t, 0, 1], [t, 0, -1], [-t, 0, -1]]:
		out.append(Vector3(p[0], p[1], p[2]).normalized())
	return out

static func _die(on: Node3D, _prop: EggProp) -> Dictionary:
	var die := Node3D.new()
	die.position.y = DIE
	on.add_child(die)
	Inked.put(die, "egg_die", func(kit: LevelKit): _die_shape(kit, 1.0), Vector3.ZERO, 0.035, 0.1)
	if _faces.is_empty():
		_die_shape(LevelKit.new(), 1.0)
	for i in _faces.size():
		var number := letters(str(i + 1) + ("." if i + 1 in [6, 9] else ""), 0.34, 0.5, CREAM)
		var up: Vector3 = _faces[i][1]
		var out: Vector3 = _faces[i][0].normalized()
		number.transform = Transform3D(Basis(up.cross(out), up, out), _faces[i][0] * 1.01)
		die.add_child(number)
	die.quaternion = Quaternion(Vector3(0.3, 0.8, 0.5).normalized(), 0.7)
	return {"die": die}

static func _die_shape(kit: LevelKit, size: float) -> void:
	var c := _corners()
	var edge: float = c[0].distance_to(c[1])
	var found := []
	for a in 12:
		for b in range(a + 1, 12):
			for d in range(b + 1, 12):
				if absf(c[a].distance_to(c[b]) - edge) < 0.01 and absf(c[a].distance_to(c[d]) - edge) < 0.01 and absf(c[b].distance_to(c[d]) - edge) < 0.01:
					var middle: Vector3 = (c[a] + c[b] + c[d]) / 3.0 * size
					found.append([middle, (c[a] * size - middle).normalized()])
					kit.tri(c[a] * size, c[b] * size, c[d] * size, PLUM if found.size() % 2 else PLUM.lightened(0.12), middle)
	_faces = found

## How the die must lie so that this number looks `toward` somebody, the right way up.
static func face_up(number: int, toward: Vector3) -> Basis:
	var face: Array = _faces[number - 1]
	var out: Vector3 = face[0].normalized()
	var from := Basis(face[1].cross(out), face[1], out)
	var up := (Vector3.UP - toward * toward.y).normalized()
	return Basis(up.cross(toward), up, toward) * from.inverse()
