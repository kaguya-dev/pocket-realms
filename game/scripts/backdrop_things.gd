class_name BackdropThings
extends RefCounted
## What stands and floats behind each world, see Backdrop. Everything is far too big or far too far away to walk on, and the first
## things of every depth are the ones that weak PCs show, too. Runs on a worker thread: no nodes, no shared materials.
## Colours are those of the thing itself; Backdrop's material makes them pale.

## Of each world, for far, mid and near: how much of the sky's colour covers them, how much more in the distance, how much colour is lost.
const VEIL := {
	"forest": [[0.5, 0.32, 0.15], [0.42, 0.3, 0.12], [0.34, 0.3, 0.08]],
	"haunted": [[0.54, 0.32, 0.15], [0.5, 0.3, 0.12], [0.42, 0.3, 0.08]],
	"future": [[0.52, 0.32, 0.15], [0.5, 0.3, 0.12], [0.4, 0.3, 0.08]],
	"desert": [[0.46, 0.32, 0.05], [0.42, 0.3, 0.05], [0.34, 0.3, 0.05]],
	"frozen": [[0.6, 0.3, 0.2], [0.48, 0.3, 0.12], [0.36, 0.3, 0.08]],
	"table": [[0.52, 0.32, 0.1], [0.46, 0.3, 0.1], [0.36, 0.3, 0.08]],
	"library": [[0.56, 0.32, 0.08], [0.48, 0.3, 0.12], [0.38, 0.3, 0.08]],
	"circus": [[0.52, 0.32, 0.1], [0.46, 0.3, 0.1], [0.36, 0.3, 0.08]]}
const FLOOR := 46.0                   ## metres down to what everything of "far" stands on
const BRASS := Color("e8b44a")
const CREAM := Color("fff0d8")

var back: Backdrop
var rng := RandomNumberGenerator.new()
static var _shapes := {}              # made once per start of the game
static var _lock := Mutex.new()

func _init(the_backdrop: Backdrop, the_seed: int) -> void:
	back = the_backdrop
	rng.seed = the_seed ^ 0xBACD

func fill(world_id: String) -> void:
	match world_id:
		"haunted": _haunted()
		"future": _future()
		"desert": _desert()
		"frozen": _frozen()
		"table": _table()
		"library": _library()
		"circus": BackdropCircus.fill(self)
		_: _forest()

# --- Putting down ----------------------------------------------------------------------

## On the floor of the room.
func stand(shape: Array, right: float, ahead: float, size: float, turn := 0.0, lean := Vector3.ZERO, lift := 0.0, move := 0.0) -> void:
	back.put("far", shape, Backdrop.spot(right, ahead, FLOOR - lift), size, turn, move, lean)

## In the air. Places are spread evenly over the tile that comes back, `number` of `of`.
func drift(shapes: Array, many: int, sizes: Vector2, lean := 0.25, move := 0.8) -> void:
	if not back.more(): many = many / 2
	var columns := ceili(sqrt(many * 1.15))
	var rows := ceili(float(many) / columns)
	for i in many:
		var right := ((i % columns) + rng.randf_range(0.2, 0.8) + 0.5 * (i / columns % 2)) / columns * Backdrop.TILE.x
		var ahead := (i / columns + rng.randf_range(0.2, 0.8)) / rows * Backdrop.TILE.y
		var spins := move if i % 3 else -0.1
		back.put("mid", shapes[i % shapes.size()], Backdrop.spot(right, ahead, rng.randf_range(17.0, 27.0)), rng.randf_range(sizes.x, sizes.y),
			rng.randf_range(-0.7, 0.7), spins, Vector3(rng.randf_range(-lean, lean), 0.0, rng.randf_range(-lean, lean)))

## Around every island, where nothing else is.
func scatter(shapes: Array, sizes: Vector2, lean := 0.5) -> void:
	var many := 7 if back.more() else 3
	for island: Dictionary in back.realm.islands:
		for i in many:
			for attempt in 6:
				var way := LevelPlan.toward(rng.randf() * TAU)
				var at: Vector3 = island.center + way * (island.radius * 1.2 + rng.randf_range(4.0, 13.0))
				var size := rng.randf_range(sizes.x, sizes.y)
				if not back.realm._is_open_sky(at, Backdrop.ROOM): continue
				back.put("near%d" % (island.index / 3 if back.more() else 0), shapes[rng.randi() % shapes.size()], at + Vector3.DOWN * rng.randf_range(7.0, 13.0), size, rng.randf_range(-1.0, 1.0),
					0.35 if i % 2 else -0.22, Vector3(rng.randf_range(-lean, lean), 0.0, rng.randf_range(-lean, lean)))
				break

## Boards from left to right, each a little different, up to where the table ends. glow: where a lamp shines on it.
func floor_of(colors: Array, deep := 7.0, long := 26.0, gap := Color(0, 0, 0, 0), glow := Vector2(-24, 62), upto := 82.0) -> void:
	var kit := LevelKit.new()
	var z := -76.0              # some of it is behind the camera, for films
	var row := 0
	while z < upto:
		var x := -130.0 - long * 0.37 * (row % 3)
		while x < 130.0:
			var color: Color = colors[rng.randi() % colors.size()]
			color = color.lightened(0.22 * smoothstep(46.0, 6.0, Vector2(x + long / 2.0, z + deep / 2.0).distance_to(glow)))
			var seam := 0.16 if gap.a > 0.0 else 0.0
			kit.quad(Vector3(x + seam, 0, -z - seam), Vector3(x + long - seam, 0, -z - seam), Vector3(x + long - seam, 0, -z - deep + seam), Vector3(x + seam, 0, -z - deep + seam), color, Vector3.UP)
			x += long
		if gap.a > 0.0:
			for i in 9:
				kit.quad(Vector3(i * 32.0 - 144.0, -0.3, -z), Vector3(i * 32.0 - 112.0, -0.3, -z), Vector3(i * 32.0 - 112.0, -0.3, -z - deep), Vector3(i * 32.0 - 144.0, -0.3, -z - deep), gap, Vector3.UP)
		z += deep
		row += 1
	# Its thick edge, away from the camera, catches the light.
	for i in 9:
		kit.box(Vector3(32.0, 2.4, 1.6), Vector3(i * 32.0 - 128.0, -0.6, -z), (colors[0] as Color).lightened(0.12), 0.5)
	stand(_of(kit), 0.0, 0.0, 1.0)

