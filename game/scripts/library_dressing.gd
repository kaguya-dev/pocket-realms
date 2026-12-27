class_name LibraryDressing
extends LevelDressing
## The Whispering Stacks: a library after closing time. The islands are piles of giant books, and on them
## stands everything that readers leave behind: candles, quills, crumpled paper, cards and cups of tea.

const PAPER := LibraryKit.PAPER
const EDGE := LibraryKit.EDGE
const GREEN := LibraryKit.GREEN
const NAVY := LibraryKit.NAVY
const OCHRE := LibraryKit.OCHRE
const BRASS := LibraryKit.BRASS
const OAK := LibraryKit.OAK
const DARK := LibraryKit.DARK
const LAMP := LibraryKit.GLOW
const GLASS := Color("56b48a")             ## the shades of the lamps
const FLAT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))         ## what looked toward +Z looks up

var _chair := Vector3.ZERO                 ## the reading corner on a rest island: x, z and radius

func dress(island: Dictionary) -> void:
	_chair = _find_room(island, [2.1, 1.8, 1.5]) if island.kind == "rest" else Vector3.ZERO
	# Things with a front look toward the camera.
	for thing in island.trees + island.bushes:
		thing.yaw = GameCamera.YAW + rng.randf_range(-0.6, 0.6)
	# Books lie where the forest has rocks.
	var rocks: Array = island.rocks
	island.rocks = []
	super(island)
	island.rocks = rocks
	for rock in rocks:
		_batch(_heap_mesh(rock.look), _stand(rock.pos, rock.yaw, rock.size * 0.23))
	match island.kind:
		"home": _home(island)
		"side": _blank_shelf(island)
		"rest": _corner(island)
		"arena": _wall_of_books(island)
		"fight": _strays(island, 6)
	_flush(island, true)
	_light(island)
	if LibraryClock.is_here(realm.plan, island):
		LibraryClock.hide(realm, island, rng)

## Warm air around everything that is lit.
func _light(island: Dictionary) -> void:
	for lamp: Vector3 in island.lamps:
		_batch(HauntedDressing.haze(LAMP, 0.3), _stand(lamp + Vector3.UP * 0.06, 0.0, 3.2))
		_batch(HauntedDressing.haze(LAMP, 0.5, true, 0.0, 0.05), _stand(lamp + Vector3.UP * 2.0, 0.0, 1.0))
	for tree in island.trees:
		if tree.look == 3:
			_batch(HauntedDressing.haze(LAMP, 0.5, true, 0.0, 0.05), _stand(tree.pos + Vector3.UP * tree.size * 0.9, 0.0, 0.9))
	_flush(island, false)

# --- Small helpers --------------------------------------------------------------------------------

static func _is_green(c: Color) -> bool: return c.g > c.r and c.g > c.b
static func _cover(i: int) -> Color: return LibraryKit.COVERS[posmod(i, 4)]

func _rod(kit: LevelKit, a: Vector3, b: Vector3, thick: float, color: Color, sides := 8) -> void:
	var way := b - a
	kit.at(a, Basis(Quaternion(Vector3.UP, way.normalized()))).lathe([[thick, 0.0, color], [thick, way.length(), color]], sides)
	kit.at(Vector3.ZERO)

## The spot with the most room beside the paths: x, z and size.
func _find_room(island: Dictionary, sizes: Array) -> Vector3:
	var best := Vector3.ZERO
	for i in 40:
		var p := LevelPlan.rim(island, TAU * i / 40.0, 0.56)
		for size: float in sizes:
			if size > best.z and LevelPlan.is_clear(island, p, size, true):
				best = Vector3(p.x, p.z, size)
				break
	return best

