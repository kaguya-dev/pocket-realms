class_name StoryProps
## Things the story needs: the Great Key and its pieces, Tic's phone, cups, a crank, small snow globes.
## Shapes are joined into one mesh each and built once.

const BRASS := Color("ffc53d")
const DEEP := Color("d98a2b")
const INK := Color("3b2140")
const CREAM := Color("fff0d2")
const RED := Color("e2574c")
const TEAL := Color("2bb8ae")
const WOOD := Color("c07a3d")
const WOOL := Color("f2b632")

const PIECES := ["handle", "stem", "collar", "teeth", "heart"]      ## in the order of the road
## Where each piece sits in the whole key, which stands on its teeth and is 3.3 tall.
const SPOTS := {"handle": Vector3(0, 2.62, 0), "stem": Vector3(0, 0.95, 0), "teeth": Vector3(0.3, 0.42, 0), "collar": Vector3(0, 1.9, 0), "heart": Vector3(0, 2.5, 0)}

static var _paints := {}

## Vertex colours with an ink line around them, shared by everything that asks for the same.
static func clay(line := 0.03, glow := 0.0) -> ShaderMaterial:
	var key := [line, glow]
	if not _paints.has(key):
		var mat := LevelKit.tinted(false, 0.0, glow, 0.8).duplicate() as ShaderMaterial
		if line > 0.0:
			var ink := ShaderMaterial.new()
			ink.shader = Toy.OUTLINE
			ink.set_shader_parameter("width", line)
			mat.next_pass = ink
		_paints[key] = CraftThings.plain(mat) if line > 0.0 else mat
	return _paints[key]

static func put(parent: Node3D, key: String, build: Callable, pos := Vector3.ZERO, line := 0.03, glow := 0.0) -> MeshInstance3D:
	return HauntedKit.put(parent, HauntedKit.once("story_" + key, func():
		var kit := HauntedKit.new()
		build.call(kit)
		return kit.mesh()), clay(line, glow), pos)

# --- The Great Key ------------------------------------------------------------------------------------

## One piece, its middle in the middle.
static func piece(parent: Node3D, which: String, pos := Vector3.ZERO) -> MeshInstance3D:
	return put(parent, "key_" + which, _shape.bind(which), pos, 0.03, 0.12)

static func _shape(kit: HauntedKit, which: String) -> void:
	var up := Vector3(PI / 2, 0, 0)
	match which:
		"handle":
			for side: float in [-1.0, 1.0]:
				kit.ring(0.46, 0.13, BRASS, Vector3(side * 0.62, 0.1, 0), up)
				kit.ball(0.13, DEEP, Vector3(side * 1.18, 0.1, 0))
			kit.ring(0.27, 0.1, DEEP, Vector3(0, -0.12, 0), up)
			kit.ball(0.15, BRASS, Vector3(0, 0.24, 0), Vector3(1, 0.8, 1))
			kit.tube(0.2, 0.16, 0.26, BRASS, Vector3(0, -0.5, 0))
		"stem":
			kit.tube(0.15, 0.15, 1.8, BRASS)
			for y: float in [-0.55, 0.05, 0.65]:
				kit.ring(0.16, 0.05, DEEP, Vector3(0, y, 0))
		"teeth":
			kit.box(Vector3(0.5, 0.78, 0.17), BRASS, Vector3(0.05, 0, 0))
			for y: float in [-0.28, 0.02, 0.31]:
				kit.box(Vector3(0.3, 0.17, 0.17), BRASS, Vector3(0.4, y, 0))
			kit.box(Vector3(0.2, 0.44, 0.2), DEEP, Vector3(0.04, 0, 0))
		"collar":
			kit.tube(0.34, 0.34, 0.16, DEEP)
			kit.ring(0.33, 0.07, BRASS, Vector3(0, 0.1, 0))
			kit.ring(0.33, 0.07, BRASS, Vector3(0, -0.1, 0))
			for i in 6:
				kit.ball(0.065, CREAM, Vector3(sin(i * TAU / 6.0), 0, cos(i * TAU / 6.0)) * 0.35)
		"heart":
			for i in 8:
				kit.box(Vector3(0.1, 0.12, 0.14), DEEP, Vector3(sin(i * TAU / 8.0), cos(i * TAU / 8.0), 0) * 0.2, Vector3(0, 0, -i * TAU / 8.0))
			kit.tube(0.19, 0.19, 0.16, BRASS, Vector3.ZERO, up)
			kit.ball(0.13, Color("ff5a6e"), Vector3(0, 0, 0.07), Vector3(1, 1, 0.7))