# --- Shapes ------------------------------------------------------------------------------

## A lamp's colour: it shines by itself.
static func lit(color: Color) -> Color: return Color(color, 0.0)

static func _of(kit: LevelKit) -> Array: return [kit._verts, kit._normals, kit._colors]

## A shape built once: [points, normals, colours].
static func kit(key: String, build: Callable) -> Array:
	_lock.lock()
	if not _shapes.has(key):
		var made := LevelKit.new()
		build.call(made)
		_shapes[key] = _of(made)
	var out: Array = _shapes[key]
	_lock.unlock()
	return out

## A sculpted piece as it looks from far away. leaves: the dye of its white parts.
static func piece(name: String, leaves := Color(0, 0, 0, 0)) -> Array:
	var key := name + leaves.to_html()
	_lock.lock()
	if not _shapes.has(key): _shapes[key] = _open("scene_" + name, leaves)
	var out: Array = _shapes[key]
	_lock.unlock()
	return out

## Reads the piece by itself: the shelf of open ones in LookParts belongs to the main thread.
static func _open(name: String, leaves: Color) -> Array:
	var store := CraftThings.all()
	if not store.pressed.has(name): return []
	var m: Dictionary = bytes_to_var((store.pressed[name][1] as PackedByteArray).decompress(store.pressed[name][0], FileAccess.COMPRESSION_ZSTD))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for i: int in m.i2:
		if m.k[i * 4 + 3] > 127: continue          # a second side, see CraftBacks
		var color: Color = m.c[i]
		var dyed := leaves.a > 0.0 and color.a * 255.0 > 0.5
		if dyed: color = Color(color.r * leaves.r, color.g * leaves.g, color.b * leaves.b)
		v.append(m.v[i])
		n.append(m.n[i])
		c.append(Color(color, 0.0 if m.k[i * 4 + 3] & 15 == LookParts.Kind.GLOW else 1.0))
	return [v, n, c]

static func button(color: Color) -> Array:
	return kit("button" + color.to_html(), func(k: LevelKit):
		k.lathe([[0.0, -0.14, color], [0.8, -0.14, color.darkened(0.15)], [1.0, 0.0, color], [0.92, 0.16, color.lightened(0.15)], [0.74, 0.16, color.darkened(0.12)], [0.68, 0.06, color], [0.0, 0.06, color]], 14)
		for x: float in [-0.22, 0.22]:
			for z: float in [-0.22, 0.22]: k.lathe([[0.12, 0.075, color.darkened(0.5)], [0.0, 0.075, color.darkened(0.5)]], 6, Vector3(x, 0, z)))

static func wool(color: Color) -> Array:
	return kit("wool" + color.to_html(), func(k: LevelKit):
		k.ball(1.0, Vector3.ZERO, color, 14)
		# Threads around it, each way another.
		for i in 5:
			k.at(Vector3.ZERO, Basis.from_euler(Vector3(i * 1.1, i * 2.3, i * 0.7)))
			var tone := color.lightened(0.16) if i % 2 else color.darkened(0.14)
			k.lathe([[0.985, -0.09, tone], [1.05, 0.0, tone], [0.985, 0.09, tone]], 14)
		k.at(Vector3.ZERO))

static func pencil(color: Color) -> Array:
	return kit("pencil" + color.to_html(), func(k: LevelKit):
		k.lathe([[0.0, 0.0, Color("ff9fae")], [0.42, 0.0, Color("ff9fae")], [0.42, 0.7, BRASS], [0.46, 0.7, BRASS], [0.46, 1.3, color], [0.46, 8.0, Color("f2cf9c")], [0.13, 9.3, color.darkened(0.35)], [0.0, 9.7, color.darkened(0.35)]], 6))

static func bauble(color: Color, band: Color) -> Array:
	return kit("bauble" + color.to_html() + band.to_html(), func(k: LevelKit):
		var rows := []
		for i in 11:
			var a := PI * i / 10.0 - PI / 2.0
			rows.append([cos(a), sin(a), band if i in [4, 5] else color.lightened(0.05 * (i % 2))])
		k.lathe(rows, 16)
		k.lathe([[0.24, 0.95, BRASS], [0.2, 1.2, BRASS], [0.0, 1.22, BRASS]], 10)
		k.box(Vector3(0.035, 7.0, 0.035), Vector3(0, 4.7, 0), CREAM, 0.0))

## A patchwork balloon with a thimble for a basket.
static func balloon(one: Color, two: Color) -> Array:
	return kit("balloon" + one.to_html() + two.to_html(), func(k: LevelKit):
		var strips := [one, one, two, two, CREAM, CREAM]
		var rows := []
		for i in 10:
			var a := PI * i / 9.0 - PI / 2.0
			rows.append([cos(a) * (1.0 if a > 0.0 else 1.0 - 0.28 * sin(-a)), sin(a) * (1.0 if a > 0.0 else 1.3), strips])
		k.lathe(rows, 18)
		k.lathe([[0.985, -0.06, one.darkened(0.25)], [1.03, 0.0, one.darkened(0.25)], [0.985, 0.06, one.darkened(0.25)]], 18)
		k.lathe([[0.0, -2.2, BRASS], [0.2, -2.2, BRASS], [0.27, -1.8, BRASS.lightened(0.2)], [0.3, -1.74, BRASS], [0.0, -1.76, BRASS.darkened(0.3)]], 10)
		for i in 4:
			var way := Vector3(sin(i * PI / 2.0 + 0.8), 0, cos(i * PI / 2.0 + 0.8))
			k.quad(way * 0.26 + Vector3(0, -1.76, 0), way * 0.3 + Vector3(0, -1.76, 0), way * 0.42 + Vector3(0, -1.1, 0), way * 0.38 + Vector3(0, -1.1, 0), CREAM, Vector3(way.z, 0, -way.x)))