func _front(pos: Vector3, turn := 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + turn
	realm.add_child(root)
	return root

func _solid(kit: LevelKit, root: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	return kit.node(root, pos, LevelKit.tinted(true))

func _halo(parent: Node3D, pos: Vector3, size: float, strength := 0.45) -> void:
	var node := LevelKit.place(parent, HauntedDressing.haze(LAMP, strength, true, 0.0, 0.05), pos)
	node.scale = Vector3.ONE * size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A pile that nobody has knocked over yet. Returns how high it is.
func _pile(kit: LevelKit, pos: Vector3, many: int, size: Vector3, first := 0, lean := 0.0) -> float:
	var y := 0.0
	for i in many:
		var thick := size.y * (0.8 + 0.4 * absf(sin(i * 1.9 + first)))
		var small := 1.0 - 0.05 * i
		LibraryKit.book(kit, Vector3(size.x * small, thick, size.z * small), pos + Vector3(sin(i * 0.8) * lean * i, y, cos(i * 1.3) * lean * 0.4 * i), Basis(Vector3.UP, sin(i * 2.3 + first) * 0.45), _cover(i + first))
		y += thick
	return y

## A quill, `tall` high, standing on its nib and bending toward +X.
static func _quill(kit: LevelKit, tall: float, color: Color, pos: Vector3, turn := Basis.IDENTITY) -> void:
	kit.at(pos, turn)
	var at := func(t: float) -> Vector3: return Vector3(t * t * tall * 0.28, t * tall, 0)
	var parts := 9
	for i in parts:
		var a: Vector3 = at.call(float(i) / parts)
		var b: Vector3 = at.call((i + 1.0) / parts)
		var thick := tall * 0.016
		kit.quad(a + Vector3(-thick, 0, thick), a + Vector3(thick, 0, thick), b + Vector3(thick, 0, thick), b + Vector3(-thick, 0, thick), LibraryKit.PAPER, Vector3.BACK)
		kit.quad(a + Vector3(-thick, 0, -thick), a + Vector3(thick, 0, -thick), b + Vector3(thick, 0, -thick), b + Vector3(-thick, 0, -thick), LibraryKit.PAPER, Vector3.FORWARD)
		if i < 2:
			continue
		var wide := func(k: int) -> float: return tall * 0.15 * sin(PI * clampf((k - 1.6) / (parts - 1.2), 0.0, 1.0))
		for side: float in [-1.0, 1.0]:
			var out_a := a + Vector3(side * wide.call(i), tall * 0.05, 0)
			var out_b := b + Vector3(side * wide.call(i + 1), tall * 0.05 if i < parts - 1 else tall * 0.09, 0)
			var shade := color.lightened(0.16 if i % 2 else 0.0) if side > 0.0 else color.darkened(0.08 if i % 2 else 0.0)
			for face: float in [-1.0, 1.0]:
				var lift := Vector3(0, 0, thick * 0.6 * face)
				kit.quad(a + lift, b + lift, out_b + lift, out_a + lift, shade, Vector3(0, 0, face))
	kit.at(Vector3.ZERO)

static func _ink_pot(kit: LevelKit, r: float, pos: Vector3, glass := NAVY) -> void:
	kit.lathe([[r * 0.92, 0.0, glass], [r, r * 0.12, glass], [r, r * 0.95, glass.lightened(0.12)], [r * 0.62, r * 1.25, glass.lightened(0.2)], [r * 0.5, r * 1.3, BRASS], [r * 0.5, r * 1.55, BRASS], [r * 0.4, r * 1.56, HauntedKit.INK], [0.0, r * 1.56, HauntedKit.INK]], 14, pos)
	kit.box(Vector3(r * 1.0, r * 0.5, 0.02), pos + Vector3(0, r * 0.52, r * 0.97), PAPER, 0.005)

static func _candle(kit: LevelKit, tall: float, r: float, pos: Vector3) -> void:
	kit.lathe([[r * 1.9, 0.0, BRASS], [r * 2.0, tall * 0.07, BRASS], [r * 1.1, tall * 0.08, BRASS.darkened(0.15)], [r, tall * 0.09, PAPER.darkened(0.06)], [r * 0.96, tall * 0.94, PAPER.lightened(0.3)], [r * 0.7, tall, PAPER.lightened(0.4)], [0.0, tall * 0.97, LAMP]], 11, pos)
	for i in 4:          # wax that ran down
		kit.ball(r * 0.3, pos + LevelPlan.toward(i * 1.7) * r * 0.86 + Vector3.UP * tall * (0.8 - 0.09 * i), PAPER.lightened(0.3), 6, Vector3(1, 2.4, 1))
	kit.lathe([[0.0, tall * 1.02, Color("ffb648")], [r * 0.42, tall * 1.02 + r * 0.7, Color("ffd873")], [r * 0.26, tall * 1.02 + r * 1.5, Color("fff0b4")], [0.0, tall * 1.02 + r * 2.4, Color("fff6d0")]], 8, pos)

## Shelves full of books, `wide` across and looking toward +Z; `pos` is the middle of its foot.
func _case(kit: LevelKit, wide: float, tall: float, deep: float, rows: int, pos: Vector3, turn: Basis, luck: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = luck
	kit.at(pos, turn)
	kit.box(Vector3(wide, tall, 0.12), Vector3(0, tall * 0.5, -deep * 0.5 + 0.06), DARK, 0.01)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.18, tall, deep), Vector3(side * (wide * 0.5 - 0.09), tall * 0.5, 0), OAK, 0.03)
	var step := (tall - 0.3) / rows
	for row in rows + 1:
		kit.box(Vector3(wide - 0.3, 0.12, deep - 0.04), Vector3(0, 0.14 + row * step, 0), OAK.lightened(0.05), 0.02)
	kit.box(Vector3(wide + 0.24, 0.2, deep + 0.2), Vector3(0, tall, 0), OAK.lightened(0.1), 0.05).box(Vector3(wide + 0.14, 0.16, deep + 0.1), Vector3(0, 0.08, 0), OAK, 0.04)
	for row in rows:
		var x := -wide * 0.5 + 0.24
		var floor_y := 0.2 + row * step
		while x < wide * 0.5 - 0.42:
			var thick := dice.randf_range(0.14, 0.3)
			if dice.randf() < 0.1:
				x += thick * 1.6      # somebody borrowed that one
				continue
			var high := (step - 0.16) * dice.randf_range(0.68, 0.95)
			var color: Color = [GREEN, NAVY, LibraryKit.TEAL, OCHRE, PAPER.darkened(0.15), GREEN.lightened(0.2), NAVY.lightened(0.2)][dice.randi() % 7]
			kit.box(Vector3(thick - 0.02, high, deep * 0.72), Vector3(x + thick * 0.5, floor_y + high * 0.5, 0.02), color, 0.025)
			if dice.randf() < 0.55:
				kit.box(Vector3(thick, high * 0.07, 0.03), Vector3(x + thick * 0.5, floor_y + high * 0.76, deep * 0.37 + 0.01), BRASS, 0.004)
			x += thick
	kit.at(Vector3.ZERO)

# --- What grows -----------------------------------------------------------------------------------

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	return _once(["tree", look, leaves], func():
		var kit := LevelKit.new()
		match look:
			0: _paper_fir(kit, leaves if _is_green(leaves) else Color("4f9a72"))
			1: _pile(kit, Vector3.ZERO, 8, Vector3(0.36, 0.115, 0.46), int(leaves.r * 255.0) % 4, 0.006)
			2:
				_ink_pot(kit, 0.19, Vector3.ZERO, NAVY if leaves.b < 0.6 else GREEN)
				_quill(kit, 0.82, leaves, Vector3(0, 0.22, 0), Basis(Vector3.BACK, 0.12))
			_:
				var y := _pile(kit, Vector3.ZERO, 2, Vector3(0.4, 0.11, 0.48), int(leaves.g * 255.0) % 4)
				_candle(kit, 0.52, 0.1, Vector3(0, y, 0))
		return kit.mesh(LevelKit.tinted(true, 0.05 if look in [0, 2] else 0.0)))

## A fir folded out of pages, on a rolled-up one. Every fold catches the light.
func _paper_fir(kit: LevelKit, green: Color) -> void:
	LibraryKit.book(kit, Vector3(0.34, 0.07, 0.4), Vector3.ZERO, Basis(Vector3.UP, 0.4), OCHRE)
	kit.lathe([[0.045, 0.06, PAPER], [0.04, 0.36, PAPER.darkened(0.08)]], 7)
	for row in [[0.29, 0.24, 0.26], [0.23, 0.43, 0.25], [0.165, 0.61, 0.26]]:
		var r: float = row[0]
		var folds := 9
		for i in folds:
			var a := TAU * i / folds
			var tip := Vector3(0, row[1] + row[2] * 1.25, 0)
			var out: Vector3 = Vector3(sin(a), 0, cos(a)) * r + Vector3.UP * row[1]
			for side: float in [-1.0, 1.0]:
				var b := a + side * PI / folds
				var inner: Vector3 = Vector3(sin(b), 0, cos(b)) * r * 0.66 + Vector3.UP * (row[1] + 0.06)
				kit.tri(tip, out, inner, green.lightened(0.17) if side > 0.0 else green.darkened(0.04), out)
				kit.tri(Vector3(0, row[1] + 0.09, 0), out, inner, green.darkened(0.3), Vector3.DOWN)

func _bush_mesh(leaves: Color) -> Mesh:
	return _once(["bush", leaves], func():
		var kit := LevelKit.new()
		if _is_green(leaves):          # a fern of paper strips in a cup
			kit.lathe([[0.2, 0.0, NAVY], [0.3, 0.3, NAVY.lightened(0.1)], [0.32, 0.34, BRASS], [0.26, 0.34, DARK], [0.0, 0.32, DARK]], 12)
			for i in 11:
				var a := i * 2.4
				var out := LevelPlan.toward(a)
				var far := 0.42 + 0.14 * (i % 3)
				var arc := []
				for k in 5:
					var t := k / 4.0
					arc.append(Vector3.UP * (0.3 + sin(t * PI * 0.72) * (0.62 - far * 0.4)) + out * far * t)
				LibraryKit.ribbon(kit, arc, 0.13, leaves.lightened(0.12 * (i % 3)), out.cross(Vector3.UP), false)
		else:                          # the first drafts of something
			for ball in [[0.34, Vector3(0, 0.27, 0)], [0.27, Vector3(0.44, 0.21, 0.16)], [0.23, Vector3(-0.38, 0.18, 0.2)]]:
				_crumple(kit, ball[0], ball[1])
		return kit.mesh(LevelKit.tinted(true, 0.15 if _is_green(leaves) else 0.0)))

## Paper pressed into a ball: flat bits at odd angles.
static func _crumple(kit: LevelKit, r: float, pos: Vector3) -> void:
	kit.ball(r * 0.82, pos, PAPER.darkened(0.1), 6)
	for i in 7:
		var way := Vector3(sin(i * 2.4), cos(i * 1.7) * 0.8, cos(i * 2.4)).normalized()
		kit.at(pos + way * r * 0.3, Basis(Vector3(cos(i * 1.3), sin(i * 2.1), 0.4).normalized(), i * 1.1)).box(Vector3(r * 1.05, r * 0.9, r * 0.8), Vector3.ZERO, PAPER.darkened(0.05 * (i % 3)), r * 0.2)
	kit.at(Vector3.ZERO)

## Four ways books lie about; one unit is a big one.
func _heap_mesh(look: int) -> Mesh:
	return _once(["heap", look], func():
		var kit := LevelKit.new()
		match look:
			0: _pile(kit, Vector3.ZERO, 3, Vector3(1.0, 0.24, 1.3), 1)
			1:
				LibraryKit.book(kit, Vector3(1.0, 0.3, 1.25), Vector3.ZERO, Basis(Vector3.UP, 0.4), GREEN, true)
				LibraryKit.book(kit, Vector3(0.75, 0.2, 0.95), Vector3(0.1, 0.3, 0.05), Basis(Vector3.UP, 1.2), OCHRE)
			2: _tent(kit, 1.15, Vector3.ZERO, NAVY)
			_: _crumple(kit, 0.62, Vector3(0, 0.5, 0))
		return kit.mesh(LevelKit.tinted(true)))

## A book put down on its face, so that the reader finds the page again.
static func _tent(kit: LevelKit, size: float, pos: Vector3, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.BACK, side * 0.62)
		kit.at(pos + Vector3(side * size * 0.3, size * 0.4, 0), turn).box(Vector3(0.08, size, size * 1.25), Vector3.ZERO, color, 0.03)
		kit.box(Vector3(0.14, size * 0.9, size * 1.15), Vector3(-side * 0.1, -0.02, 0), PAPER, 0.02)
	kit.at(pos + Vector3.UP * size * 0.8).box(Vector3(0.2, 0.09, size * 1.25), Vector3.ZERO, color.darkened(0.1), 0.03)
	kit.at(Vector3.ZERO)

## Paper grass near the edge, and small things that fell out of books. The middle stays clean.
func _grass(island: Dictionary, colors: Dictionary) -> void:
	var r: float = island.fill     # not its whole width: a wider island has hardly more on it
	var tuft := _tuft_mesh(Color(colors.tuft))
	for i in int(r * 2.0):
		var heart := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.84, 0.97))
		for k in rng.randi_range(2, 5):
			var p := heart + Vector3(rng.randfn(0.0, 0.35), 0, rng.randfn(0.0, 0.35))
			if LevelPlan.depth(island, p) > 0.3 and LevelPlan.path_distance(island, p) > 1.5:
				_batch(tuft, _stand(p, rng.randf() * TAU, rng.randf_range(0.7, 1.4)))
	for i in int(r * 1.6):
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.58, 0.95))
		if LevelPlan.path_distance(island, p) > 1.4 and LevelPlan.is_clear(island, p, 0.2):
			_batch(_bit_mesh(rng.randi() % 5, Color(colors.flowers[rng.randi() % 2])), _stand(p, rng.randf() * TAU, rng.randf_range(0.8, 1.2)))