## Something neither from the key nor from here: a die-shaped bead on a ring.
static func odd_piece(parent: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	return put(parent, "odd", func(kit: HauntedKit):
		kit.ring(0.4, 0.09, Color("9aa7c8"), Vector3.ZERO, Vector3(PI / 2, 0, 0))
		kit.box(Vector3.ONE * 0.36, Color("5b4a86"), Vector3.ZERO, Vector3(0.6, 0.78, 0))
		kit.ball(0.09, CREAM, Vector3(0, 0.52, 0)), pos, 0.03, 0.12)

## A page about a clock. Its left edge is torn, and somebody was in a hurry.
static func torn_page(parent: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	return put(parent, "torn_page", func(kit: HauntedKit):
		var up := Vector3(PI / 2, 0, 0)
		kit.box(Vector3(0.82, 1.2, 0.05), CREAM, Vector3(0.05, 0, 0))
		for i in 6:
			kit.box(Vector3(0.17, 0.17, 0.05), CREAM, Vector3(-0.36 - 0.03 * (i % 2), -0.5 + i * 0.2, 0), Vector3(0, 0, PI / 4.0 + 0.2 * (i % 3)))
		for z: float in [0.03, -0.03]:       # it turns, so both sides are printed
			kit.ring(0.25, 0.035, DEEP, Vector3(0.06, 0.24, z), up)
			kit.box(Vector3(0.035, 0.2, 0.03), INK, Vector3(0.06, 0.32, z))
			kit.box(Vector3(0.14, 0.035, 0.03), INK, Vector3(0.12 if z > 0.0 else 0.0, 0.24, z))
			for i in 3:
				kit.box(Vector3(0.6 - 0.16 * (i / 2), 0.045, 0.02), Color("b9a07c"), Vector3(0.06 - 0.08 * (i / 2), -0.16 - i * 0.13, z)), pos, 0.03, 0.12)

## The piece a world guards, whichever it is.
static func piece_of(parent: Node3D, world_id: String, pos := Vector3.ZERO) -> MeshInstance3D:
	var at := Story.key_worlds().find(world_id)
	if world_id == "library":
		return torn_page(parent, pos)
	if world_id == "circus":
		return playbill(parent, pos)
	return piece(parent, PIECES[at], pos) if at >= 0 and at < PIECES.size() else odd_piece(parent, pos)

## A playbill: a tent, a star, three names, and one that somebody has painted over.
static func playbill(parent: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	return put(parent, "playbill", func(kit: HauntedKit):
		kit.box(Vector3(0.86, 1.24, 0.05), CREAM)
		for z: float in [-0.03, 0.03]:
			for x: float in [-0.38, 0.38]: kit.box(Vector3(0.035, 1.14, 0.03), RED, Vector3(x, 0, z))
			for y: float in [-0.57, 0.57]: kit.box(Vector3(0.79, 0.035, 0.03), RED, Vector3(0, y, z))
			kit.tube(0.27, 0.0, 0.24, RED, Vector3(0, 0.4, z), Vector3.ZERO, Vector3(1, 1, 0.08)).box(Vector3(0.44, 0.17, 0.03), BRASS, Vector3(0, 0.2, z)).box(Vector3(0.1, 0.17, 0.04), INK, Vector3(0, 0.2, z))
			for i in 2: kit.box(Vector3(0.52 - 0.12 * i, 0.05, 0.02), Color("b9a07c"), Vector3(0, -0.02 - i * 0.11, z))
			kit.ball(0.3, INK, Vector3(0.02, -0.29, z), Vector3(1.0, 0.22, 0.06), Vector3(0, 0, 0.06)).box(Vector3(0.44, 0.05, 0.02), Color("b9a07c"), Vector3(0, -0.45, z)), pos, 0.03, 0.12)

## Every piece in its place. Returns them by name.
static func whole_key(parent: Node3D) -> Dictionary:
	var out := {}
	for which in PIECES:
		out[which] = piece(parent, which, SPOTS[which])
	return out

# --- Tic's phone ----------------------------------------------------------------------------------------

## A tin can on a long string, with an owl scratched into the label. Its opening looks toward +Z.
static func phone(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	put(root, "phone", func(kit: HauntedKit):
		var up := Vector3(PI / 2, 0, 0)
		var tin := Color("c9d6e2")
		kit.tube(0.42, 0.42, 0.95, RED, Vector3.ZERO, up)
		for z: float in [-0.46, -0.3, 0.3, 0.46]:
			kit.ring(0.42, 0.035, tin, Vector3(0, 0, z), up)
		kit.tube(0.37, 0.37, 0.06, Color("4a2a4e"), Vector3(0, 0, 0.46), up)
		kit.tube(0.14, 0.14, 0.05, tin.darkened(0.35), Vector3(0, 0, 0.47), up)      # the hole the voice comes from
		kit.ball(0.07, CREAM, Vector3(0, 0.45, 0)))
	var owl := put(root, "phone_owl", func(kit: HauntedKit):
		for side: float in [-1.0, 1.0]:
			kit.ring(0.09, 0.022, CREAM, Vector3(side * 0.11, 0.05, 0), Vector3(PI / 2, 0, 0))
			kit.ball(0.03, CREAM, Vector3(side * 0.11, 0.05, 0))
			kit.tube(0.02, 0.05, 0.12, CREAM, Vector3(side * 0.17, 0.2, 0), Vector3(0, 0, -side * 0.4))
		kit.tube(0.045, 0.0, 0.09, BRASS, Vector3(0, -0.07, 0), Vector3(PI, 0, 0)), Vector3(0.435, 0, 0), 0.0)
	owl.rotation.y = PI / 2
	put(root, "string", func(kit: HauntedKit): kit.tube(0.022, 0.022, 14.0, CREAM, Vector3(0, 7.5, 0)), Vector3.ZERO, 0.0)
	return root

# --- Arena ----------------------------------------------------------------------------------------------

## A small round table with a cushion, for something precious.
static func pedestal(parent: Node3D, color: Color) -> MeshInstance3D:
	return put(parent, "pedestal_" + color.to_html(), func(kit: HauntedKit):
		kit.tube(0.75, 0.7, 0.16, WOOD, Vector3(0, 0.08, 0))
		kit.tube(0.32, 0.24, 0.7, CREAM, Vector3(0, 0.5, 0))
		kit.tube(0.3, 0.62, 0.16, WOOD, Vector3(0, 0.9, 0))
		kit.ball(0.55, color, Vector3(0, 1.05, 0), Vector3(1, 0.34, 1))
		for i in 4:
			kit.ball(0.07, BRASS, Vector3(sin(i * PI / 2 + 0.8) * 0.55, 1.02, cos(i * PI / 2 + 0.8) * 0.55)))

## A round shadow on the floor, for something huge that is still up there.
static func shade(parent: Node3D, radius: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 48
	node.mesh = disc
	node.material_override = Toy.flat(Color(INK, 0.5))
	node.scale = Vector3(radius, 1, radius)
	node.position.y = 0.09
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# --- What Snatchet leaves behind --------------------------------------------------------------------------

## A tin cup, upside down, big enough to hide in.
static func cup(parent: Node3D, color: Color) -> MeshInstance3D:
	return put(parent, "cup_" + color.to_html(), func(kit: HauntedKit):
		kit.tube(1.15, 1.08, 0.24, CREAM, Vector3(0, 0.12, 0))
		kit.tube(1.02, 0.94, 0.62, color, Vector3(0, 0.55, 0))
		kit.tube(0.94, 0.87, 0.4, CREAM, Vector3(0, 1.06, 0))
		kit.tube(0.87, 0.76, 0.72, color, Vector3(0, 1.62, 0))
		kit.tube(0.8, 0.72, 0.14, BRASS, Vector3(0, 2.02, 0))
		for i in 5:
			kit.ball(0.12, BRASS, Vector3(sin(i * TAU / 5.0), 0, cos(i * TAU / 5.0)) * 0.96 + Vector3(0, 0.58, 0), Vector3(1, 1, 1)), Vector3.ZERO, 0.045)

## A little sign where a chest used to be.
static func note(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW - 0.12
	parent.add_child(root)
	put(root, "iou", func(kit: HauntedKit):
		kit.tube(0.09, 0.07, 1.2, WOOD, Vector3(0, 0.6, 0))
		kit.box(Vector3(1.5, 0.95, 0.1), Color("e0a35c"), Vector3(0, 1.25, 0.06), Vector3(-0.1, 0, 0.05))
		kit.box(Vector3(1.28, 0.74, 0.04), Color("fff6df"), Vector3(0, 1.26, 0.13), Vector3(-0.1, 0, 0.02))
		kit.ball(0.06, RED, Vector3(0, 1.58, 0.13))
		for i in 6:      # the ring a chest leaves in the dust
			kit.ball(0.1, Color("e8cba4"), Vector3(sin(i * TAU / 6.0) * 0.8, 0.02, cos(i * TAU / 6.0) * 0.6), Vector3(1.6, 0.4, 1.2)))
	var words := Label3D.new()
	words.text = "I.O.U.\n1 chest"
	words.font = UiKit.title_font()
	words.font_size = 56
	words.modulate = INK
	words.outline_size = 0
	words.pixel_size = 0.0052
	words.line_spacing = -8
	words.position = Vector3(0, 1.26, 0.17)
	words.rotation = Vector3(-0.1, 0, 0.02)
	root.add_child(words)
	return root

## The crank that pulls a bridge back up. The part that turns is called "Wheel".
static func crank(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	put(root, "crank", func(kit: HauntedKit):
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.2, 1.35, 0.5), WOOD, Vector3(side * 0.55, 0.67, 0))
			kit.ball(0.14, BRASS, Vector3(side * 0.55, 1.42, 0))
		kit.box(Vector3(1.6, 0.16, 0.9), WOOD.darkened(0.15), Vector3(0, 0.08, 0)))
	var wheel := put(root, "crank_wheel", func(kit: HauntedKit):
		var flat := Vector3(0, 0, PI / 2)
		kit.tube(0.3, 0.3, 0.86, CREAM, Vector3.ZERO, flat)
		for x: float in [-0.3, -0.1, 0.1, 0.3]:
			kit.ring(0.3, 0.05, DEEP, Vector3(x, 0, 0), flat)
		kit.tube(0.08, 0.08, 1.7, BRASS, Vector3.ZERO, flat)
		kit.box(Vector3(0.12, 0.62, 0.14), RED, Vector3(0.86, 0.26, 0))
		kit.ball(0.15, BRASS, Vector3(1.0, 0.56, 0)), Vector3(0, 1.0, 0))
	wheel.name = "Wheel"
	return root

# --- Small snow globes -------------------------------------------------------------------------------------

const GROUND := {"forest": "8fce5a", "haunted": "7a5a94", "future": "d8e0ff", "frozen": "f4f9ff", "desert": "f2c877", "table": "3f9c7c", "library": "3a7059", "circus": "e3b974"}
const AIR := {"forest": "bfe6ea", "haunted": "5b4a86", "future": "27365f", "frozen": "7fb4e6", "desert": "8fdcd2", "table": "3f6b57", "library": "1f4a52", "circus": "4a2a5c"}

## One of the worlds on a red foot, 2.4 tall. Only a sketch of it: the real ones take long to build.
static func globe(parent: Node3D, world_id: String, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	put(root, "globe_foot", func(kit: HauntedKit):
		kit.tube(1.0, 0.85, 0.2, BRASS, Vector3(0, 0.1, 0))
		kit.tube(0.85, 0.66, 0.36, RED, Vector3(0, 0.36, 0)))
	put(root, "globe_" + world_id, _sketch.bind(world_id), Vector3(0, 1.42, 0), 0.02)
	var air := MeshInstance3D.new()      # seen from the inside, so it lies behind the island
	var back := StandardMaterial3D.new()
	back.albedo_color = Color(AIR.get(world_id, "8fdcd2"))
	back.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back.cull_mode = BaseMaterial3D.CULL_FRONT
	air.mesh = ShopKit.ball(0.94)
	air.material_override = back
	var glass := MeshInstance3D.new()
	glass.mesh = ShopKit.ball(0.98)
	glass.material_override = ShaderMaterial.new()
	glass.material_override.shader = preload("res://shaders/glass.gdshader")
	for ball in [air, glass]:
		ball.position.y = 1.4
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ball)
	return root

## The round stage where the story book plays.
static func stage(parent: Node3D, world_id: String) -> void:
	put(parent, "stage_" + world_id, func(kit: HauntedKit):
		var ground := Color(GROUND.get(world_id, "fff0d2"))
		kit.tube(13.0, 13.0, 0.5, ground, Vector3(0, -0.25, 0))
		kit.tube(9.0, 12.6, 1.6, WOOD, Vector3(0, -1.3, 0))
		kit.ring(13.0, 0.3, BRASS, Vector3(0, -0.2, 0))
		for i in 16:
			kit.ball(0.32, CREAM, Vector3(sin(i * TAU / 16.0), 0.0, cos(i * TAU / 16.0)) * 13.0 + Vector3(0, 0.1, 0)))

static func _sketch(kit: HauntedKit, world_id: String) -> void:
	var ground := Color(GROUND.get(world_id, "fff0d2"))
	kit.tube(0.18, 0.66, 0.44, ground.darkened(0.35), Vector3(0, -0.46, 0))
	kit.tube(0.68, 0.64, 0.1, ground, Vector3(0, -0.2, 0))
	var y := -0.15
	match world_id:
		"forest":
			for tree in [[-0.3, 0.02, 0.27, "5fb84a"], [0.27, -0.1, 0.22, "ff9ecb"], [0.12, 0.26, 0.15, "ffc53d"]]:
				kit.tube(0.05, 0.04, 0.3, WOOD, Vector3(tree[0], y + 0.13, tree[1]))
				kit.ball(tree[2], Color(tree[3]), Vector3(tree[0], y + 0.26 + tree[2], tree[1]))
		"haunted":
			kit.ball(0.27, Color("ff8a2e"), Vector3(0.18, y + 0.2, 0.1), Vector3(1.15, 0.85, 1))
			kit.tube(0.04, 0.03, 0.12, Color("5fa04a"), Vector3(0.18, y + 0.46, 0.1))
			kit.tube(0.06, 0.03, 0.7, INK, Vector3(-0.3, y + 0.3, -0.05), Vector3(0, 0, 0.15))
			for turn: float in [0.9, -0.8]:
				kit.tube(0.035, 0.015, 0.36, INK, Vector3(-0.36 - turn * 0.12, y + 0.58, -0.05), Vector3(0, 0, turn))
		"future":
			for tower in [[-0.34, 0.5, "ff7d66"], [0.0, 0.85, "4fdcff"], [0.32, 0.4, "ffd23f"]]:
				kit.box(Vector3(0.24, tower[1], 0.24), Color("343c86"), Vector3(tower[0], y + tower[1] / 2.0, 0))
				kit.box(Vector3(0.27, 0.07, 0.27), Color(tower[2]), Vector3(tower[0], y + tower[1], 0))
				kit.box(Vector3(0.06, tower[1] * 0.6, 0.27), Color(tower[2]), Vector3(tower[0], y + tower[1] * 0.45, 0))
		"frozen":
			for spire in [[-0.28, 0.42, 0.13], [0.0, 0.66, 0.17], [0.28, 0.42, 0.13]]:
				kit.tube(spire[2], spire[2], spire[1], Color("9fd0f5"), Vector3(spire[0], y + spire[1] / 2.0, 0))
				kit.tube(spire[2] * 1.3, 0.0, 0.3, Color("5fa8e0"), Vector3(spire[0], y + spire[1] + 0.14, 0))
			kit.ball(0.12, Color.WHITE, Vector3(0.36, y + 0.08, 0.32))
		"desert":
			for tower: float in [-0.3, 0.3]:
				kit.tube(0.19, 0.15, 0.46, Color("e8a04e"), Vector3(tower, y + 0.22, 0))
				kit.tube(0.2, 0.0, 0.2, RED, Vector3(tower, y + 0.55, 0))
			kit.box(Vector3(0.5, 0.3, 0.2), Color("e8a04e"), Vector3(0, y + 0.15, 0))
			kit.tube(0.09, 0.09, 0.42, Color("4fa06a"), Vector3(0.48, y + 0.2, 0.22))
		"library":
			for i in 3:
				var cover: Color = LibraryKit.COVERS[[1, 0, 3][i]]
				var at := Vector3(-0.17 + 0.03 * i, y + 0.07 + 0.13 * i, 0.02)
				kit.box(Vector3(0.6 - 0.07 * i, 0.12, 0.44), cover, at, Vector3(0, 0.3 - 0.4 * i, 0)).box(Vector3(0.61 - 0.07 * i, 0.07, 0.42), LibraryKit.PAPER, at + Vector3(0.02, 0, 0.02), Vector3(0, 0.3 - 0.4 * i, 0))
			kit.tube(0.12, 0.1, 0.05, BRASS, Vector3(0.36, y + 0.03, 0.06)).tube(0.022, 0.022, 0.6, BRASS, Vector3(0.36, y + 0.32, 0.06))
			kit.tube(0.2, 0.09, 0.17, Color("56b48a"), Vector3(0.36, y + 0.66, 0.06)).ball(0.08, LibraryKit.GLOW, Vector3(0.36, y + 0.57, 0.06))
		"circus":
			for i in 10:
				var a := TAU * i / 10.0
				kit.tube(0.1, 0.1, 0.3, RED if i % 2 else CREAM, Vector3(sin(a) * 0.3, y + 0.15, cos(a) * 0.3))
			kit.tube(0.46, 0.0, 0.42, RED, Vector3(0, y + 0.5, 0)).tube(0.28, 0.27, 0.05, CREAM, Vector3(0, y + 0.47, 0)).tube(0.015, 0.015, 0.2, CREAM, Vector3(0, y + 0.76, 0)).box(Vector3(0.18, 0.09, 0.02), BRASS, Vector3(0.09, y + 0.82, 0))
			kit.ball(0.11, Color("2ca59c"), Vector3(0.42, y + 0.1, 0.26)).ball(0.1, Color("f083ab"), Vector3(-0.46, y + 0.52, 0.12))
		_:
			kit.box(Vector3.ONE * 0.42, CREAM, Vector3(-0.2, y + 0.22, 0), Vector3(0, 0.5, 0))
			kit.ball(0.05, RED, Vector3(-0.1, y + 0.24, 0.22))
			kit.tube(0.17, 0.08, 0.34, RED, Vector3(0.32, y + 0.17, 0.05))
			kit.ball(0.12, RED, Vector3(0.32, y + 0.42, 0.05))