static func leaf(color: Color) -> Array:
	return kit("leaf" + color.to_html(), func(k: LevelKit):
		var rim := [Vector3(0, 0, 1.0), Vector3(0.42, 0.12, 0.45), Vector3(0.5, 0.14, -0.1), Vector3(0.26, 0.08, -0.65), Vector3(0, 0, -1.0), Vector3(-0.26, 0.08, -0.65), Vector3(-0.5, 0.14, -0.1), Vector3(-0.42, 0.12, 0.45)]
		for i in 8:
			for side: float in [1.0, -1.0]: k.tri(Vector3.ZERO, rim[i], rim[(i + 1) % 8], color if i < 4 else color.lightened(0.1), Vector3.UP * side)
		k.box(Vector3(0.05, 0.05, 2.3), Vector3(0, 0.02, 0.1), CREAM, 0.0))

## Round and soft, with pins in it.
static func pincushion(color: Color) -> Array:
	return kit("pins" + color.to_html(), func(k: LevelKit):
		k.ball(1.0, Vector3(0, 0.62, 0), color, 14, Vector3(1.15, 0.72, 1.15))
		for i in 6: k.at(Vector3(0, 1.3, 0), Basis(Vector3.UP, TAU * i / 6.0)).ball(0.16, Vector3(0, -0.02, 0.3), Color("7fb86a"), 6, Vector3(0.8, 0.35, 2.4))
		for i in 7:
			var turn := Basis(Vector3.UP, i * 2.1) * Basis(Vector3.RIGHT, 0.35 + 0.12 * (i % 3))
			k.at(Vector3(0, 0.6, 0), turn).box(Vector3(0.035, 1.5, 0.035), Vector3(0, 0.95, 0), Color("dfe4ee"), 0.0).ball(0.11, Vector3(0, 1.75, 0), [Color("ffd84a"), Color("7fc4d8"), CREAM][i % 3], 7)
		k.at(Vector3.ZERO))

static func scissors() -> Array:
	return kit("scissors", func(k: LevelKit):
		for side: float in [-1.0, 1.0]:
			k.at(Vector3.ZERO, Basis(Vector3.UP, side * 0.3))
			k.quad(Vector3(-0.24, 0.12 + 0.1 * side, 0.6), Vector3(0.24, 0.12 + 0.1 * side, 0.6), Vector3(0.05, 0.12 + 0.1 * side, -4.2), Vector3(-0.05, 0.12 + 0.1 * side, -4.2), Color("d5dbe8"), Vector3.UP)
			for i in 12:
				k.at(Basis(Vector3.UP, side * 0.3) * Vector3(side * 0.35, 0.15, 1.7) , Basis(Vector3.UP, TAU * i / 12.0)).box(Vector3(0.56, 0.4, 0.34), Vector3(0, 0, 0.9), Color("e4574f"), 0.1)
		k.at(Vector3.ZERO).lathe([[0.2, 0.2, BRASS], [0.16, 0.36, BRASS], [0.0, 0.38, BRASS]], 9))

static func ghost(color: Color) -> Array:
	return kit("ghost" + color.to_html(), func(k: LevelKit):
		var rows := [[1.0, -1.1, color.darkened(0.08)], [0.78, -0.3, color], [0.66, 0.4, color], [0.5, 0.85, color.lightened(0.1)], [0.24, 1.12, color.lightened(0.1)], [0.0, 1.18, color.lightened(0.1)]]
		k.lathe(rows, 12)
		# The corners of the handkerchief hang down.
		for i in 4: k.at(Vector3(0, -1.05, 0), Basis(Vector3.UP, i * PI / 2.0 + 0.4)).tri(Vector3(-0.5, 0.06, 0.86), Vector3(0.5, 0.06, 0.86), Vector3(0, -0.75, 1.25), color.darkened(0.08), Vector3.BACK)
		k.at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]: k.ball(0.11, Vector3(side * 0.24, 0.45, 0.6), Color("4a3a6a"), 6, Vector3(1, 1.4, 0.5)))

static func door_key(color: Color) -> Array:
	return kit("key" + color.to_html(), func(k: LevelKit):
		for i in 10: k.at(Vector3(0, 1.5, 0), Basis(Vector3.BACK, TAU * i / 10.0)).box(Vector3(0.5, 0.26, 0.26), Vector3(0, 0.62, 0), color, 0.07)
		k.at(Vector3.ZERO).box(Vector3(0.24, 2.7, 0.24), Vector3(0, -0.45, 0), color, 0.06).box(Vector3(0.7, 0.24, 0.2), Vector3(0.36, -1.6, 0), color, 0.05).box(Vector3(0.5, 0.24, 0.2), Vector3(0.28, -1.15, 0), color, 0.05))

## Thick, dripping, and with a flame.
static func candle(color: Color) -> Array:
	return kit("candle" + color.to_html(), func(k: LevelKit):
		k.lathe([[0.0, 0.0, BRASS], [1.5, 0.0, BRASS.darkened(0.2)], [1.7, 0.35, BRASS], [1.3, 0.3, BRASS.darkened(0.25)], [0.8, 0.3, color], [0.74, 3.6, color], [0.62, 3.75, color.lightened(0.2)], [0.0, 3.6, color.darkened(0.1)]], 14)
		for i in 5: k.ball(0.17, Vector3(sin(i * 1.4) * 0.72, 3.4 - 0.35 * (i % 3), cos(i * 1.4) * 0.72), color.lightened(0.1), 6, Vector3(1, 2.4, 1))
		k.lathe([[0.0, 3.7, lit(Color("ff9a3c"))], [0.3, 4.1, lit(Color("ffb84a"))], [0.2, 4.6, lit(Color("ffe08a"))], [0.0, 5.2, lit(Color("fff0b8"))]], 9))

static func hat_box(color: Color, band: Color) -> Array:
	return kit("hatbox" + color.to_html(), func(k: LevelKit):
		k.lathe([[0.0, 0.0, color], [1.5, 0.0, [color, color.lightened(0.18)]], [1.5, 1.3, band], [1.62, 1.3, band], [1.62, 1.75, band.lightened(0.15)], [1.5, 1.85, color.lightened(0.1)], [0.0, 1.85, color]], 20)
		for side: float in [-1.0, 1.0]: k.ball(0.34, Vector3(side * 0.36, 2.0, 0), band.lightened(0.2), 7, Vector3(1.2, 0.55, 0.7)))