func _bit_mesh(look: int, color: Color) -> Mesh:
	return _once(["bit", look, color], func():
		var kit := LevelKit.new()
		match look:
			0, 1: LibraryKit.star(kit, 0.2, Vector3(0, 0.06, 0), FLAT, color)
			2: LibraryKit.page(kit, Vector2(0.36, 0.48), Vector3(0, 0.02, 0), Basis.IDENTITY, 4)
			3:           # a letter that got away
				kit.box(Vector3(0.24, 0.24, 0.24), Vector3(0, 0.12, 0), color, 0.03)
				kit.box(Vector3(0.05, 0.02, 0.15), Vector3(0, 0.245, 0), NAVY, 0.004).box(Vector3(0.15, 0.02, 0.05), Vector3(0, 0.245, -0.06), NAVY, 0.004)
			_: _crumple(kit, 0.13, Vector3(0, 0.1, 0))
		return kit.mesh())

# --- What people made -------------------------------------------------------------------------------

## The path is made of the cards from the backs of books.
func _stepping_stones(island: Dictionary) -> void:
	for path: PackedVector2Array in island.paths:
		var left := 0.6
		var side := 1.0
		for i in range(0, path.size() - 1):
			var way := path[i + 1] - path[i]
			while left < way.length():
				var p := path[i] + way.normalized() * left + way.normalized().orthogonal() * side * rng.randf_range(0.25, 0.6)
				side = -side
				if p.length() > 1.2:
					_batch(_card_mesh(rng.randi() % 3), _stand(Vector3(p.x, 0.02 + 0.006 * (i % 3), p.y), atan2(way.x, way.y) + rng.randf_range(-0.5, 0.5), 1.0))
				left += 1.05
			left -= way.length()

func _card_mesh(look: int) -> Mesh:
	return _once(["card", look], func():
		var kit := LibraryKit.page(LevelKit.new(), Vector2(0.95, 1.2), Vector3(0, 0.01, 0), Basis.IDENTITY, 5, [PAPER, PAPER.darkened(0.06), Color("e4e6d2")][look])
		return kit.box(Vector3(0.95, 0.024, 0.1), Vector3(0, 0.011, -0.5), [GREEN, NAVY, OCHRE][look], 0.003).mesh())

## Parcels of books, ink and a box for what was found between the pages. See LevelCrate.
static func crate_mesh(look: int) -> Mesh:
	return HauntedKit.once("l_crate%d" % look, func():
		var kit := LevelKit.new()
		match look:
			0:         # returned by post, tied with string
				var y := 0.0
				for i in 3:
					LibraryKit.book(kit, Vector3(0.68, 0.25, 0.84), Vector3(0, y, 0), Basis(Vector3.UP, 0.08 * (i - 1)), LibraryKit.COVERS[i])
					y += 0.25
				kit.box(Vector3(0.8, 0.79, 0.05), Vector3(0, 0.385, 0), PAPER, 0.01).box(Vector3(0.05, 0.79, 0.94), Vector3(0, 0.385, 0), PAPER, 0.01)
				for side: float in [-1.0, 1.0]:
					kit.at(Vector3(side * 0.11, 0.83, 0), Basis(Vector3.BACK, side * 0.5)).ball(0.1, Vector3.ZERO, PAPER, 8, Vector3(1.3, 0.7, 0.5))
			1: LibraryDressing._ink_pot(kit, 0.44, Vector3.ZERO, NAVY.lightened(0.08))
			_:         # a box for letters
				kit.box(Vector3(0.86, 0.62, 0.7), Vector3(0, 0.31, 0), OAK, 0.05).box(Vector3(0.92, 0.12, 0.76), Vector3(0, 0.62, 0), OAK.lightened(0.12), 0.03)
				kit.box(Vector3(0.44, 0.2, 0.04), Vector3(0, 0.32, 0.35), PAPER, 0.01).box(Vector3(0.5, 0.26, 0.03), Vector3(0, 0.32, 0.345), BRASS, 0.01)
				kit.box(Vector3(0.52, 0.03, 0.09), Vector3(0, 0.675, 0), DARK, 0.005)
				kit.at(Vector3(0.05, 0.75, 0), Basis(Vector3.BACK, 0.2)).box(Vector3(0.36, 0.26, 0.02), Vector3.ZERO, PAPER, 0.004)
		return kit.at(Vector3.ZERO).mesh())

## A brass hook with a glass bell, on a book that serves as its foot.
func _lamp_mesh() -> Mesh:
	return _once("lamp", func():
		var kit := LevelKit.new()
		LibraryKit.book(kit, Vector3(0.66, 0.16, 0.8), Vector3(-0.1, 0, 0), Basis(Vector3.UP, 0.3), NAVY)
		kit.lathe([[0.2, 0.16, BRASS], [0.08, 0.26, BRASS], [0.05, 0.4, BRASS], [0.045, 2.35, BRASS]], 8, Vector3(-0.3, 0, 0))
		var before := Vector3(-0.3, 2.35, 0)
		for i in 6:
			var a := PI * (i + 1) / 6.0
			var here := Vector3(-0.02 - cos(a) * 0.28, 2.35 + sin(a) * 0.3, 0)
			_rod(kit, before, here, 0.042, BRASS, 6)
			before = here
		return kit.lathe([[0.44, 1.98, PAPER], [0.45, 2.02, GLASS], [0.36, 2.2, GLASS.lightened(0.1)], [0.15, 2.32, GLASS.lightened(0.1)], [0.08, 2.36, BRASS], [0.0, 2.44, BRASS]], 14, Vector3(0.26, 0, 0)).lathe([[0.0, 2.1, LAMP], [0.43, 1.99, LAMP]], 14, Vector3(0.26, 0, 0)).mesh())

func _bulb_mesh() -> Mesh:
	return _once("bulb", func(): return LevelKit.new().ball(0.17, Vector3(0.26, 1.97, 0), Color("ffe6a8"), 9).mesh(LevelKit.tinted(false, 0.0, 1.2)))

