class_name LevelPlan
extends RefCounted
## Decides, from the seed alone, where everything in a mission goes: islands, bridges, gates,
## chests, crates, trees and enemy waves. It builds nothing, so tests can check it quickly.
## Positions inside an island dictionary are relative to its center unless a comment says so.

const UP := GameCamera.YAW + PI          ## the direction that is "up" on screen
const BRIDGE_HALF := 1.6
const GATE_INSET := 1.0
const JUMP := 7.5                        ## Spring Leap covers 6 m, plus a little sliding
const SHAPES := ["round", "oval", "clover", "square", "star", "pebble"]

## One list per fight, from the first to the seventh; a mission with fewer uses the first ones. Each fight picks one
## entry per wave. m minion, r rogue, d mage, w warrior. Every fight asks more than the one before (see threat()), and
## from the fifth on each has a character of its own: a stampede, a shooting gallery, the big ones.
const WAVES := [
	[["mmmmm", "mmmmr"], ["mmmmmrr", "mmmmmmr"]],
	[["mmmmmr", "mmmrrr"], ["mmmmdd", "mmmmmdr"], ["mmmmrrd", "wmmmmm"]],
	[["mmmmrrrd", "rrrrrmm"], ["mmmmmddd", "wmmmmdd"], ["wmmmmmrr", "wmmmrrd"]],
	[["mmmmmrrrr", "mmmmmmmdd"], ["wmmmmmddr", "mmmrrrrddd"], ["wwmmmmmmd", "wwmmmrrrd"]],
	[["rrrrrrmmm", "mmmmmmmmrr"], ["wmmmrrrrr", "mmmmmrrrrrr"], ["wmmmmmrrrd", "rrrrrrrddd"], ["wwmmmrrrr", "wwmmmmmmdr"]],
	[["mmmmmmddd", "wmmmmrddd"], ["mmmmrrrdddd", "wwmmmmddd"], ["wmmmrrrddd", "mmmmmmmmdddd"], ["wwmmmmmddd", "wwrrrrrddd"]],
	[["wmmmmmmrrr", "wmmmmmmmdd"], ["wwmmmrrrdd", "wmmmmrrrrrd"], ["wwmmmmmmddd", "wwrrrrrrdd"], ["wwwmmmmmrrd", "wwwmmmrrrdd"]],
]
const FEWEST := 3
const MOST := 7
## About how much trouble each of them is, for tests and for whoever changes the lists.
const WORTH := {"m": 1.0, "r": 1.3, "d": 1.5, "w": 3.0}
const GUARDS := ["wmmmm", "wmmrr", "wmmdd"]

var fights := 4             ## 3 to 7, by difficulty: Progress.fights_for()
var wide := 1.0             ## how much wider the fight islands are, see Balance.WIDE
var recipe := {}            ## what this rung of the world changes, see Rungs
var great := false          ## a great boss waits, and he needs more floor
var world: Dictionary       ## its look and names: data/worlds/<id>.json
var rng := RandomNumberGenerator.new()
var rng_seed := 0
var islands: Array = []
var bridges: Array = []     ## {a, b, from, to, angle}: from/to are world positions
var gates: Array = []       ## {island, to, pos (world), angle (pointing off the island), onward}
var chests: Array = []      ## {island, pos (world), yaw, grand}
var crates: Array = []      ## {island, pos (world), yaw, look}
var tries := 0              ## how many layouts did not fit before this one
var boss_spot := Vector3.ZERO
var rest := -1              ## island numbers
var arena := -1
var side := -1

func _init(the_seed: int, only_main := false, world_id := "forest", how_many := 4, how_wide := 1.0, rung := -1, for_great := false) -> void:
	great = for_great
	fights = clampi(how_many, FEWEST, MOST)
	wide = how_wide
	world = GameData.world(world_id)
	recipe = Rungs.of(world_id, rung)
	rng.seed = the_seed
	rng_seed = the_seed
	if only_main:
		_add_island("home", Vector3.ZERO, 13.0, "round", world.main[0])
	else:
		while not _lay_out(tries):
			tries += 1
	for island in islands:
		_furnish(island)

