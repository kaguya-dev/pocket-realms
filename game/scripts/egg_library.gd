class_name EggLibrary
## The small jokes of The Whispering Stacks. Everything faces +Z, the camera, as in EggModels.

const KINDS := ["leaving", "shelf", "shortcut", "quiet"]
const INK := EggModels.INK
const PAPER := LibraryKit.PAPER
const SKIN := Color("ffd2a1")
const FLAT := -1.38            ## how far the paper singer leans back while nobody cheers

static func build(kind: String, prop: EggProp) -> Dictionary: return Callable(EggLibrary, "_" + kind).call(prop.thing, prop)

## He only wanted to change one word. That was in spring.
static func _leaving(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_leaving", func(kit: LevelKit):
		kit.box(Vector3(1.7, 0.1, 0.85), Vector3(0.1, 0.72, -0.1), LibraryKit.OAK, 0.04)
		for x: float in [-0.62, 0.82]:
			kit.box(Vector3(0.12, 0.68, 0.7), Vector3(x, 0.34, -0.1), LibraryKit.DARK, 0.03)
		# The machine, turned so that you can look over his shoulder.
		kit.at(Vector3(0.42, 0.78, -0.14), Basis(Vector3.UP, -0.32))
		kit.box(Vector3(0.5, 0.06, 0.34), Vector3(0, 0.03, 0), EggModels.CREAM, 0.02).box(Vector3(0.16, 0.16, 0.12), Vector3(0, 0.1, -0.04), EggModels.CREAM, 0.03)
		kit.box(Vector3(0.98, 0.74, 0.16), Vector3(0, 0.52, 0), EggModels.CREAM, 0.06).box(Vector3(0.82, 0.58, 0.04), Vector3(0, 0.53, 0.075), INK, 0.03)
		for row in 4:
			kit.box(Vector3([0.56, 0.4, 0.62, 0.2][row], 0.035, 0.012), Vector3([0.56, 0.4, 0.62, 0.2][row] / 2.0 - 0.34, 0.72 - row * 0.1, 0.1), Color("7fe0b0"), 0.002)
		kit.at(Vector3.ZERO)
		# The guide. Getting in took one page.
		LibraryKit.book(kit, Vector3(0.95, 0.3, 0.7), Vector3(-0.96, 0.0, 0.35), Basis(Vector3.UP, PI / 2 + 0.12), LibraryKit.TEAL)
		LibraryKit.book(kit, Vector3(0.95, 0.3, 0.7), Vector3(-0.96, 0.31, 0.35), Basis(Vector3.UP, PI / 2 - 0.1), LibraryKit.OCHRE)
		LibraryKit.book(kit, Vector3(0.95, 0.3, 0.7), Vector3(-0.96, 0.62, 0.35), Basis(Vector3.UP, PI / 2 + 0.04), LibraryKit.GREEN)
		kit.post(0.13, 0.4, Vector3(-0.26, 0, 0.42), LibraryKit.DARK, 10).lathe([[0.0, 0.4, LibraryKit.TEAL], [0.27, 0.4, LibraryKit.TEAL], [0.27, 0.5, LibraryKit.TEAL], [0.0, 0.53, LibraryKit.TEAL]], 14, Vector3(-0.26, 0, 0.42))
		for i in 3:      # cups. Many cups.
			kit.lathe([[0.0, 0.0, PAPER], [0.07, 0.0, PAPER], [0.085, 0.13, PAPER], [0.065, 0.13, LibraryKit.DARK], [0.0, 0.11, LibraryKit.DARK]], 10, Vector3(-0.5 + i * 0.12, 0.77 + (0.13 if i == 1 else 0.0), -0.34 + 0.05 * (i % 2))))
	var him := EggModels._part(on, "egg_leaving_him", Vector3(-0.24, 0.52, 0.4), func(kit: LevelKit):
		kit.lathe([[0.0, 0.0, LibraryKit.NAVY], [0.24, 0.02, LibraryKit.NAVY], [0.2, 0.36, LibraryKit.NAVY], [0.09, 0.44, LibraryKit.NAVY]], 14)
		kit.ball(0.24, Vector3(0, 0.62, 0), SKIN, 16)
		# His hair was short when he sat down.
		kit.ball(0.255, Vector3(-0.02, 0.69, 0.02), Color("cfd3dd"), 16, Vector3(1, 0.86, 1))
		kit.at(Vector3(-0.08, 0.28, 0.2), Basis(Vector3.UP, 0.5)).lathe([[0.03, -0.62, Color("e6e8ee")], [0.1, -0.4, Color("e6e8ee")], [0.17, 0.0, Color("e6e8ee")], [0.2, 0.24, Color("e6e8ee")], [0.08, 0.34, Color("e6e8ee")]], 12, Vector3(-0.08, 0, 0.02), Vector3(1, 1, 0.7)).at(Vector3.ZERO)
		for z: float in [-0.13, 0.13]:
			kit.at(Vector3(0.2, 0.28, z), Basis(Vector3.BACK, -1.2)).post(0.06, 0.32, Vector3.ZERO, LibraryKit.NAVY, 8).ball(0.08, Vector3(0, 0.34, 0), SKIN, 10).at(Vector3.ZERO))
	him.rotation.y = 0.45
	var cursor := EggModels._part(on, "egg_leaving_cursor", Vector3(0.42, 0.78, -0.14) + Vector3(-0.08, 0.42, 0.11).rotated(Vector3.UP, -0.32), func(kit: LevelKit):
		kit.box(Vector3(0.06, 0.075, 0.02), Vector3.ZERO, Color("d8ffe8"), 0.004), 0.0, 1.0)
	cursor.rotation.y = -0.32
	for i in 3:
		EggModels._write(on, ["How to leave", "Part two", "Part three"][i], 0.15, 0.6, Vector3(-0.96, 0.77 - i * 0.31, 0.35) + Vector3(0, 0, 0.52).rotated(Vector3.UP, [0.04, -0.1, 0.12][i]), PAPER).rotation.y = [0.04, -0.1, 0.12][i]
	return {"him": him, "cursor": cursor}