## A row of books between two bookends.
func _fence(a: Vector3, b: Vector3) -> void:
	var look := rng.randi() % 2
	var row := _once(["row", look], func():
		var kit := LevelKit.new()
		var turn := Basis(Vector3.UP, PI / 2.0)
		for end: float in [-1.0, 1.0]:
			kit.box(Vector3(0.5, 0.62, 0.06), Vector3(0, 0.31, end * 0.98), BRASS, 0.02).box(Vector3(0.5, 0.05, 0.3), Vector3(0, 0.025, end * 0.85), BRASS, 0.01)
		var z := -0.93
		var i := look * 3
		while z < 0.72:
			var thick: float = [0.2, 0.28, 0.16, 0.24, 0.19][i % 5]
			LibraryKit.upright(kit, Vector3(thick, [0.74, 0.62, 0.84, 0.7][i % 4], 0.46), Vector3(0, 0, z + thick * 0.5), turn, _cover(i * 3 + look))
			z += thick + 0.012
			i += 1
		return kit.mesh())
	var along := b - a
	_batch(row, Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(1, 1, along.length() / 2.0)), (a + b) / 2.0))

## A bookmark that hangs from one book to the next: a woven ribbon with gold along its edges.
func bridge(info: Dictionary) -> void:
	var from: Vector3 = info.from
	var to: Vector3 = info.to
	var length := from.distance_to(to)
	var root := Node3D.new()
	root.position = (from + to) / 2.0
	root.rotation.y = info.angle
	realm.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	_block(body, Vector3(LevelPlan.BRIDGE_HALF * 2.0, 0.4, length), Vector3(0, -0.17, 0))
	var kit := LevelKit.new()
	var color: Color = [NAVY, LibraryKit.TEAL, GREEN][rng.randi() % 3]
	var parts := int(length / 0.5)
	for i in parts:
		var z := -length / 2.0 + (i + 0.5) * length / parts
		var deep := length / parts
		var shade := color.lightened(0.1) if i % 2 else color.lightened(0.02)
		kit.box(Vector3(3.3, 0.12, deep + 0.01), Vector3(0, -0.03, z), shade, 0.004)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.16, 0.135, deep + 0.01), Vector3(side * 1.42, -0.03, z), BRASS if i % 2 else BRASS.lightened(0.15), 0.004)
	for i in range(1, int(length / 2.2)):
		LibraryKit.star(kit, 0.42, Vector3(0, 0.045, -length / 2.0 + i * 2.2), FLAT * Basis(Vector3.BACK, 0.3 * i), BRASS)
	# It hangs over both edges, with a fringe.
	for end: float in [-1.0, 1.0]:
		for i in 11:
			kit.box(Vector3(0.14, 0.05, 0.6), Vector3((i - 5) * 0.3, 0.035, end * (length / 2.0 + 0.25)), BRASS if i % 2 else PAPER, 0.01)
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		var posts := maxi(int(length / 2.4), 3)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			kit.lathe([[0.17, -0.12, BRASS], [0.17, 0.06, BRASS], [0.055, 0.12, BRASS], [0.05, 0.86, BRASS], [0.13, 0.94, BRASS], [0.13, 1.04, BRASS.lightened(0.2)], [0.0, 1.14, BRASS.lightened(0.2)]], 8, Vector3(side, 0, z))
			if i < posts:
				_rope(kit, Vector3(side, 0.84, z), Vector3(side, 0.84, lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i + 1) / posts)), 0.22, color.lightened(0.25), 0.07)
	kit.node(root)

## A small globe that never quite stops.
func _pinwheel(pos: Vector3) -> void:
	var stand := _once("globe_stand", func():
		var kit := LevelKit.new().lathe([[0.3, 0.0, OAK], [0.28, 0.08, OAK], [0.07, 0.14, BRASS], [0.05, 0.7, BRASS]], 10)
		var before := Vector3(0, 0.62, 0)
		for i in 9:
			var a := PI + 0.4 + (PI - 0.4) * i / 8.0
			var here := Vector3(-sin(a) * -0.42, 1.1 + cos(a) * 0.42, 0)
			_rod(kit, before, here, 0.03, BRASS, 6)
			before = here
		return kit.mesh())
	var root := _front(pos, rng.randf_range(-0.4, 0.4))
	LevelKit.place(root, stand)
	var ball := LevelKit.place(root, _earth(0.34, 10, false), Vector3(0, 1.1, 0))
	ball.rotation.z = -0.4
	realm.spin(ball, Vector3.UP, rng.randf_range(0.6, 1.6))

## A globe with land and sea of its own.
func _earth(r: float, sides: int, lit: bool) -> Mesh:
	return _once(["earth", r], func():
		var noise := FastNoiseLite.new()
		noise.seed = 11
		noise.frequency = 0.9
		var rows := []
		var rings := sides / 2 + 1
		for i in rings + 1:
			var a := PI * i / rings - PI / 2.0
			var paint := []
			for s in sides:
				var way := Vector3(sin(TAU * s / sides) * cos(a), sin(a), cos(TAU * s / sides) * cos(a))
				paint.append(PAPER if absf(a) > 1.2 else Color("7ec27e") if noise.get_noise_3dv(way) > 0.06 else Color("3f9aa8"))
			rows.append([cos(a) * r, sin(a) * r, paint])
		var kit := LevelKit.new().lathe(rows, sides)
		for end: float in [-1.0, 1.0]:
			kit.ball(r * 0.12, Vector3(0, r * end, 0), BRASS, 6)
		return kit.mesh(LevelKit.tinted(false, 0.0, 0.55) if lit else null))

## Paper stars on a string, all around the reading room.
func _garlands(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 2.35
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 2.35
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		_rope(kit, a, b, 0.7, PAPER, 0.025)
		var turn := Basis(Vector3.UP, atan2(-middle.x, -middle.z))
		for j in range(1, 6):
			var t := j / 6.0
			var p := a.lerp(b, t) + Vector3.DOWN * (0.7 * 4.0 * t * (1.0 - t) + 0.28)
			LibraryKit.star(kit, 0.27 if j % 2 else 0.2, p, turn * Basis(Vector3.BACK, sin(j * 2.1) * 0.3), LAMP if (i + j) % 2 else PAPER)
	kit.node(realm, island.center, LevelKit.tinted(true))

## High shelves at the back of the reading room, and a low brass rail everywhere else.
func _wall_of_books(island: Dictionary) -> void:
	var low := LevelKit.new()
	var many := 36
	for i in many:
		var a := TAU * (i + 0.5) / many
		if absf(angle_difference(a, island.exits[0].angle)) < 0.17:
			continue
		var from := LevelPlan.rim(island, TAU * i / many, 0.99)
		var to := LevelPlan.rim(island, TAU * (i + 1) / many, 0.99)
		var here := (from + to) / 2.0
		var turn := Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z))
		if absf(angle_difference(a, LevelPlan.UP)) < 1.0:
			var kit := LevelKit.new()
			var tall := 4.3 if i % 3 else 5.0
			_case(kit, from.distance_to(to) + 0.1, tall, 0.7, 4, here, turn * Basis(Vector3.UP, -PI / 2.0), i)
			_solid(kit, realm, island.center)
			continue
		low.at(here, turn).box(Vector3(0.34, 0.42, from.distance_to(to) + 0.03), Vector3(0, 0.12, 0), OAK, 0.04).box(Vector3(0.48, 0.09, from.distance_to(to) + 0.05), Vector3(0, 0.36, 0), OAK.lightened(0.14), 0.03)
		if i % 4 == 0:
			low.at(from).lathe([[0.26, -0.1, BRASS], [0.26, 0.5, BRASS], [0.2, 0.58, BRASS.lightened(0.2)], [0.0, 0.62, BRASS.lightened(0.2)]], 8)
	low.at(Vector3.ZERO)
	low.node(realm, island.center)

# --- Left lying about ------------------------------------------------------------------------------