## How much trouble the waves of a fight are together.
static func threat(waves: Array) -> float:
	return waves.reduce(func(sum, wave): return sum + Array(wave.split("")).reduce(func(s, c): return s + WORTH[c], 0.0), 0.0)

# --- Shape of an island -----------------------------------------------------------------

## Distance from the center to the rim in this direction.
static func edge(island: Dictionary, angle: float) -> float:
	var t: float = island.turn
	var a := angle - t
	var by := 1.0
	match island.shape:
		"round": by = 1.0 + 0.05 * sin(a * 3.0) + 0.03 * sin(angle * 7.0 + t)
		"oval": by = 1.0 / sqrt(pow(cos(a) / 1.18, 2.0) + pow(sin(a) / 0.86, 2.0)) + 0.02 * sin(angle * 6.0)
		"clover": by = 1.0 + 0.12 * cos(a * 3.0) + 0.02 * sin(angle * 7.0)
		"square": by = 0.94 * pow(pow(cos(a), 4.0) + pow(sin(a), 4.0), -0.25) + 0.015 * sin(angle * 9.0)
		"book": by = 0.93 * pow(pow(absf(cos(a)), 6.0) + pow(absf(sin(a)) / 0.86, 6.0), -1.0 / 6.0)
		"star": by = 1.0 + 0.085 * cos(a * 5.0)
		"pebble": by = 1.0 + 0.09 * sin(a * 2.0) + 0.07 * sin(angle * 3.0 + t * 2.1) + 0.03 * sin(angle * 5.0)
		"arena": by = 1.0 + 0.025 * cos(a * 8.0)
	return island.radius * by

static func toward(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle))

static func rim(island: Dictionary, angle: float, scale_by := 1.0) -> Vector3:
	return toward(angle) * edge(island, angle) * scale_by

## How far inside the rim a local point is. Negative means off the island.
static func depth(island: Dictionary, p: Vector3) -> float:
	return edge(island, atan2(p.x, p.z)) - Vector2(p.x, p.z).length()

func inside(index: int, world_pos: Vector3, margin := 0.0) -> bool:
	return depth(islands[index], world_pos - islands[index].center) > margin

## Is there room here for something of this size? Solid things only, unless `paths` is on too.
static func is_clear(island: Dictionary, p: Vector3, size: float, paths := false) -> bool:
	for s: Vector3 in island.solids:
		if Vector2(p.x - s.x, p.z - s.y).length() < size + s.z:
			return false
	if not paths:
		return true
	for s: Vector3 in island.keep:
		if Vector2(p.x - s.x, p.z - s.y).length() < size + s.z:
			return false
	return path_distance(island, p) > size + 1.5

static func path_distance(island: Dictionary, p: Vector3) -> float:
	var best := INF
	var flat := Vector2(p.x, p.z)
	for path: PackedVector2Array in island.paths:
		for i in path.size() - 1:
			best = minf(best, flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, path[i], path[i + 1])))
	return best

# --- Where the islands float --------------------------------------------------------------

func _add_island(kind: String, center: Vector3, radius: float, shape: String, palette: String) -> Dictionary:
	var island := {"index": islands.size(), "kind": kind, "center": center, "radius": radius, "fill": radius, "shape": shape, "turn": rng.randf() * TAU,
		"palette": palette, "colors": world.palettes[palette], "ground": world.ground, "landmark": "", "name": "", "exits": [], "paths": [], "solids": [], "loose": [], "keep": [], "lights": [], "arrivals": [],
		"trees": [], "bushes": [], "rocks": [], "fences": [], "lamps": [], "pinwheels": [], "waves": []}
	islands.append(island)
	return island