## The next one comes out soon. It has been soon for a while.
static func _shelf(on: Node3D, prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_shelf", func(kit: LevelKit):
		for x: float in [-0.92, 0.92]:
			kit.box(Vector3(0.12, 1.75, 0.55), Vector3(x, 0.88, -0.1), LibraryKit.OAK, 0.03)
		for y: float in [0.08, 0.86, 1.7]:
			kit.box(Vector3(1.9, 0.1, 0.6), Vector3(0, y, -0.1), LibraryKit.OAK, 0.03)
		kit.box(Vector3(1.8, 1.6, 0.05), Vector3(0, 0.88, -0.36), LibraryKit.DARK, 0.01)
		for row in 2:
			for i in (11 if row == 0 else 6):      # all the same size, all the same colours: one very long story
				var x := -0.78 + i * 0.142
				kit.box(Vector3(0.12, 0.56, 0.38), Vector3(x, 1.2 - row * 0.78, -0.08), LibraryKit.NAVY if i % 2 else LibraryKit.TEAL, 0.02)
				kit.box(Vector3(0.124, 0.05, 0.385), Vector3(x, 1.38 - row * 0.78, -0.078), LibraryKit.BRASS, 0.004).ball(0.03, Vector3(x, 1.08 - row * 0.78, 0.112), PAPER, 8, Vector3(1, 1, 0.3))
		# Somebody waits at the end of the queue. The blanket was a good idea.
		kit.lathe([[0.0, 0.0, LibraryKit.OCHRE], [0.24, 0.02, LibraryKit.OCHRE], [0.2, 0.3, LibraryKit.OCHRE], [0.1, 0.44, LibraryKit.OCHRE.lightened(0.15)]], 14, Vector3(1.0, 0, 0.45)).ball(0.18, Vector3(1.0, 0.56, 0.45), SKIN, 14)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.08, 0.022, 0.03), Vector3(1.0 + side * 0.075, 0.57, 0.62), INK, 0.006)
		# The web is older than some readers.
		for i in 4:
			kit.at(Vector3(0.84, 0.8, 0.12), Basis(Vector3.BACK, PI - 0.15 - i * 0.42)).box(Vector3(0.012, 0.42, 0.008), Vector3(0, 0.21, 0), Color("dfe6f0"), 0.001).at(Vector3.ZERO))
	var sheet := EggModels._part(prop, "egg_new_page", Vector3(0.4, 0.5, 0.1), func(kit: LevelKit):
		kit.box(Vector3(0.62, 0.025, 0.46), Vector3.ZERO, PAPER, 0.008)
		for box: Array in [[-0.15, -0.1, 0.24, 0.18], [0.14, -0.1, 0.24, 0.18], [0.0, 0.11, 0.54, 0.16]]:      # three pictures: he looks, he looks closer, he keeps looking
			kit.box(Vector3(box[2], 0.02, box[3]), Vector3(box[0], 0.01, box[1]), LibraryKit.NAVY, 0.002).box(Vector3(box[2] - 0.03, 0.02, box[3] - 0.03), Vector3(box[0], 0.014, box[1]), Color.WHITE, 0.002).ball(0.045, Vector3(box[0], 0.022, box[1]), INK, 8, Vector3(1, 0.15, 1)), 0.02)
	sheet.visible = false
	var note := Node3D.new()
	note.position = Vector3(0.36, 0.46, 0.14)
	on.add_child(note)
	Inked.put(note, "egg_shelf_note", func(kit: LevelKit): kit.box(Vector3(0.66, 0.36, 0.03), Vector3.ZERO, PAPER, 0.01), Vector3.ZERO, 0.02)
	EggModels._write(note, "Next one", 0.15, 0.56, Vector3(0, 0.07, 0.03))
	EggModels._write(note, "very soon", 0.15, 0.56, Vector3(0, -0.09, 0.03), LibraryKit.GREEN)
	return {"catch": sheet, "rest": Vector3(-0.15, 0.06, 0.95), "note": note}