static func trunk() -> Array:
	return kit("trunk", func(k: LevelKit):
		var wood := Color("9a6a5a")
		k.box(Vector3(5, 2.2, 3), Vector3(0, 1.1, 0), wood, 0.12)
		for i in 5: k.box(Vector3(5.1, 0.5, 1.3), Vector3(0, 2.3 + 0.65 * sin(PI * (i + 0.5) / 5.0), cos(PI * (i + 0.5) / 5.0) * 1.05), wood.lightened(0.08 * (i % 2)), 0.1)
		for x: float in [-1.7, 1.7]: k.box(Vector3(0.45, 3.0, 3.2), Vector3(x, 1.5, 0), BRASS, 0.08)
		k.box(Vector3(0.8, 0.9, 0.3), Vector3(0, 2.0, 1.6), BRASS.lightened(0.1), 0.08))

static func battery(color: Color) -> Array:
	return kit("battery" + color.to_html(), func(k: LevelKit):
		k.lathe([[0.0, 0.0, Color("c8ccd8")], [1.0, 0.0, Color("3a3f78")], [1.0, 2.8, color], [1.0, 4.2, color.lightened(0.15)], [0.92, 4.35, Color("c8ccd8")], [0.36, 4.35, Color("e6e9f2")], [0.36, 4.7, Color("e6e9f2")], [0.0, 4.7, Color("e6e9f2")]], 16)
		k.box(Vector3(0.7, 0.18, 0.1), Vector3(0, 3.5, 1.0), CREAM, 0.02).box(Vector3(0.18, 0.7, 0.1), Vector3(0, 3.5, 1.0), CREAM, 0.02))

static func resistor(one: Color, two: Color) -> Array:
	return kit("resistor" + one.to_html(), func(k: LevelKit):
		k.lathe([[0.0, -2.2, CREAM], [0.09, -2.2, Color("c8ccd8")], [0.09, -1.0, Color("e8c89a")], [0.42, -0.95, Color("e8c89a")], [0.46, -0.6, one], [0.4, -0.35, Color("e8c89a")], [0.4, -0.1, two], [0.4, 0.15, Color("e8c89a")], [0.4, 0.35, BRASS], [0.46, 0.6, Color("e8c89a")], [0.42, 0.95, Color("e8c89a")], [0.09, 1.0, Color("c8ccd8")], [0.09, 2.2, Color("c8ccd8")], [0.0, 2.2, CREAM]], 10))

## A radio valve: glass one can almost see through, and something warm in it.
static func valve() -> Array:
	return kit("valve", func(k: LevelKit):
		k.lathe([[0.0, 0.0, Color("4a4f8c")], [1.0, 0.0, Color("4a4f8c")], [1.0, 0.8, Color("6a70b8")], [0.94, 0.9, Color("9fb4e8")], [0.98, 1.4, Color("ffb070")], [1.0, 2.6, lit(Color("ffb070"))], [0.94, 3.4, Color("a8c4f0")], [0.6, 4.1, Color("c4dcff")], [0.2, 4.35, Color("dcecff")], [0.0, 4.7, Color("dcecff")]], 14))

static func bulb(color: Color) -> Array:
	return kit("bulb" + color.to_html(), func(k: LevelKit):
		k.lathe([[0.0, -1.5, BRASS], [0.3, -1.4, Color("c8ccd8")], [0.44, -1.1, Color("aab0c8")], [0.44, -0.7, color], [0.62, -0.4, lit(color)], [0.96, 0.15, lit(color)], [0.9, 0.65, lit(color.lightened(0.2))], [0.5, 1.05, lit(color.lightened(0.3))], [0.0, 1.15, lit(color.lightened(0.3))]], 14))

static func chip(legs: int) -> Array:
	return kit("chip%d" % legs, func(k: LevelKit):
		k.box(Vector3(legs * 0.8, 0.8, 2.6), Vector3(0, 0.7, 0), Color("4a4f8c"), 0.1)
		k.ball(0.22, Vector3(-legs * 0.3, 1.08, 0.7), CREAM, 7, Vector3(1, 0.3, 1))
		for i in legs:
			for side: float in [-1.0, 1.0]: k.box(Vector3(0.3, 0.7, 0.5), Vector3((i - (legs - 1) / 2.0) * 0.8, 0.35, side * 1.5), Color("d5dbe8"), 0.04))

static func nut(color: Color) -> Array:
	return kit("nut" + color.to_html(), func(k: LevelKit):
		k.lathe([[0.5, -0.32, color.darkened(0.3)], [0.9, -0.32, color.darkened(0.1)], [1.0, -0.2, color], [1.0, 0.2, color.lightened(0.1)], [0.9, 0.32, color.lightened(0.2)], [0.5, 0.32, color.darkened(0.2)], [0.5, -0.32, color.darkened(0.3)]], 6))

static func beach_ball(one: Color, two: Color) -> Array:
	return kit("beach" + one.to_html(), func(k: LevelKit):
		var rows := []
		for i in 9: rows.append([cos(PI * i / 8.0 - PI / 2.0), sin(PI * i / 8.0 - PI / 2.0), [one, one, CREAM, CREAM, two, two, CREAM, CREAM]])
		k.lathe(rows, 16)
		k.ball(0.16, Vector3(0, 0.97, 0), CREAM, 8, Vector3(1, 0.3, 1)))

## Folded from one sheet.
static func paper_boat(color: Color) -> Array:
	return kit("boat" + color.to_html(), func(k: LevelKit):
		var shade := color.darkened(0.12)
		for side: float in [-1.0, 1.0]:
			k.quad(Vector3(-0.8, -0.5, 0), Vector3(0.8, -0.5, 0), Vector3(1.7, 0.4, side * 0.12), Vector3(0, 0.25, side * 0.7), color if side > 0.0 else shade, Vector3(0, -0.4, side))
			k.tri(Vector3(-0.8, -0.5, 0), Vector3(0, 0.25, side * 0.7), Vector3(-1.7, 0.4, side * 0.12), color if side > 0.0 else shade, Vector3(0, -0.4, side))
			k.tri(Vector3(-0.8, 0.1, side * 0.1), Vector3(0.8, 0.1, side * 0.1), Vector3(0, 1.4, 0), color.lightened(0.1) if side > 0.0 else shade, Vector3(0, 0.1, side)))