## Tries one layout. The path always heads up the screen, swinging left and right.
func _lay_out(attempt: int) -> bool:
	islands.clear()
	bridges.clear()
	var shapes := _shuffled(world.get("shapes", SHAPES))
	var first: Array = recipe.get("marks", [])      # those of this rung come first, a long mission shows the others as well
	var marks := _shuffled(first) + _shuffled(world.landmarks.keys().filter(func(mark): return not mark in first))
	var colors := _shuffled(recipe.get("palettes", world.main))
	_add_island("start", Vector3.ZERO, 9.5, "round", colors[-1])
	var swing := 1.0 if rng.randf() < 0.5 else -1.0
	for i in fights + 2:
		# Later tries bend less, so this always ends with a layout that fits.
		var bend := rng.randf_range(0.25, 1.05) * maxf(1.0 - attempt * 0.02, 0.0)
		if rng.randf() < 0.75:
			swing = -swing
		var island: Dictionary
		if i < fights:
			island = _add_island("fight", Vector3.ZERO, rng.randf_range(12.8, 15.2), shapes[i % shapes.size()], colors[i % colors.size()])
			island.radius *= wide
			island.landmark = marks[i % marks.size()]
			# A long mission may see one landmark twice. The second has a name of its own.
			island.name = world.landmarks[island.landmark]["name" if i < marks.size() else "again"]
			for options: Array in WAVES[i].slice(0, maxi(WAVES[i].size() + mini(int(recipe.get("waves", 0)), 0), 2)):
				island.waves.append(Rungs.recast(recipe, options[rng.randi() % options.size()]))
			if i == fights - 1 and recipe.has("guard"):
				island.waves.append(recipe.guard)
		elif i == fights:
			island = _add_island("rest", Vector3.ZERO, 8.0, "round", world.rest[0] if islands[-1].palette != world.rest[0] else world.rest[1])
			island.name = world.rooms.rest
			rest = island.index
		else:
			island = _add_island("arena", Vector3.ZERO, float(Progress.great().island) if great else 17.5 * float(recipe.get("arena", 1.0)), "arena", world.arena)
			island.name = world.rooms.arena
			arena = island.index
		_attach(islands[island.index - 1], island, UP + swing * bend)
	if not _fits():
		return false
	if not recipe.get("side", true):
		return true
	for number: int in _shuffled(range(2, maxi(fights, 3))):
		if _attach_side(islands[number]):
			return true
	return false

func _attach(a: Dictionary, b: Dictionary, angle: float) -> void:
	angle = wrapf(angle, -PI, PI)
	var back := wrapf(angle + PI, -PI, PI)
	var gap := rng.randf_range(6.5, 9.0)
	b.center = a.center + toward(angle) * (edge(a, angle) + gap + edge(b, back))
	# Rims can bulge toward each other beside the bridge. Keep them farther apart than any jump.
	while rim_gap(a, b, angle) < JUMP:
		b.center += toward(angle) * 0.5
	var number := bridges.size()
	a.exits.append({"angle": angle, "to": b.index, "bridge": number})
	b.exits.append({"angle": back, "to": a.index, "bridge": number})
	bridges.append({"a": a.index, "b": b.index, "angle": angle,
		"from": a.center + rim(a, angle) - toward(angle) * 1.4, "to": b.center + rim(b, back) + toward(angle) * 1.4})

## The narrowest gap between two rims, looking from a toward b.
static func rim_gap(a: Dictionary, b: Dictionary, angle: float) -> float:
	var ours := []
	var theirs := []
	for i in 19:
		var off := (i - 9) * 0.13
		ours.append(a.center + rim(a, angle + off))
		theirs.append(b.center + rim(b, angle + PI + off))
	var best := INF
	for p: Vector3 in ours:
		for q: Vector3 in theirs:
			best = minf(best, p.distance_squared_to(q))
	return sqrt(best)

## The treasure island hangs off one of the fights, wherever there is room beside the path.
func _attach_side(host: Dictionary) -> bool:
	for i in 14:
		var angle := UP + rng.randf_range(0.7, 2.0) * (1.0 if i % 2 == 0 else -1.0)
		if host.exits.any(func(e): return absf(angle_difference(e.angle, angle)) < 0.95):
			continue
		var island := _add_island("side", Vector3.ZERO, 8.4, "clover", _other_palette(host))
		island.name = world.rooms.side
		island.waves = [Rungs.recast(recipe, GUARDS[rng.randi() % GUARDS.size()])]
		_attach(host, island, angle)
		if _fits():
			side = island.index
			return true
		islands.pop_back()
		bridges.pop_back()
		host.exits.pop_back()
	return false