## The way around takes four seconds. The way through takes one, once you know how.
static func _shortcut(on: Node3D, prop: EggProp) -> Dictionary:
	Inked.put(prop, "egg_shortcut", func(kit: LevelKit):
		for x: float in [-0.86, 0.86]:
			kit.box(Vector3(0.14, 1.7, 0.6), Vector3(x, 0.85, -0.1), LibraryKit.OAK, 0.03)
		kit.box(Vector3(1.9, 0.12, 0.7), Vector3(0, 1.72, -0.1), LibraryKit.OAK, 0.03).box(Vector3(1.8, 0.1, 0.62), Vector3(0, 0.07, -0.1), LibraryKit.OAK, 0.03).box(Vector3(1.7, 0.08, 0.6), Vector3(0, 1.1, -0.1), LibraryKit.OAK, 0.02)
		for i in 9:
			_spine(kit, Vector3(0.15, 0.46 - 0.05 * (i % 3), 0.42), Vector3(-0.68 + i * 0.17, 1.15, -0.08), LibraryKit.COVERS[i % 4])
		for i in 7:
			_spine(kit, Vector3(0.21, 0.86 - 0.07 * (i % 2), 0.42), Vector3(-0.66 + i * 0.22, 0.13, -0.08), LibraryKit.COVERS[(i + 2) % 4])
		kit.lathe([[0.0, 0.0, LibraryKit.BRASS], [0.17, 0.0, LibraryKit.BRASS], [0.17, 0.06, LibraryKit.BRASS], [0.0, 0.06, PAPER]], 16, Vector3(0.66, 1.79, 0.05)))
	var legs := Node3D.new()      # the rest of him is already on the other side
	legs.position = Vector3(-0.05, 0.62, 0.12)
	on.add_child(legs)
	Inked.put(legs, "egg_shortcut_back", func(kit: LevelKit): kit.at(Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2)).lathe([[0.26, -0.1, LibraryKit.BRASS], [0.27, 0.08, LibraryKit.BRASS], [0.2, 0.2, LibraryKit.NAVY], [0.0, 0.24, LibraryKit.NAVY]], 14).at(Vector3.ZERO))
	var out := {"legs": legs}
	for side: float in [-1.0, 1.0]:
		out["leg%d" % side] = EggModels._part(legs, "egg_shortcut_leg", Vector3(side * 0.13, -0.02, 0.16), func(kit: LevelKit):
			kit.at(Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2)).post(0.09, 0.36, Vector3.ZERO, LibraryKit.NAVY, 10).at(Vector3.ZERO).box(Vector3(0.19, 0.34, 0.2), Vector3(0, 0.05, 0.42), LibraryKit.OCHRE, 0.07), 0.025)
	var him := EggModels._part(prop, "egg_shortcut_him", Vector3(-0.45, 1.78, -0.1), func(kit: LevelKit):
		for side: float in [-1.0, 1.0]:
			kit.post(0.08, 0.2, Vector3(side * 0.12, 0, 0), LibraryKit.NAVY, 8).box(Vector3(0.17, 0.12, 0.28), Vector3(side * 0.12, 0.06, 0.05), LibraryKit.OCHRE, 0.05)
			kit.at(Vector3(side * 0.2, 0.46, 0), Basis(Vector3.BACK, side * -0.5)).post(0.055, 0.34, Vector3.ZERO, PAPER, 8).ball(0.08, Vector3(0, 0.36, 0), SKIN, 10).at(Vector3.ZERO)
		kit.lathe([[0.2, 0.16, LibraryKit.NAVY], [0.25, 0.28, LibraryKit.BRASS], [0.24, 0.34, PAPER], [0.18, 0.54, PAPER], [0.0, 0.58, PAPER]], 14)
		kit.ball(0.23, Vector3(0, 0.76, 0), SKIN, 16).ball(0.235, Vector3(0, 0.83, -0.03), LibraryKit.TEAL, 16, Vector3(1, 0.72, 1)).box(Vector3(0.3, 0.05, 0.2), Vector3(0, 0.86, 0.2), LibraryKit.TEAL, 0.02)
		for side: float in [-1.0, 1.0]:
			kit.ball(0.035, Vector3(side * 0.08, 0.75, 0.21), INK, 8, Vector3(1, 1.35, 0.4))
		kit.ball(0.05, Vector3(0, 0.65, 0.2), Color("b03a52"), 10, Vector3(1, 0.7, 0.4)), 0.025)
	him.visible = false
	out.him = him
	out.words = EggModels._write(prop, "0:04", 0.3, 0.6, Vector3(0.18, 1.98, 0.2), PAPER)
	return out