static func paper_plane(color: Color) -> Array:
	return kit("plane" + color.to_html(), func(k: LevelKit):
		var nose := Vector3(0, 0, 1.6)
		for side: float in [-1.0, 1.0]:
			for face: float in [-1.0, 1.0]:
				k.tri(nose, Vector3(side * 0.16, 0.12, -1.1), Vector3(side * 1.15, 0.34, -1.1), color if face > 0.0 else color.darkened(0.2), Vector3.UP * face)
				k.tri(nose, Vector3(side * 0.16, 0.12, -1.1), Vector3(0, -0.5, -1.0), color.darkened(0.12), Vector3.RIGHT * side * face))

static func gull() -> Array:
	return kit("gull", func(k: LevelKit):
		for side: float in [-1.0, 1.0]:
			for face: float in [-1.0, 1.0]:
				k.quad(Vector3(0, 0, 0.35), Vector3(side * 0.9, 0.4, 0.3), Vector3(side * 0.8, 0.36, -0.25), Vector3(0, 0, -0.3), CREAM, Vector3.UP * face)
				k.tri(Vector3(side * 0.9, 0.4, 0.3), Vector3(side * 1.8, 0.1, -0.35), Vector3(side * 0.8, 0.36, -0.25), Color("8fa8b8"), Vector3.UP * face)
		k.ball(0.22, Vector3(0, -0.02, 0.1), CREAM, 8, Vector3(1, 0.8, 2.6)).lathe([[0.08, 0.0, Color("ff9a3c")], [0.0, 0.3, Color("ff9a3c")]], 4, Vector3(0, 0, 0.6)))

static func star(color: Color, points := 5, slim := 0.5) -> Array:
	return kit("star%d" % points + color.to_html(), func(k: LevelKit):
		for i in points * 2:
			var a := PI * i / points
			var b := PI * (i + 1) / points
			var p := Vector3(sin(a), cos(a), 0) * (1.0 if i % 2 == 0 else slim)
			var q := Vector3(sin(b), cos(b), 0) * (slim if i % 2 == 0 else 1.0)
			for side: float in [-0.26, 0.26]: k.tri(Vector3(0, 0, side), p, q, color.lightened(0.1 * (i % 2)), Vector3(0, 0, side)))

## A hill of sand or cotton snow for things to stand in; its foot is out of sight, so it never looks like a small island.
static func mound(color: Color) -> Array:
	return kit("mound" + color.to_html(), func(k: LevelKit):
		k.lathe([[2.0, -2.0, color.darkened(0.16)], [1.5, -1.12, color.darkened(0.12)], [1.1, -0.5, color.darkened(0.08)], [0.78, -0.06, color.darkened(0.03)], [0.46, 0.2, color], [0.2, 0.3, color.lightened(0.06)], [0.0, 0.33, color.lightened(0.06)]], 20))

static func cog(teeth: int, color: Color) -> Array:
	return kit("cog%d" % teeth, func(k: LevelKit):
		FrozenDressing._cog(k, 1.0, 0.1, teeth, color)
		for i in 5: k.ball(0.09, LevelPlan.toward(TAU * i / 5.0) * 0.52 + Vector3.UP * 0.03, color.darkened(0.2), 8, Vector3(1, 0.5, 1)))

static func note(color: Color, double: bool) -> Array:
	return kit("note%s" % double, func(k: LevelKit):
		for x: float in ([-0.55, 0.55] if double else [0.0]): k.ball(0.36, Vector3(x, 0, 0), color, 9, Vector3(1.2, 0.85, 0.7)).box(Vector3(0.12, 1.7, 0.12), Vector3(x + 0.36, 0.85, 0), color, 0.0)
		if double: k.box(Vector3(1.22, 0.3, 0.14), Vector3(0.36, 1.7, 0), color, 0.0)
		else: k.box(Vector3(0.5, 0.2, 0.12), Vector3(0.58, 1.55, 0), color, 0.0))

static func pawn(color: Color) -> Array:
	return kit("pawn" + color.to_html(), func(k: LevelKit): TableKit.pawn(k, 2.0, color, Vector3(0, -1.0, 0), 9))

static func die(color: Color, ink: Color) -> Array:
	return kit("die" + color.to_html(), func(k: LevelKit):
		k.box(Vector3.ONE * 1.6, Vector3.ZERO, color, 0.2)
		for number in range(1, 7):
			k.at(Vector3.ZERO, TableKit.turn_up(number).inverse() * Basis(Vector3.RIGHT, -PI / 2.0))
			for dot: Array in TableKit.PIPS[number]:
				var middle := Vector3(dot[0] * 0.43, dot[1] * 0.43, 0.82)
				var r := 0.21 if number == 1 else 0.15
				for i in 6: k.tri(middle, middle + Vector3(sin(i * PI / 3.0), cos(i * PI / 3.0), 0) * r, middle + Vector3(sin((i + 1) * PI / 3.0), cos((i + 1) * PI / 3.0), 0) * r, ink, Vector3.BACK)
		k.at(Vector3.ZERO))

static func card(suit: int, color: Color, behind: Color) -> Array:
	return kit("card%d" % suit + behind.to_html(), func(k: LevelKit): TableKit.card(k, 1.5, Vector3.ZERO, Basis.IDENTITY, suit, color, behind))

## Open in the middle, as if it flew.
static func open_book(cover: Color) -> Array:
	return kit("openbook" + cover.to_html(), func(k: LevelKit):
		for side: float in [-1.0, 1.0]:
			k.at(Vector3.ZERO, Basis(Vector3.BACK, side * 0.32))
			k.box(Vector3(1.5, 0.1, 2.0), Vector3(side * 0.76, -0.04, 0), cover, 0.03).box(Vector3(1.36, 0.22, 1.84), Vector3(side * 0.7, 0.1, 0), Color("ecdcb8"), 0.05)
			for i in 5: k.box(Vector3(0.95 - 0.25 * float(i == 4), 0.02, 0.07), Vector3(side * 0.7, 0.22, 0.6 - i * 0.3), Color("9a8a78"), 0.0)
		k.at(Vector3.ZERO))