func _other_palette(host: Dictionary) -> String:
	var colors: Array = recipe.get("palettes", world.main)
	for palette: String in colors:
		if palette != host.palette and palette != islands[0].palette:
			return palette
	return colors[0] if colors[0] != host.palette else colors[1]

func _fits() -> bool:
	for a in islands:
		for b in islands:
			if a.index >= b.index:
				continue
			var linked: bool = a.exits.any(func(e): return e.to == b.index)
			if not linked and a.center.distance_to(b.center) < (a.radius + b.radius) * 1.19 + JUMP:
				return false
		for bridge in bridges:
			if a.index != bridge.a and a.index != bridge.b:
				var near := Geometry3D.get_closest_point_to_segment(a.center, bridge.from, bridge.to)
				if near.distance_to(a.center) < a.radius * 1.2 + 4.0:
					return false
	return true

func _shuffled(list: Array) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = out[i]
		out[i] = out[j]
		out[j] = swap
	return out

# --- What stands on each island -------------------------------------------------------------

func _furnish(island: Dictionary) -> void:
	_lay_paths(island)
	var r: float = island.radius
	match island.kind:
		"home": island.keep.append(Vector3(0, 0, 8.0))
		"start":
			island.keep.append(Vector3(0, 0, 4.0))
			_place_signs(island)
			_place_crates(island, 3)
		"fight":
			island.keep.append(Vector3(0, 0, r * 0.4))
			_place_landmark(island)
			_place_chest(island, false)
			_place_crates(island, 5)
			_place_crates(island, rng.randi_range(2, 4))
		"side":
			_place_chest(island, true)
			_place_crates(island, 3)
		"rest":
			var spot := _shrine_spot(island)
			island.shrine = spot
			island.solids.append(Vector3(spot.x, spot.z, 1.7))
			island.lights.append(Vector3(spot.x, spot.z, 5.0))
			_place_crates(island, 2)
		"arena":
			boss_spot = island.center + toward(UP) * r * 0.1
			island.keep.append(Vector3(0, 0, r * 0.8))
	_place_lamps(island)
	_place_fences(island)
	_place_trees(island)
	_place_small_things(island)

## The big key stands beside the path, as far from both bridges as it can.
func _shrine_spot(island: Dictionary) -> Vector3:
	var best := UP
	var best_gap := -1.0
	for i in 32:
		var angle := UP + (i / 31.0 - 0.5) * 3.6
		var gap := minf(absf(angle_difference(island.exits[0].angle, angle)), absf(angle_difference(island.exits[1].angle, angle)))
		if gap > best_gap:
			best_gap = gap
			best = angle
	return toward(best) * island.radius * 0.46

## Worn paths from every bridge meet near the middle. Also marks where people arrive.
func _lay_paths(island: Dictionary) -> void:
	var r: float = island.radius
	var hub := Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1)) * r
	for exit in island.exits:
		var out := toward(exit.angle)
		var start := out * (edge(island, exit.angle) - 0.4)
		var middle := (out * 0.55 + out.cross(Vector3.UP) * rng.randf_range(-0.16, 0.16)) * r
		var path := PackedVector2Array()
		for i in 7:
			var t := i / 6.0
			path.append(Vector2(start.x, start.z).lerp(Vector2(middle.x, middle.z), t).lerp(Vector2(middle.x, middle.z).lerp(hub, t), t))
		island.paths.append(path)
		var gate_pos := out * (edge(island, exit.angle) - GATE_INSET)
		island.keep.append(Vector3(gate_pos.x, gate_pos.z, 2.6))
		var onward: bool = exit.to > island.index and island.kind in ["fight", "rest"]
		if onward or island.kind in ["fight", "arena"]:
			gates.append({"island": island.index, "to": exit.to, "pos": island.center + gate_pos, "angle": exit.angle, "onward": onward})
	var inward := Vector3.ZERO
	var base := toward(UP + PI) * 2.2
	if island.exits and island.kind != "start":
		inward = -toward(island.exits[0].angle)
		base = -inward * (edge(island, island.exits[0].angle) - 4.0)
	else:
		inward = toward(UP)
	var across := inward.cross(Vector3.UP)
	for offset: Vector3 in [across * -0.9, across * 0.9, across * -1.0 + inward * 1.9, across * 1.0 + inward * 1.9, across * -0.9 + inward * 3.8, across * 0.9 + inward * 3.8]:
		var p := base + offset
		island.arrivals.append(island.center + p)
		island.keep.append(Vector3(p.x, p.z, 0.9))