## Orla came to the library, too. In here she sings on paper.
static func _quiet(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_quiet", func(kit: LevelKit):
		for side: float in [-1.0, 1.0]:      # the open book
			kit.at(Vector3(side * 0.77, 0.08, 0), Basis(Vector3.BACK, side * 0.05)).box(Vector3(1.56, 0.08, 2.0), Vector3.ZERO, LibraryKit.GREEN, 0.03).box(Vector3(1.44, 0.12, 1.86), Vector3(-side * 0.02, 0.09, 0), PAPER, 0.03)
			kit.box(Vector3(1.46, 0.012, 1.88), Vector3(-side * 0.02, 0.08, 0), LibraryKit.EDGE, 0.001).box(Vector3(1.46, 0.012, 1.88), Vector3(-side * 0.02, 0.115, 0), LibraryKit.EDGE, 0.001)
			for row in 4:
				kit.box(Vector3(0.52 if row < 3 else 0.3, 0.01, 0.04), Vector3(side * 0.36, 0.155, -0.6 + row * 0.26), LibraryKit.NAVY.lightened(0.3), 0.001)
		kit.at(Vector3.ZERO)
		# A half moon of paper: her stage.
		kit.lathe([[0.62, 0.12, LibraryKit.TEAL], [0.62, 0.21, LibraryKit.BRASS], [0.56, 0.22, PAPER], [0.0, 0.22, PAPER]], 20, Vector3(0, 0, 0.42)))
	var doll := Node3D.new()
	doll.position = Vector3(0, 0.23, 0.42)
	doll.scale = Vector3.ONE * 0.78
	doll.rotation.x = FLAT
	on.add_child(doll)
	var plum := EggModels.PLUM
	Inked.put(doll, "egg_quiet_orla", func(kit: LevelKit):
		_cut(kit, [Vector2(-0.12, 0), Vector2(-0.04, 0), Vector2(-0.04, 0.34), Vector2(-0.12, 0.34)], PAPER, 0.0)
		_cut(kit, [Vector2(0.04, 0), Vector2(0.12, 0), Vector2(0.12, 0.34), Vector2(0.04, 0.34)], PAPER, 0.0)
		for i in 4:      # the bellows of her skirt, one strip over the other
			var wide := 0.44 - i * 0.055
			_cut(kit, [Vector2(-wide, 0.3 + i * 0.13), Vector2(wide, 0.3 + i * 0.13), Vector2(wide - 0.05, 0.44 + i * 0.13), Vector2(0.05 - wide, 0.44 + i * 0.13)], PAPER if i % 2 == 0 else Color("ff8a6b"), 0.012 * i)
		_cut(kit, [Vector2(-0.2, 0.8), Vector2(0.2, 0.8), Vector2(0.14, 1.12), Vector2(-0.14, 1.12)], Color("ff8a6b"), 0.0)
		_cut(kit, [Vector2(-0.42, 1.08), Vector2(0.42, 1.08), Vector2(0.38, 1.5), Vector2(0.2, 1.74), Vector2(-0.2, 1.74), Vector2(-0.38, 1.5)], plum, 0.02)
		kit.ball(0.27, Vector3(0, 1.32, 0.05), SKIN, 18, Vector3(1, 0.92, 0.12))
		_cut(kit, [Vector2(-0.28, 1.42), Vector2(0.28, 1.42), Vector2(0.24, 1.62), Vector2(-0.24, 1.62)], plum.lightened(0.06), 0.09)
		_cut(kit, [Vector2(0.1, 1.7), Vector2(0.2, 1.66), Vector2(0.46, 1.94), Vector2(0.16, 2.06)], LibraryKit.BRASS, 0.03)
		for side: float in [-1.0, 1.0]:
			kit.ball(0.04, Vector3(side * 0.11, 1.32, 0.09), INK, 10, Vector3(0.85, 1.35, 0.3)).ball(0.045, Vector3(side * 0.18, 1.23, 0.08), Color("ff9e8a"), 8, Vector3(1, 0.6, 0.3)), Vector3.ZERO, 0.022, 0.14)
	var mouth := EggModels._part(doll, "egg_quiet_mouth", Vector3(0, 1.19, 0.09), func(kit: LevelKit): kit.ball(0.05, Vector3.ZERO, Color("b03a52"), 10, Vector3(1, 0.9, 0.3)), 0.0)
	var out := {"doll": doll, "mouth": mouth, "notes": []}
	for side: float in [-1.0, 1.0]:
		out["arm%d" % side] = EggModels._part(doll, "egg_quiet_arm", Vector3(side * 0.16, 1.04, 0.03), func(kit: LevelKit):
			kit.box(Vector3(0.08, 0.38, 0.03), Vector3(0, -0.19, 0), PAPER, 0.01).ball(0.065, Vector3(0, -0.4, 0), SKIN, 10, Vector3(1, 1, 0.4)), 0.018, 0.14)
	for i in 3:      # notes made of paper, on threads. They make no sound at all.
		var note := EggModels._part(on, "egg_quiet_note_%d" % i, Vector3([-0.78, 0.82, 0.5][i], [1.05, 1.2, 1.8][i], 0.3), func(kit: LevelKit):
			var color: Color = [LibraryKit.TEAL, LibraryKit.OCHRE, LibraryKit.GREEN][i]
			kit.ball(0.1, Vector3(-0.06, -0.14, 0), color, 12, Vector3(1.15, 0.85, 0.25)).box(Vector3(0.035, 0.36, 0.03), Vector3(0.04, 0.03, 0), color, 0.005).box(Vector3(0.16, 0.07, 0.03), Vector3(0.1, 0.19, 0), color, 0.01), 0.02, 0.14)
		note.visible = false
		out.notes.append(note)
	return out