func _strays(island: Dictionary, tries: int) -> void:
	for i in tries:
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.93))
		if LevelPlan.is_clear(island, p, 0.4, true):
			_batch(_stray_mesh(rng.randi() % 6), _stand(p, GameCamera.YAW + rng.randf_range(-0.9, 0.9), 1.0))

func _stray_mesh(look: int) -> Mesh:
	return _once(["stray", look], func():
		var kit := LevelKit.new()
		match look:
			0: _tent(kit, 0.5, Vector3.ZERO, GREEN)
			1: _ink_pot(kit, 0.24, Vector3.ZERO)
			2: _tea(kit, Vector3.ZERO, 0.24)
			3:           # reading glasses
				for side: float in [-1.0, 1.0]:
					kit.at(Vector3(side * 0.2, 0.17, 0), Basis(Vector3.RIGHT, PI / 2.0 - 0.3)).lathe([[0.17, -0.02, BRASS], [0.17, 0.02, BRASS], [0.13, 0.02, Color("cfeaf0")], [0.0, 0.02, Color("cfeaf0")]], 12)
					kit.at(Vector3.ZERO)
					_rod(kit, Vector3(side * 0.36, 0.2, 0), Vector3(side * 0.34, 0.03, -0.55), 0.018, BRASS, 5)
				_rod(kit, Vector3(-0.06, 0.2, 0), Vector3(0.06, 0.2, 0), 0.02, BRASS, 5)
			4:
				LibraryKit.book(kit, Vector3(0.55, 0.14, 0.7), Vector3.ZERO, Basis(Vector3.UP, 0.3), NAVY, true)
				LibraryKit.star(kit, 0.17, Vector3(0, 0.16, 0), FLAT, BRASS)
			_: _candle(kit, 0.42, 0.09, Vector3.ZERO)
		return kit.mesh(LevelKit.tinted(true)))

func _tea(kit: LevelKit, pos: Vector3, s: float) -> void:
	kit.lathe([[s * 0.9, 0.0, PAPER], [s * 1.7, s * 0.16, PAPER], [s * 1.6, s * 0.2, NAVY.lightened(0.15)], [0.0, s * 0.1, PAPER]], 16, pos)
	kit.lathe([[s * 0.5, s * 0.12, PAPER], [s * 0.9, s * 0.6, PAPER], [s, s * 1.1, NAVY.lightened(0.15)], [s, s * 1.25, PAPER.lightened(0.3)], [s * 0.88, s * 1.25, PAPER], [s * 0.86, s * 1.05, Color("b8803e")], [0.0, s * 1.07, Color("c99048")]], 16, pos)
	var before := Vector3.INF
	for i in 7:
		var a := PI * i / 6.0
		var here := pos + Vector3(s * 0.9 + sin(a) * s * 0.5, s * 0.8 + cos(a) * s * 0.36, 0)
		if before != Vector3.INF:
			_rod(kit, before, here, s * 0.1, PAPER, 6)
		before = here

func _armchair(kit: LevelKit, pos: Vector3, turn: Basis, s: float) -> void:
	var soft := GREEN.lightened(0.08)
	var at := func(p: Vector3): kit.at(pos + turn * (p * s), turn)
	at.call(Vector3(0, 0.45, 0))
	kit.box(Vector3(1.5, 0.5, 1.3) * s, Vector3.ZERO, soft, 0.12 * s)
	at.call(Vector3(0, 1.25, -0.62))
	kit.box(Vector3(1.5, 1.6, 0.36) * s, Vector3.ZERO, soft, 0.15 * s)
	at.call(Vector3(0, 0.76, 0.1))
	kit.box(Vector3(1.05, 0.24, 1.15) * s, Vector3.ZERO, soft.lightened(0.14), 0.1 * s)
	for side: float in [-1.0, 1.0]:
		at.call(Vector3(side * 0.74, 0.72, 0.02))
		kit.box(Vector3(0.34, 0.95, 1.35) * s, Vector3.ZERO, soft.lightened(0.05), 0.14 * s)
		for z: float in [-0.5, 0.5]:
			at.call(Vector3(side * 0.6, 0.0, z))
			kit.lathe([[0.07 * s, 0.0, OAK], [0.1 * s, 0.24 * s, OAK]], 7)
	for i in 6:
		at.call(Vector3((i % 3 - 1) * 0.42, 1.25 + 0.45 * (i / 3), -0.43))
		kit.ball(0.05 * s, Vector3.ZERO, BRASS, 6)
	kit.at(Vector3.ZERO)

## A chair, a lamp, a cup of tea and just one more chapter.
func _corner(island: Dictionary) -> void:
	if _chair.z == 0.0:
		return
	var root := _front(island.center + Vector3(_chair.x, 0, _chair.y))
	var s: float = _chair.z / 2.1
	var kit := LevelKit.new()
	kit.lathe([[2.1 * s, 0.0, NAVY], [2.1 * s, 0.05, NAVY], [1.85 * s, 0.055, BRASS], [1.75 * s, 0.056, NAVY.lightened(0.12)], [0.0, 0.058, NAVY.lightened(0.12)]], 26)
	_armchair(kit, Vector3(-0.35 * s, 0.04, -0.3 * s), Basis(Vector3.UP, 0.25), s)
	var y := _pile(kit, Vector3(1.15 * s, 0.04, 0.35 * s), 3, Vector3(0.62, 0.2, 0.78) * s, 2)
	_tea(kit, Vector3(1.15 * s, 0.04 + y, 0.35 * s), 0.22 * s)
	_tent(kit, 0.42 * s, Vector3(-0.3 * s, 0.93 * s, 0.05 * s), OCHRE)
	_solid(kit, root)
	var lamp := LevelKit.place(root, _lamp_mesh(), Vector3(0.75 * s, 0.05, -1.05 * s))
	var bulb := LevelKit.place(root, _bulb_mesh(), Vector3(0.75 * s, 0.05, -1.05 * s))
	for part in [lamp, bulb]:
		part.rotation.y = PI
		part.scale = Vector3.ONE * 1.15 * s
	_halo(root, Vector3(0.45, 2.35, -1.05) * s, 1.6)

## The secret room: books that nobody has written yet, and a quill that has just begun.
func _blank_shelf(island: Dictionary) -> void:
	_strays(island, 16)
	var spot := _find_room(island, [1.6, 1.3, 1.0])
	if spot.z == 0.0:
		return
	var root := _front(island.center + Vector3(spot.x, 0, spot.y), 0.1)
	var kit := LevelKit.new()
	kit.lathe([[0.95, 0.0, OAK], [0.95, 0.14, BRASS], [0.86, 0.18, OAK], [0.3, 0.3, OAK], [0.24, 0.9, OAK.lightened(0.1)], [0.5, 1.02, BRASS], [0.0, 1.03, BRASS]], 14)
	_open_book(kit, 1.5, Vector3(0, 1.12, 0.05), Basis(Vector3.RIGHT, 0.42), PAPER.lightened(0.5), 0)
	for i in 5:           # white spines, waiting
		LibraryKit.upright(kit, Vector3(0.2, 0.8 - 0.06 * (i % 3), 0.5), Vector3(-1.15 + 0.22 * i if i < 2 else 0.62 + 0.22 * (i - 2), 0, -0.75), Basis.IDENTITY, PAPER.lightened(0.2))
	_solid(kit, root)
	var quill := LevelKit.new()
	_quill(quill, 1.25, BRASS, Vector3.ZERO, Basis(Vector3.BACK, -0.25))
	var node := _solid(quill, root, Vector3(0.25, 1.32, 0.2))
	realm.bob(node, 0.1)
	_halo(root, Vector3(0.3, 1.7, 0.1), 1.5, 0.35)