## Two boards beside the way out, on the side of the path farther from the camera.
func _place_signs(island: Dictionary) -> void:
	var out := toward(island.exits[0].angle)
	var across := out.cross(Vector3.UP)
	if across.dot(toward(UP)) < 0.0:
		across = -across
	island.signs = [out * 4.4 + across * 2.7, out * -0.8 + across * 3.9]
	for p: Vector3 in island.signs:
		island.solids.append(Vector3(p.x, p.z, 0.5))
		for ahead: float in [1.4, 3.2]:      # nothing may hide the words
			var front := p + toward(GameCamera.YAW) * ahead
			island.keep.append(Vector3(front.x, front.z, 2.0))

func _place_landmark(island: Dictionary) -> void:
	# Tall things belong at the back, in the widest gap between the paths, and never on one: on a narrow island with
	# three bridges that takes a second look, all around.
	var size: float = world.landmarks[island.landmark].size
	var p := Vector3.ZERO
	var best := -INF
	for i in 72:
		if i >= 24 and best > 0.0:
			break
		var angle := UP + rng.randf_range(-1.4, 1.4) * (1.0 if i < 24 else 2.2)
		var spot := rim(island, angle) - toward(angle) * (size + 2.4)
		var gap := PI
		for exit in island.exits:
			gap = minf(gap, absf(angle_difference(exit.angle, angle)))
		var off := path_distance(island, spot) - size - 0.6
		if off < 0.0:
			gap = off - 10.0
		if gap > best:
			best = gap
			p = spot
	island.mark = p
	island.solids.append(Vector3(p.x, p.z, size))

func _place_chest(island: Dictionary, grand: bool) -> void:
	var size := 1.1 if grand else 0.8
	var p := toward(UP) * 1.0 if grand else _find(island, size + 0.5, 0.55, 0.9)
	if p == Vector3.INF:
		return
	if grand:
		p = -toward(island.exits[0].angle) * island.radius * 0.38
	island.solids.append(Vector3(p.x, p.z, size))
	island.keep.append(Vector3(p.x, p.z, 1.9))
	island.lights.append(Vector3(p.x, p.z, 3.4 if grand else 2.2))
	chests.append({"island": island.index, "pos": island.center + p, "yaw": GameCamera.YAW + rng.randf_range(-0.35, 0.35), "grand": grand})

## A little heap of crates and barrels to smash.
func _place_crates(island: Dictionary, count: int) -> void:
	var heap := _find(island, 1.5, 0.55, 0.92)
	if heap == Vector3.INF:
		return
	var turn := rng.randf() * TAU
	for i in count:
		var p := heap + toward(turn + TAU * i / count) * (0.62 + 0.09 * count)
		if depth(island, p) < 0.9 or not is_clear(island, p, 0.5):
			continue
		var solid := Vector3(p.x, p.z, 0.5)
		island.solids.append(solid)
		island.loose.append(solid)      # crates can break, so they bring their own body
		crates.append({"island": island.index, "pos": island.center + p, "yaw": rng.randf() * TAU, "look": rng.randi_range(0, 2)})

func _place_lamps(island: Dictionary) -> void:
	for exit in island.exits:
		var out := toward(exit.angle)
		var p := out * (edge(island, exit.angle) - 3.2) + out.cross(Vector3.UP) * (2.5 if rng.randf() < 0.5 else -2.5)
		if depth(island, p) > 0.7 and is_clear(island, p, 0.3):
			island.lamps.append(p)
			island.solids.append(Vector3(p.x, p.z, 0.25))
			island.lights.append(Vector3(p.x, p.z, 3.6))
	if island.kind == "arena":
		for i in 12:
			var angle := TAU * i / 12.0 + 0.2
			if absf(angle_difference(angle, island.exits[0].angle)) > 0.3:
				var p := rim(island, angle) - toward(angle) * 1.0
				island.lamps.append(p)
				island.solids.append(Vector3(p.x, p.z, 0.3))
				island.lights.append(Vector3(p.x, p.z, 4.2))