## A book in a row, of which nobody sees more than the spine.
static func _spine(kit: LevelKit, size: Vector3, foot: Vector3, color: Color) -> void:
	kit.box(size, foot + Vector3.UP * size.y * 0.5, color, 0.02)
	for y: float in [0.16, 0.84]:
		kit.box(Vector3(size.x + 0.006, 0.035, 0.02), foot + Vector3(0, size.y * y, size.z * 0.5), LibraryKit.BRASS, 0.002)

## A cut-out of card, `ahead` of the middle.
static func _cut(kit: LevelKit, points: Array, color: Color, ahead: float) -> void:
	kit.at(Vector3(0, 0, ahead), Basis(Vector3.UP, PI / 2))
	FutureToy.slab(kit, PackedVector2Array(points), -0.02, 0.02, color, color.darkened(0.1))
	kit.at(Vector3.ZERO)

# --- What they do -------------------------------------------------------------------------------

static func animate(prop: EggProp, time: float, delta: float) -> void:
	var parts := prop.parts
	match prop.egg.kind:
		"leaving":
			parts.cursor.visible = fmod(time, 1.1) < 0.6
			parts.him.rotation.x = 0.05 * sin(time * 0.7) + 0.12 * smoothstep(0.9, 1.0, sin(time * 0.37))
		"shelf":
			parts.note.rotation.z = -0.05 + 0.02 * sin(time * 1.1)
		"shortcut":
			for s: float in [-1.0, 1.0]:
				var kick := maxf(sin(time * 0.6), 0.0)      # he rests now and then
				parts["leg%d" % s].rotation.x = sin(time * 9.0 * s) * 0.4 * kick - 0.1
			if prop.done:
				parts.him.position.y = 1.78 + absf(sin(time * 5.0)) * 0.1
		"quiet":
			parts.up = lerpf(parts.get("up", 0.0), 1.0 if prop.done else 0.0, 1.0 - exp(-3.0 * delta))
			var on: float = parts.up
			parts.doll.rotation = Vector3(lerpf(FLAT, 0.0, on), 0, sin(time * 2.2) * 0.07 * on)
			parts.mouth.scale.y = 0.35 + on * 0.65 * absf(sin(time * 2.2))
			for s: float in [-1.0, 1.0]:
				parts["arm%d" % s].rotation.z = s * lerpf(0.2, 1.2 + 0.4 * sin(time * 2.2 + s), on)
			for i in 3:
				parts.notes[i].visible = on > 0.5
				parts.notes[i].scale = Vector3.ONE * smoothstep(0.5, 1.0, on)
				parts.notes[i].rotation.y = sin(time * 0.9 + i * 2.0) * 0.7

## One roll closer to the other side.
static func step(prop: EggProp, by: int) -> void:
	if prop.egg.kind == "shortcut":
		var tw := prop.create_tween()
		tw.tween_property(prop.parts.legs, "position:z", 0.12 - by * 0.13, 0.25).set_trans(Tween.TRANS_BACK)

static func finish(prop: EggProp, instant: bool, over: Vector3) -> void:
	if prop.egg.kind != "shortcut":
		return
	prop.parts.legs.visible = false
	prop.parts.him.visible = true
	prop.parts.words.mesh = EggModels.letters("0:01", 0.3, 0.6, LibraryKit.GLOW).mesh
	if not instant:
		Fx.star(prop.get_parent(), over, 2.2, UiKit.CREAM)