## An open book, `wide` across both pages. It lies flat and is read from +Z.
func _open_book(kit: LevelKit, wide: float, pos: Vector3, turn: Basis, paper := PAPER, lines := 6, cover := NAVY) -> void:
	var half := wide * 0.5
	var deep := wide * 0.66
	kit.at(pos, turn).box(Vector3(wide * 1.06, wide * 0.03, deep * 1.08), Vector3(0, -wide * 0.02, 0), cover, wide * 0.01)
	for side: float in [-1.0, 1.0]:
		var before := Vector3(0, 0.01, 0)
		for i in 5:            # each page rises beside the fold and falls toward the edge
			var t := (i + 1) / 5.0
			var here := Vector3(side * half * t, wide * 0.055 * sin(PI * minf(t * 1.25, 1.0) * 0.8) + 0.01, 0)
			var z := Vector3(0, 0, deep * 0.5)
			kit.quad(before - z, here - z, here + z, before + z, paper.darkened(0.1 * (1.0 - minf(t * 2.0, 1.0))), Vector3.UP)
			for front: float in [-1.0, 1.0]:
				kit.quad(before + z * front, here + z * front, Vector3(here.x, -wide * 0.01, z.z * front), Vector3(before.x, -wide * 0.01, z.z * front), EDGE, Vector3(0, 0, front))
			before = here
		kit.quad(Vector3(before.x, before.y, -deep * 0.5), Vector3(before.x, before.y, deep * 0.5), Vector3(before.x, -wide * 0.01, deep * 0.5), Vector3(before.x, -wide * 0.01, -deep * 0.5), EDGE, Vector3(side, 0, 0))
		for i in lines:
			var long := half * (0.62 if i < lines - 1 else 0.36)
			kit.box(Vector3(long, 0.012, deep * 0.022), Vector3(side * half * 0.52 - (half * 0.62 - long) * 0.5, wide * 0.057, deep * (-0.34 + 0.68 * i / maxf(lines - 1, 1))), NAVY.lightened(0.25), 0.001)
	kit.at(Vector3.ZERO)

# --- Landmarks ------------------------------------------------------------------------------------------

## It lights the whole reading corner, and turns when nobody is looking. Also when somebody is.
func _mark_globe(pos: Vector3) -> void:
	var root := _front(pos, 0.1)
	var kit := LevelKit.new()
	kit.lathe([[1.5, 0.0, OAK], [1.55, 0.14, OAK.lightened(0.1)], [1.3, 0.26, OAK], [0.5, 0.42, BRASS], [0.2, 0.62, BRASS], [0.24, 0.95, OAK], [0.16, 1.05, BRASS]], 16)
	var before := Vector3.INF
	for i in 15:           # the brass arm that holds it at both ends
		var a := 0.41 + PI * i / 14.0
		var here := Vector3(-sin(a) * 1.72, 2.62 + cos(a) * 1.72, 0)
		if before != Vector3.INF:
			_rod(kit, before, here, 0.075, BRASS)
		before = here
	_pile(kit, Vector3(1.75, 0, 0.9), 3, Vector3(0.8, 0.22, 1.0), 1)
	_tent(kit, 0.55, Vector3(-1.6, 0, 1.2), GREEN)
	_solid(kit, root)
	var ball := LevelKit.place(root, _earth(1.45, 26, true), Vector3(0, 2.62, 0))
	ball.rotation.z = 0.41
	realm.spin(ball, Vector3.UP, 0.25)
	_halo(root, Vector3(0, 2.62, 0), 4.2, 0.4)

## The shelf ends. The ladder does not.
func _mark_ladder(pos: Vector3) -> void:
	var root := _front(pos, 0.12)
	var kit := LevelKit.new()
	_case(kit, 4.7, 4.3, 1.0, 4, Vector3(0, 0, -0.9), Basis.IDENTITY, 5)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.1, 0.1, 0.5), Vector3(side * 2.2, 3.72, -0.2), BRASS, 0.02)
	_rod(kit, Vector3(-2.35, 3.72, 0.02), Vector3(2.35, 3.72, 0.02), 0.06, BRASS)
	_pile(kit, Vector3(2.0, 0, 1.4), 4, Vector3(0.8, 0.2, 1.0), 3)
	_solid(kit, root)
	var steps := LevelKit.new()
	var lean := Basis(Vector3.RIGHT, -0.24)
	for side: float in [-1.0, 1.0]:
		steps.at(Vector3.ZERO, lean).box(Vector3(0.12, 6.9, 0.16), Vector3(side * 0.42, 3.4, 0), OCHRE, 0.03)
	for i in 11:
		steps.box(Vector3(0.8, 0.09, 0.18), Vector3(0, 0.45 + i * 0.6, 0), OCHRE.lightened(0.15), 0.02)
	steps.at(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:          # wheels
		steps.at(Vector3(side * 0.42, 0.13, 0.02), Basis(Vector3.BACK, PI / 2.0)).lathe([[0.0, -0.06, BRASS], [0.15, -0.06, BRASS], [0.15, 0.06, BRASS], [0.0, 0.06, BRASS]], 10)
	var node := _solid(steps, root, Vector3(-1.3, 0, 0.98))
	var tw := node.create_tween().set_loops()
	tw.tween_interval(2.5)
	tw.tween_property(node, "position:x", 1.2, 3.2).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(2.5)
	tw.tween_property(node, "position:x", -1.3, 3.2).set_trans(Tween.TRANS_SINE)

## Every book has a card in here, even the ones that were never written.
func _mark_drawers(pos: Vector3) -> void:
	var root := _front(pos, 0.15)
	var kit := LevelKit.new()
	kit.box(Vector3(4.4, 3.5, 1.3), Vector3(0, 1.95, -0.7), OAK, 0.06).box(Vector3(4.7, 0.26, 1.6), Vector3(0, 3.78, -0.7), OAK.lightened(0.12), 0.06).box(Vector3(4.6, 0.3, 1.5), Vector3(0, 0.15, -0.7), DARK, 0.05)
	for x in 5:
		for y in 4:
			var out: float = {[1, 2]: 0.8, [3, 1]: 2.3, [4, 3]: 0.5, [0, 0]: 0.6}.get([x, y], 0.0)
			var at := Vector3((x - 2) * 0.84, 0.75 + y * 0.8, -0.05 + out)
			kit.box(Vector3(0.76, 0.7, 0.1), at, OAK.lightened(0.16), 0.03).box(Vector3(0.4, 0.2, 0.04), at + Vector3(0, 0.12, 0.06), PAPER, 0.01).box(Vector3(0.46, 0.26, 0.03), at + Vector3(0, 0.12, 0.055), BRASS, 0.01)
			kit.ball(0.07, at + Vector3(0, -0.15, 0.1), BRASS, 7)
			if out > 0.0:
				kit.box(Vector3(0.68, 0.08, out), at + Vector3(0, -0.3, -out * 0.5), OAK, 0.01)
				for side: float in [-1.0, 1.0]:
					kit.box(Vector3(0.05, 0.45, out), at + Vector3(side * 0.33, -0.12, -out * 0.5), OAK, 0.01)
				for i in int(out / 0.13):
					kit.at(at + Vector3(0, 0.03 + 0.05 * absf(sin(i * 1.7)), -0.12 - i * 0.13), Basis(Vector3.RIGHT, -0.12)).box(Vector3(0.56, 0.5, 0.03), Vector3.ZERO, [PAPER, PAPER.darkened(0.07), Color("a8d0c0")][i % 3 if i % 7 else 2], 0.005)
				kit.at(Vector3.ZERO)
	# A desk bell and a lamp nobody has put out.
	kit.lathe([[0.3, 3.91, DARK], [0.3, 3.96, DARK], [0.26, 3.98, BRASS], [0.2, 4.16, BRASS], [0.0, 4.24, BRASS]], 12, Vector3(1.2, 0, -0.5)).ball(0.05, Vector3(1.2, 4.27, -0.5), BRASS, 6)
	_candle(kit, 0.8, 0.16, Vector3(-1.4, 3.9, -0.7))
	for i in 4:
		LibraryKit.page(kit, Vector2(0.55, 0.4), Vector3(1.6 - i * 0.9, 0.03, 1.5 + 0.35 * (i % 2)), Basis(Vector3.UP, i * 1.1), 3)
	_solid(kit, root)
	_halo(root, Vector3(-1.4, 5.0, -0.7), 1.5)

## A map so good that its mountains stand up.
func _mark_atlas(pos: Vector3) -> void:
	var root := _front(pos, 0.0)
	var kit := LevelKit.new()
	var lean := Basis(Vector3.RIGHT, 0.5)
	var at := Vector3(0, 1.75, 0)
	kit.box(Vector3(3.4, 0.3, 2.2), Vector3(0, 0.15, 0), OAK, 0.06)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.3, 1.7, 1.5), Vector3(side * 1.2, 1.0, -0.1), OAK, 0.06)
	kit.at(at + lean * Vector3(0, -0.28, 0), lean).box(Vector3(5.0, 0.18, 3.6), Vector3.ZERO, OAK.lightened(0.1), 0.05).box(Vector3(5.0, 0.3, 0.16), Vector3(0, 0.14, 1.75), BRASS, 0.04)
	_open_book(kit, 4.8, at, lean, Color("a4d4d8"), 0, GREEN)
	kit.at(at + lean * Vector3(0, 0.27, 0), lean)
	for land in [[-1.35, -0.45, 0.75, 0.5], [-1.0, 0.45, 0.5, 0.7], [-1.75, 0.55, 0.3, 0.35], [1.3, 0.3, 0.85, 0.6], [0.95, -0.7, 0.45, 0.35], [1.85, -0.75, 0.3, 0.3]]:
		kit.lathe([[1.0, -0.06, PAPER], [0.94, 0.02, PAPER], [0.9, 0.03, Color("84bc7c")], [0.0, 0.05, Color("9acb8a")]], 9, Vector3(land[0], 0, land[1]), Vector3(land[2], 1, land[3]))
	for hill in [[-1.4, -0.45, 0.75], [-1.05, -0.35, 0.5], [1.25, 0.2, 0.95], [1.65, 0.35, 0.6], [0.9, 0.45, 0.5]]:
		var tall: float = hill[2]
		kit.lathe([[tall * 0.42, 0.02, [GREEN, GREEN.lightened(0.18)]], [tall * 0.16, tall * 0.7, [PAPER.lightened(0.4), PAPER]], [0.0, tall, PAPER]], 6, Vector3(hill[0], 0, hill[1]))
	# A paper ship on its way over the fold, and the line it has drawn.
	for i in 6:
		kit.box(Vector3(0.13, 0.03, 0.05), Vector3(-0.7 + i * 0.2, 0.02, 0.95 - 0.1 * sin(i)), NAVY, 0.004)
	kit.at(at + lean * Vector3(0.62, 0.36, 0.85), lean * Basis(Vector3.RIGHT, -0.5))
	for face: float in [-1.0, 1.0]:
		kit.tri(Vector3(-0.35, 0.2, 0.06 * face), Vector3(0.35, 0.2, 0.06 * face), Vector3(0, -0.1, 0.12 * face), PAPER.lightened(0.4), Vector3(0, 0, face))
		kit.tri(Vector3(-0.2, 0.16, 0.0), Vector3(0.2, 0.16, 0.0), Vector3(0, 0.62, 0), PAPER.lightened(0.6) if face > 0.0 else PAPER, Vector3(0, 0, face))
	kit.at(at + lean * Vector3(0, 0.3, 0), lean)
	LibraryKit.star(kit, 0.36, at + lean * Vector3(1.95, 0.34, 1.15), lean * FLAT, BRASS)
	LibraryKit.ribbon(kit, [at + lean * Vector3(0, 0.1, 1.5), at + lean * Vector3(0, -0.1, 1.9), at + lean * Vector3(0.05, -0.2, 1.95) + Vector3.DOWN * 0.6, Vector3(0.12, 0.3, 1.75)], 0.34, OCHRE)
	_solid(kit, root)