static func sheet(color: Color) -> Array:
	return kit("sheet" + color.to_html(), func(k: LevelKit):
		for face: float in [-1.0, 1.0]:
			for i in 4:
				var z0 := 1.0 - i * 0.5
				k.quad(Vector3(-0.7, sin(z0 * 2.2) * 0.16, z0), Vector3(0.7, sin(z0 * 2.2) * 0.16, z0), Vector3(0.7, sin((z0 - 0.5) * 2.2) * 0.16, z0 - 0.5), Vector3(-0.7, sin((z0 - 0.5) * 2.2) * 0.16, z0 - 0.5), color if face > 0.0 else color.darkened(0.12), Vector3.UP * face)
		for i in 5: k.box(Vector3(1.0, 0.02, 0.06), Vector3(0, sin((0.7 - i * 0.33) * 2.2) * 0.16 + 0.03, 0.7 - i * 0.33), Color("8a90a8"), 0.0))

# --- Seven rooms -------------------------------------------------------------------------
# Screen: right -60..60; ahead 26 is at the bottom of the picture, 80 near the top. What the sky itself shows, a moon or a sun at the
# top left, stays free: things there are low or near.

## A sewing table in the afternoon: everything the toys of the forest were made with.
func _forest() -> void:
	floor_of([Color("ecc39a"), Color("e6b98f"), Color("f0caa4")], 9.0, 30.0, Color("cf9a78"))
	stand(piece("lobby_spool"), -40.0, 50.0, 5.4, 0.4)
	stand(pincushion(Color("ee6358")), 38.0, 44.0, 7.0, 0.3)
	stand(button(Color("4fb3a6")), 21.0, 30.0, 4.4, 0.5)
	stand(button(Color("ffc74a")), -22.0, 32.0, 3.8, 0.2)
	stand(wool(Color("f58fb0")), -57.0, 34.0, 7.5, 0.0, Vector3.ZERO, 7.3)
	stand(piece("lobby_tin"), 60.0, 62.0, 5.6, -0.3)
	if back.more():
		stand(wool(Color("8fc46a")), 13.0, 68.0, 6.0, 1.0, Vector3.ZERO, 5.8)
		stand(scissors(), -20.0, 56.0, 4.6, -1.1, Vector3.ZERO, 0.3)
		stand(piece("lobby_lamp"), -66.0, 74.0, 6.4, 0.5)
		stand(button(Color("b38be8")), 52.0, 30.0, 4.0, 1.0)
		stand(button(Color("ee6358")), 28.0, 60.0, 3.0, 0.0, Vector3(0.0, 0.0, 0.14), 0.6)
		for i in 3: stand(pencil([Color("4fb3a6"), Color("ffc74a"), Color("ee6358")][i]), 36.0 + i * 1.5, 70.0 - i * 5.0, 2.6, 0.0, Vector3(0.0, 0.12 - i * 0.16, PI / 2.0), 1.3)
	drift([balloon(Color("ee6358"), Color("ffc74a")), wool(Color("ffd9a0")), balloon(Color("4fb3a6"), Color("8fc46a")), balloon(Color("b38be8"), Color("f58fb0"))], 16, Vector2(1.9, 3.0), 0.08)
	scatter([leaf(Color("8fc46a")), leaf(Color("f2a24a")), button(Color("f58fb0")), leaf(Color("ee6358")), button(Color("7fc4d8")), wool(Color("ffd84a"))], Vector2(0.9, 1.5))

## An attic at midnight, full of what nobody has wound up for years.
func _haunted() -> void:
	floor_of([Color("75588c"), Color("6c5084"), Color("806698")], 7.0, 40.0, Color("4f3f74"), Vector2(30, 48), 62.0)
	stand(candle(Color("fff0d8")), 34.0, 46.0, 4.2)
	stand(trunk(), -42.0, 40.0, 5.2, 0.4)
	stand(hat_box(Color("b38be8"), Color("ff9a5c")), 20.0, 30.0, 3.6, 0.3)
	stand(piece("haunted_dollhouse"), 60.0, 52.0, 4.6, -0.5)
	stand(candle(Color("c8f0d0")), -20.0, 36.0, 2.6, 0.5)
	if back.more():
		stand(piece("haunted_clock"), 44.0, 72.0, 4.6, -0.3)
		stand(hat_box(Color("6fc4b0"), Color("ffd84a")), 52.0, 32.0, 4.4, 1.0)
		stand(hat_box(Color("ff9ab4"), Color("8a6ad0")), 52.0, 32.0, 3.4, 0.2, Vector3.ZERO, 8.2)
		stand(door_key(BRASS), 12.0, 46.0, 3.2, 0.7, Vector3(-PI / 2.0, 0.0, 0.0), 0.5)
		stand(candle(Color("e8d0ff")), 22.0, 62.0, 3.4)
		stand(piece("haunted_horse"), -58.0, 30.0, 4.0, 0.9, Vector3.ZERO, 3.6)
	drift([ghost(Color("f4ecff")), door_key(BRASS), ghost(Color("dcd0ff")), piece("haunted_candles")], 15, Vector2(1.7, 2.6), 0.14, 1.2)
	scatter([piece("haunted_pop"), door_key(Color("9fd8c8")), leaf(Color("ff9a5c")), ghost(Color("f4ecff")), leaf(Color("a8d86a"))], Vector2(0.65, 1.0))