## Low fences on the side nearest the camera, where trees would be in the way.
func _place_fences(island: Dictionary) -> void:
	if island.kind in ["home", "arena"]:
		return
	for i in 2:
		var angle := UP + PI + rng.randf_range(-1.2, 1.2)
		var step: float = 2.1 / island.radius
		for j in rng.randi_range(2, 4):
			var a := rim(island, angle + j * step, 0.93)
			var b := rim(island, angle + (j + 1) * step, 0.93)
			if is_clear(island, (a + b) / 2.0, 1.1, true):
				island.fences.append([a, b])
				for t: float in [0.0, 0.5, 1.0]:
					var p := a.lerp(b, t)
					island.solids.append(Vector3(p.x, p.z, 0.3))

func _place_trees(island: Dictionary) -> void:
	var leaves: Array = island.colors.leaves
	var count := int(island.fill * 2.1)
	for i in count:
		var angle := wrapf(TAU * i / count + rng.randf_range(-0.12, 0.12), -PI, PI)
		var back := cos(angle - UP)      # 1 = top of the screen, -1 = nearest the camera
		var p := rim(island, angle, rng.randf_range(0.86, 0.93))
		if back < -0.15:
			if rng.randf() < 0.3 and is_clear(island, p, 0.9, true):
				_add_rock(island, p)
			continue
		if island.kind != "arena" and rng.randf() < 0.85:
			_try_tree(island, p, leaves)
	if island.kind in ["fight", "start"]:
		# Small groves break up the outline. Each keeps to one or two colors.
		for i in 3 if island.kind == "fight" else 1:
			var heart := _find(island, 1.6, 0.6, 0.85, 0.0)
			if heart == Vector3.INF:
				continue
			var mix := [leaves[rng.randi() % leaves.size()], leaves[rng.randi() % leaves.size()]]
			for j in rng.randi_range(2, 4):
				_try_tree(island, heart + toward(j * 2.2 + i) * rng.randf_range(0.9, 1.5), mix)

func _try_tree(island: Dictionary, p: Vector3, leaves: Array) -> void:
	var size := rng.randf_range(3.4, 5.0)
	if depth(island, p) > 0.6 and is_clear(island, p, 0.7, true):
		island.trees.append({"pos": p, "size": size, "look": rng.randi_range(0, 3), "leaves": leaves[rng.randi() % leaves.size()], "yaw": rng.randf() * TAU})
		island.solids.append(Vector3(p.x, p.z, 0.45))

func _add_rock(island: Dictionary, p: Vector3) -> void:
	var size := rng.randf_range(3.5, 6.0)
	island.rocks.append({"pos": p, "size": size, "look": rng.randi_range(0, 3), "yaw": rng.randf() * TAU})
	island.solids.append(Vector3(p.x, p.z, size * 0.14))

func _place_small_things(island: Dictionary) -> void:
	for i in int(island.fill * 1.3):
		if island.bushes.size() >= island.fill * 0.8:
			break
		var p := rim(island, rng.randf() * TAU, rng.randf_range(0.72, 0.95))
		if is_clear(island, p, 0.5, true):
			island.bushes.append({"pos": p, "size": rng.randf_range(0.7, 1.25), "yaw": rng.randf() * TAU})
	for i in 1 if island.radius < 10.0 else 3:
		var p := _find(island, 0.5, 0.5, 0.92)
		if p != Vector3.INF and island.kind != "arena":
			island.pinwheels.append(p)

## A free spot this big, off the paths. Fractions say how far out to look; `back` limits it to
## the part away from the camera (1 = only the very top of the screen). INF if nothing fits.
func _find(island: Dictionary, size: float, from: float, to: float, back := -2.0) -> Vector3:
	for i in 70:
		var angle := rng.randf() * TAU
		if cos(angle - UP) < back:
			continue
		var p := rim(island, angle, rng.randf_range(from, to))
		if depth(island, p) > size + 0.3 and is_clear(island, p, size, true):
			return p
	return Vector3.INF