## One bottle, one elbow.
func _mark_ink(pos: Vector3) -> void:
	var root := _front(pos, 0.15)
	var kit := LevelKit.new()
	var wet := LibraryKit.INK
	for spot in [[0.0, 0.6, 1.9], [1.5, 1.2, 0.95], [-1.4, 1.3, 1.0], [0.5, 2.0, 0.8], [2.2, 0.4, 0.4], [-2.1, 2.0, 0.28], [1.5, 2.2, 0.24]]:
		kit.lathe([[spot[2], 0.0, wet], [spot[2] * 0.95, 0.05, wet.lightened(0.08)], [0.0, 0.07, wet]], 18, Vector3(spot[0], 0, spot[1]))
		kit.ball(spot[2] * 0.14, Vector3(spot[0] - spot[2] * 0.4, 0.07, spot[1] + spot[2] * 0.3), Color("8fb4e8"), 7, Vector3(1.8, 0.15, 0.8))
	_ink_pot(kit, 1.35, Vector3(-0.3, 0.02, -0.7), NAVY.lightened(0.1))
	for i in 5:           # it ran over
		var x := -0.75 + 0.24 * i
		var long := 0.5 + 0.35 * absf(sin(i * 2.2))
		kit.box(Vector3(0.17, long, 0.1), Vector3(x, 2.05 - long * 0.5, -0.7 + sqrt(maxf(0.7 - x * x * 0.8, 0.05)) * 0.92), wet, 0.05)
	_quill(kit, 3.3, Color("7fc0b0"), Vector3(-0.2, 1.8, -0.75), Basis(Vector3.BACK, -0.1))
	# Somebody small walked through it.
	for i in 6:
		kit.lathe([[0.1, 0.0, wet], [0.0, 0.03, wet]], 7, Vector3(1.5 + 0.2 * i, 0, 2.0 + (0.12 if i % 2 else -0.1) + 0.1 * i), Vector3(1.4, 1, 0.8))
	LibraryKit.page(kit, Vector2(1.5, 1.1), Vector3(1.6, 0.06, -0.8), Basis(Vector3.UP, 0.4), 5)
	_solid(kit, root)

## Card walls that fold away when the story is over. It never was.
func _castle(kit: LevelKit) -> void:
	_open_book(kit, 5.2, Vector3(0, 0.22, 0.2), Basis.IDENTITY, Color("a8cf9c"), 0, NAVY)
	kit.at(Vector3.ZERO)
	var base := 0.4
	var wall := func(wide: float, tall: float, at: Vector3, color: Color, teeth: int):
		kit.box(Vector3(wide, tall, 0.09), at + Vector3.UP * tall * 0.5, color, 0.012)
		for i in teeth:
			kit.box(Vector3(wide / teeth * 0.56, 0.26, 0.09), at + Vector3((i - (teeth - 1) * 0.5) * wide / teeth, tall + 0.11, 0), color, 0.012)
	for hill in [[-1.7, -1.1, 1.0], [1.6, -1.2, 1.25], [0.0, -1.4, 0.9]]:          # hills behind
		kit.ball(hill[2], Vector3(hill[0], base, hill[1]), Color("6fae8a"), 14, Vector3(1.3, 1, 0.06))
	wall.call(2.9, 2.0, Vector3(0, base, -0.75), PAPER.darkened(0.14), 7)
	for side: float in [-1.0, 1.0]:
		wall.call(0.95, 2.7, Vector3(side * 1.4, base, -0.35), PAPER.darkened(0.05), 3)
		kit.box(Vector3(0.24, 0.5, 0.11), Vector3(side * 1.4, base + 1.9, -0.34), NAVY, 0.02)
		_spire(kit, 0.62, 1.05, Vector3(side * 1.4, base + 2.7, -0.42), LibraryKit.TEAL)
	wall.call(1.15, 3.5, Vector3(0, base, -1.0), PAPER, 4)
	_spire(kit, 0.75, 1.2, Vector3(0, base + 3.5, -1.06), NAVY)
	kit.box(Vector3(0.3, 0.6, 0.11), Vector3(0, base + 2.7, -0.99), LAMP, 0.02)
	wall.call(2.2, 1.15, Vector3(0, base, 0.15), PAPER.lightened(0.3), 6)
	kit.box(Vector3(0.66, 0.8, 0.11), Vector3(0, base + 0.38, 0.16), DARK, 0.02).ball(0.33, Vector3(0, base + 0.78, 0.16), DARK, 12, Vector3(1, 1, 0.17))
	# Paper trees, and the tabs that hold it all.
	for tree in [[-1.9, 0.5, 0.95], [-1.35, 0.95, 0.7], [1.85, 0.45, 0.9], [1.4, 1.05, 0.65]]:
		var h: float = tree[2]
		for face: float in [-1.0, 1.0]:
			kit.tri(Vector3(tree[0] - h * 0.4, base + 0.12, tree[1] + 0.02 * face), Vector3(tree[0] + h * 0.4, base + 0.12, tree[1] + 0.02 * face), Vector3(tree[0], base + h * 1.3, tree[1] + 0.02 * face), GREEN.lightened(0.12), Vector3(0, 0, face))
		kit.box(Vector3(0.09, 0.2, 0.04), Vector3(tree[0], base + 0.05, tree[1]), OAK, 0.005)
	kit.box(Vector3(0.7, 0.05, 0.6), Vector3(0, base - 0.02, 1.75), OCHRE, 0.02)