## An electronics bench after dark: the city is built on one big board that is still switched on.
func _future() -> void:
	floor_of([Color("3f7fa8"), Color("3a769f"), Color("4688b0")], 14.0, 34.0, Color("2a5a88"), Vector2(20, 50), 70.0)
	_traces()
	stand(battery(Color("ff8fb0")), 36.0, 48.0, 4.6)
	stand(valve(), -36.0, 46.0, 4.6)
	stand(chip(8), 24.0, 31.0, 3.0, 0.0)
	stand(valve(), 58.0, 40.0, 3.8)
	stand(chip(6), -48.0, 30.0, 3.2, PI / 2.0)
	if back.more():
		stand(battery(Color("6fd6ff")), 48.0, 62.0, 4.6)
		stand(battery(Color("ffd84a")), -58.0, 62.0, 4.4)
		stand(resistor(Color("ff6f9c"), Color("8a6ad0")), 9.0, 45.0, 4.0, 0.0, Vector3(0.0, 0.0, PI / 2.0), 2.6)
		stand(resistor(Color("5fd8b8"), Color("ff9a3c")), -16.0, 58.0, 4.0, 0.0, Vector3(0.0, 0.0, PI / 2.0), 2.6)
		stand(piece("future_arcade_a"), 28.0, 66.0, 3.4, -0.3)
		for i in 3: stand(nut(Color("d5dbe8")), -14.0 - i * 6.0, 30.0 + i * 5.0, 2.2, i * 0.4, Vector3.ZERO, 0.6)
	drift([bulb(Color("ffd06a")), piece("future_moon"), piece("future_drone"), bulb(Color("8fe8ff")), resistor(Color("ff6f9c"), Color("8a6ad0"))], 15, Vector2(1.8, 2.8), 0.4)
	scatter([nut(Color("d5dbe8")), nut(Color("ffc74a")), bulb(Color("ff9ad0")), resistor(Color("5fd8b8"), Color("ff9a3c")), bulb(Color("9fffd8"))], Vector2(0.7, 1.15), 0.9)

## Lines of light on the board, with corners cut as on a real one, and gold where they end.
func _traces() -> void:
	var k := LevelKit.new()
	for i in 14 if back.more() else 7:
		var color := lit([Color("6fe8ff"), Color("ff8fd0"), Color("9fffd8")][i % 3])
		var x := rng.randf_range(-70.0, 60.0)
		var z := rng.randf_range(-64.0, -22.0)
		for step in 3:
			var on := Vector3([1.0, 0.7, 1.0][step], 0, [0.0, -0.7, 0.0][step]) * rng.randf_range(6.0, 15.0)
			var wide := on.normalized().cross(Vector3.UP) * 0.22
			var from := Vector3(x, 0.12, z)
			k.quad(from - wide, from + wide, from + on + wide, from + on - wide, color, Vector3.UP)
			if step == 0: k.lathe([[0.9, 0.14, BRASS], [0.0, 0.2, BRASS]], 10, Vector3(x, 0, z))
			x += on.x
			z += on.z
		k.lathe([[0.9, 0.14, BRASS], [0.0, 0.2, BRASS]], 10, Vector3(x, 0, z))
	stand(_of(k), 0.0, 0.0, 1.0)

## The sandpit behind the beach, where somebody has left everything lying about. The dunes are the sky's own.
func _desert() -> void:
	var sand := Color("f0c48c")
	stand(mound(sand), 40.0, 44.0, 26.0)
	stand(piece("desert_castle"), 40.0, 44.0, 4.6, -0.3, Vector3.ZERO, 6.0)
	stand(mound(sand), -44.0, 34.0, 24.0)
	stand(piece("desert_bucket"), -42.0, 35.0, 4.2, 0.3, Vector3.ZERO, 5.5)
	stand(beach_ball(Color("22a99c"), Color("f2694a")), 19.0, 32.0, 5.0, 0.0, Vector3(0.4, 0.0, 0.3), 4.5)
	if back.more():
		stand(mound(sand.darkened(0.06)), 62.0, 62.0, 28.0)
		stand(piece("desert_pyramid"), 63.0, 62.0, 3.4, 0.4, Vector3.ZERO, 5.0)
		stand(mound(sand), 8.0, 58.0, 18.0)
		stand(piece("desert_duck"), 9.0, 58.0, 2.6, -0.6, Vector3.ZERO, 4.8)
		stand(mound(sand.darkened(0.06)), -20.0, 50.0, 17.0)
		stand(star(Color("ff8a5c")), -20.0, 48.0, 4.5, 0.2, Vector3(-1.1, 0.0, 0.0), 5.6)
		stand(piece("desert_boat"), 58.0, 32.0, 2.6, 0.7)
	drift([paper_boat(CREAM), beach_ball(Color("ffc53d"), Color("ff8fc0")), gull(), paper_boat(Color("8fd8d0")), gull()], 15, Vector2(1.8, 2.8), 0.16, 1.2)
	scatter([gull(), star(Color("ff8a5c")), piece("desert_shell_c"), star(Color("ffc53d")), piece("desert_shell_a"), paper_boat(CREAM)], Vector2(0.8, 1.2))

## Inside the music box: the works turn slowly down there, among cotton snow and what waits for Christmas morning.
func _frozen() -> void:
	var gold := Color("ffc861")
	stand(cog(22, gold), 30.0, 48.0, 21.0, 0.0, Vector3.ZERO, 0.0, -0.05)
	stand(cog(16, gold.darkened(0.08)), -34.0, 38.0, 16.0, 0.0, Vector3.ZERO, -3.0, -0.068)
	stand(mound(Color("e8f2ff")), 58.0, 30.0, 17.0)
	stand(piece("frozen_gift_0"), 56.0, 30.0, 14.0, 0.5, Vector3.ZERO, 4.0)
	stand(mound(Color("e8f2ff")), -58.0, 56.0, 20.0)
	stand(piece("frozen_tree_b"), -56.0, 55.0, 4.4, 0.0, Vector3.ZERO, 5.0)
	if back.more():
		stand(cog(18, gold.lightened(0.1)), 0.0, 68.0, 15.0, 0.0, Vector3.ZERO, -5.0, -0.055)
		stand(piece("frozen_drum"), 58.0, 68.0, 8.0, 0.3, Vector3.ZERO, 8.0)
		stand(piece("frozen_gift_2"), -66.0, 50.0, 13.0, -0.3, Vector3.ZERO, 3.0)
		stand(piece("frozen_tree_d"), -44.0, 64.0, 3.6, 0.0, Vector3.ZERO, 1.0)
		for i in 5: stand(piece("frozen_pipe_%d" % i), 14.0 + i * 5.2, 77.0, 6.0)
	drift([bauble(Color("e4574f"), gold), piece("frozen_bell"), bauble(Color("5fc4b8"), CREAM), piece("frozen_flake"), bauble(Color("8a7ae0"), gold)], 15, Vector2(1.7, 2.6), 0.0, 0.6)
	scatter([note(gold, false), star(Color("e8f6ff"), 6, 0.36), note(gold, true), star(Color("bfe4ff"), 6, 0.36), bauble(Color("e4574f"), gold)], Vector2(0.6, 0.95), 0.2)