func _spire(kit: LevelKit, half: float, tall: float, pos: Vector3, color: Color) -> void:
	for face: float in [-1.0, 1.0]:
		var z := Vector3(0, 0, 0.05 * face)
		kit.tri(pos + z + Vector3(-half, 0.2, 0), pos + z + Vector3(half, 0.2, 0), pos + z + Vector3(0, 0.2 + tall, 0), color, Vector3(0, 0, face))
	for side: float in [-1.0, 1.0]:
		kit.quad(pos + Vector3(side * half, 0.2, -0.05), pos + Vector3(side * half, 0.2, 0.05), pos + Vector3(0, 0.2 + tall, 0.05), pos + Vector3(0, 0.2 + tall, -0.05), color.lightened(0.2), Vector3(side, 1, 0))
	kit.quad(pos + Vector3(-half, 0.2, -0.05), pos + Vector3(half, 0.2, -0.05), pos + Vector3(half, 0.2, 0.05), pos + Vector3(-half, 0.2, 0.05), color, Vector3.DOWN)

func _mark_castle(pos: Vector3) -> void:
	var root := _front(pos, 0.1)
	var kit := LevelKit.new()
	_castle(kit)
	_solid(kit, root)
	var flag := LevelKit.new()
	_rod(flag, Vector3.ZERO, Vector3(0, 0.9, 0), 0.03, BRASS, 5)
	for face: float in [-1.0, 1.0]:
		flag.tri(Vector3(0, 0.88, 0.01 * face), Vector3(0, 0.5, 0.01 * face), Vector3(0.6, 0.69, 0.01 * face), OCHRE, Vector3(0, 0, face))
	_solid(flag, root, Vector3(0, 5.0, -1.06))
	_halo(root, Vector3(0, 3.1, -0.85), 1.2)

## Whoever borrowed all of these is not coming back.
func _mark_overdue(pos: Vector3) -> void:
	var root := _front(pos, 0.2)
	var kit := LevelKit.new()
	var y := 0.0
	for i in 9:
		var thick := 0.42 + 0.16 * absf(sin(i * 2.1))
		var small := 1.0 - 0.045 * i
		LibraryKit.book(kit, Vector3(1.9 * small, thick, 2.5 * small), Vector3(sin(i * 0.55) * 0.42, y, cos(i * 0.9) * 0.12 - 0.3), Basis(Vector3.UP, PI / 2.0 + sin(i * 2.6) * 0.3), _cover(i + i / 4), i % 4 == 1)
		y += thick
	_tea(kit, Vector3(sin(4.4) * 0.42, y, -0.3), 0.3)
	_pile(kit, Vector3(-1.75, 0, 1.0), 3, Vector3(0.75, 0.2, 0.95), 1)
	# The card that says so, on a stand.
	kit.at(Vector3(1.35, 0.75, 1.45), Basis(Vector3.RIGHT, -0.2)).box(Vector3(1.9, 1.15, 0.08), Vector3.ZERO, PAPER, 0.02).box(Vector3(1.9, 0.2, 0.09), Vector3(0, 0.48, 0), NAVY, 0.02)
	kit.at(Vector3.ZERO).box(Vector3(0.14, 0.8, 0.12), Vector3(1.35, 0.4, 1.28), OAK, 0.03).box(Vector3(1.0, 0.1, 0.6), Vector3(1.35, 0.05, 1.35), OAK, 0.03)
	_solid(kit, root)
	_letters(root, tr("LATE!"), 0.6, Vector3(1.35, 0.68, 1.51), LibraryKit.TEAL.darkened(0.2), Basis(Vector3.RIGHT, -0.2) * Basis(Vector3.BACK, 0.1))

# --- The island in the globe ---------------------------------------------------------------------------------

## The castle, a lamp, a quill and a leaning pile: recognised even at the size of a snow globe.
func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	var castle := LevelKit.new()
	_castle(castle)
	_solid(castle, root, Vector3(-0.6, 0, -2.2)).scale = Vector3.ONE * 1.55
	var things := LevelKit.new()
	_pile(things, Vector3(6.4, 0, 0.6), 7, Vector3(2.3, 0.62, 3.0), 0, 0.03)
	_ink_pot(things, 1.1, Vector3(-6.4, 0, 1.6))
	_quill(things, 5.0, Color("7fc0b0"), Vector3(-6.4, 1.3, 1.6), Basis(Vector3.BACK, 0.12))
	_open_book(things, 4.4, Vector3(-1.4, 0.2, 5.4), Basis(Vector3.UP, 0.2))
	_solid(things, root)
	for part in [_lamp_mesh(), _bulb_mesh()]:
		var lamp := LevelKit.place(root, part, Vector3(3.6, 0, 4.6))
		lamp.scale = Vector3.ONE * 2.0
	for info in [[0, Color("4f9a72"), Vector3(-6.4, 0, -4.2), 6.4], [0, Color("4f9a72"), Vector3(5.6, 0, -5.4), 6.8], [3, BRASS, Vector3(3.6, 0, -7.4), 4.6]]:
		LevelKit.place(root, _tree_mesh(info[0], info[1]), info[2]).scale = Vector3.ONE * info[3]

# --- Far away ---------------------------------------------------------------------------------------------------

## Books that drift by, with something on them that somebody will miss.
func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.6, 0.6)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.2)
	var kit := LevelKit.new()
	var first := rng.randi() % 4
	for i in 3:
		LibraryKit.book(kit, Vector3(size * (1.7 - 0.25 * i), size * 0.36, size * (2.1 - 0.3 * i)), Vector3(0.1 * i, -size * 0.37 * (i + 1), 0), Basis(Vector3.UP, 0.3 * i), Color(colors.lip).darkened(0.12) if i == 0 else _cover(first + i), i == 0)
	match rng.randi() % 4:
		0: _open_book(kit, size * 1.2, Vector3(0, 0.08, size * 0.2), Basis.IDENTITY)
		1: _tea(kit, Vector3(0, 0, size * 0.2), size * 0.34)
		2: _tent(kit, size * 0.6, Vector3(0, 0, size * 0.2), _cover(first + 3))
		_:
			_ink_pot(kit, size * 0.32, Vector3.ZERO)
			_quill(kit, size * 1.3, Color("7fc0b0"), Vector3(0, size * 0.4, 0))
	kit.node(root)
	var node := LevelKit.place(root, _tree_mesh([0, 1, 3][rng.randi() % 3], Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(-size * 0.5, 0, -size * 0.65))
	node.scale = Vector3.ONE * rng.randf_range(2.0, 2.8)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