## Game night: the islands float over the big table, and somebody is winning.
func _table() -> void:
	floor_of([Color("bd6e7c"), Color("b56676")], 14.0, 40.0, Color("a85a70"), Vector2(-14, 40), 62.0)
	_board()
	stand(piece("table_mug"), 42.0, 42.0, 6.4, 0.5)
	stand(die(Color("fff2d8"), Color("4a2434")), 20.0, 30.0, 4.0, 0.5, Vector3.ZERO, 3.2)
	stand(piece("table_box"), -48.0, 40.0, 4.4, 0.4)
	stand(pawn(Color("5fa8c8")), 26.0, 47.0, 5.0, 0.0, Vector3.ZERO, 5.0)
	stand(pawn(Color("f0c85a")), -22.0, 34.0, 4.4, 0.0, Vector3.ZERO, 4.4)
	if back.more():
		stand(piece("table_hourglass"), 62.0, 54.0, 4.2, 0.2)
		stand(piece("table_dicetower"), 34.0, 66.0, 3.8, -0.4)
		stand(piece("table_cookies"), 60.0, 30.0, 12.0)
		stand(die(Color("e4574f"), CREAM), 12.0, 36.0, 3.2, 1.0, Vector3.ZERO, 2.6)
		for i in 4: stand(card(i, [Color("e4574f"), Color("3a3f5a")][i % 2], Color("3f5f94")), -18.0 - i * 5.0, 54.0 - i * 1.5, 5.0, 0.3 - i * 0.2, Vector3(-PI / 2.0, 0.0, 0.0), 0.4 + i * 0.2)
		stand(pawn(Color("e4776a")), 4.0, 56.0, 4.6, 0.0, Vector3.ZERO, 4.6)
	drift([die(Color("fff2d8"), Color("4a2434")), pawn(Color("e4776a")), card(1, Color("3a3f5a"), Color("8a4a86")), die(Color("5fa8c8"), CREAM), card(0, Color("e4574f"), Color("3f5f94"))], 15, Vector2(1.8, 2.7), 0.6)
	scatter([pawn(Color("f0c85a")), button(Color("e4776a")), card(2, Color("e4574f"), Color("3f5f94")), button(Color("5fa8c8")), die(Color("fff2d8"), Color("4a2434"))], Vector2(0.65, 1.05), 0.9)

## A road of coloured squares around the board.
func _board() -> void:
	var k := LevelKit.new()
	var paint := [Color("e4776a"), Color("f0c85a"), Color("5fa8c8"), CREAM, Color("a07ac0")]
	for i in 26:
		var a := TAU * i / 26.0
		k.at(Vector3(sin(a) * 50.0, 0.1, -44.0 + cos(a) * 15.0), Basis(Vector3.UP, atan2(cos(a) * 50.0, -sin(a) * 15.0) - PI / 2.0)).box(Vector3(8.0, 0.5, 5.4), Vector3.ZERO, paint[i % 5], 0.15)
	k.at(Vector3.ZERO)
	stand(_of(k), 0.0, 0.0, 1.0)

## The desk of somebody who has gone home: ink, lamps, heaps of books, and pages that would rather fly.
func _library() -> void:
	floor_of([Color("447c76"), Color("407670")], 12.0, 60.0, Color(0, 0, 0, 0), Vector2(46, 48), 56.0)
	var rim := LevelKit.new()                        # the gold line pressed into the leather
	for i in 8: rim.quad(Vector3(i * 32.0 - 128.0, 0.1, -52.0), Vector3(i * 32.0 - 96.0, 0.1, -52.0), Vector3(i * 32.0 - 96.0, 0.1, -53.0), Vector3(i * 32.0 - 128.0, 0.1, -53.0), BRASS, Vector3.UP)
	stand(_of(rim), 0.0, 0.0, 1.0)
	stand(piece("library_ink"), -40.0, 44.0, 3.6, 0.4)
	stand(open_book(Color("3f9a7a")), 30.0, 38.0, 9.0, -0.25, Vector3.ZERO, 1.0)
	stand(piece("library_heap_a"), 58.0, 32.0, 9.0, 0.4)
	stand(piece("library_heap_b"), -60.0, 30.0, 9.0, -0.4)
	stand(piece("library_lamp"), 54.0, 49.0, 6.6, -0.5)
	if back.more():
		stand(piece("library_globe"), -62.0, 50.0, 3.6, 0.3)
		stand(piece("library_heap_c"), -18.0, 33.0, 7.0, 0.7)
		stand(piece("library_heap_d"), 10.0, 48.0, 7.5, 0.2)
		stand(piece("library_row_a"), 28.0, 53.0, 9.0, PI / 2.0)
		stand(sheet(Color("ecdcb8")), -20.0, 44.0, 7.0, 0.5, Vector3.ZERO, 1.2)
		stand(sheet(Color("dcecf4")), 12.0, 31.0, 6.0, -0.3, Vector3.ZERO, 1.2)
		stand(pencil(Color("e0b04a")), 4.0, 43.0, 2.4, 0.0, Vector3(0.0, 0.5, PI / 2.0), 1.2)
	drift([open_book(Color("4a78b8")), paper_plane(CREAM), open_book(Color("e0b04a")), paper_plane(Color("bfe4d8")), open_book(Color("c86a5a"))], 15, Vector2(1.7, 2.6), 0.45, 1.2)
	scatter([sheet(CREAM), paper_plane(CREAM), star(Color("ffcf7a")), sheet(Color("dcecf4")), paper_plane(Color("ffd9a0"))], Vector2(0.8, 1.3), 0.7)
