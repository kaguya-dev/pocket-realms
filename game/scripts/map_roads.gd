class_name MapRoads
extends RefCounted
## Where the snow globes stand on the map and which roads join them. Knows nothing about pictures.
## Around every globe runs a round road, so the ride can come and leave by any road and never has to turn on the spot.
## Everything comes from data/map.json; a world that isn't there yet gets a place behind the last one.

const STEP := 0.34             ## metres between two points of a road
const RING := 2.65             ## of the round road
const JOIN := 0.72             ## radians before and after a crossing where the way bends into it
const PARK := 1.0              ## the ride stops beside the globe, to its right, with its nose towards you
const PARK_STEP := 0.26        ## and a little further round for every step of the difficulty
const APART := Vector3(9.6, 0, 2.6)

## A way to ride: `line` in metres, `rings` = [[from, to (metres), world, angle at the beginning, 1 = to the right in front of the globe or -1]], `bumps` in metres.
class Trip extends RefCounted:
	var line := PackedVector3Array()
	var rings: Array = []
	var bumps := PackedFloat32Array()
	var long := 0.0
	var _far := PackedFloat32Array()

	func add(point: Vector3) -> void:
		if line.is_empty():
			_far.append(0.0)
		else:
			var step := line[-1].distance_to(point)
			if step < 0.001:
				return
			long += step
			_far.append(long)
		line.append(point)

	func at(along: float) -> Vector3:
		if line.size() < 2:
			return line[0] if line else Vector3.ZERO
		along = clampf(along, 0.0, long)
		var i := clampi(_far.bsearch(along) - 1, 0, line.size() - 2)
		return line[i].lerp(line[i + 1], (along - _far[i]) / maxf(_far[i + 1] - _far[i], 0.0001))

	## The part between two places on it.
	func part(from: float, to: float) -> Trip:
		var out := Trip.new()
		out.add(at(from))
		for i in line.size():
			if _far[i] > from and _far[i] < to:
				out.add(line[i])
		out.add(at(to))
		for ring in rings:
			if ring[1] > from and ring[0] < to:
				var begins := maxf(ring[0], from)
				out.rings.append([begins - from, minf(ring[1], to) - from, ring[2], ring[3] + ring[4] * (begins - ring[0]) / RING, ring[4]])
		for bump in bumps:
			if bump > from and bump < to:
				out.bumps.append(bump - from)
		return out

	func join(more: Trip) -> void:
		add(more.line[0])
		var by := long
		for point in more.line.slice(1):
			add(point)
		for ring in more.rings:
			rings.append([ring[0] + by, ring[1] + by, ring[2], ring[3], ring[4]])
		for bump in more.bumps:
			bumps.append(bump + by)

var stops := {}                ## world id -> {at: the middle of its place, felt, props, base}
var roads: Array = []          ## [{from, to, kind, points: PackedVector3Array}], from ring to ring
var open := []                 ## worlds the host may enter

func _init(worlds: Array = GameData.WORLDS) -> void:
	var data: Dictionary = GameData.map()
	var last := ""
	for id: String in worlds:
		var info: Dictionary = data.stops.get(id, {})
		var at := Vector3.ZERO
		if info:
			at = Vector3(info.at[0], info.at[1], info.at[2])
		elif last != "":
			at = stops[last].at * Vector3(1, 0, 1) + APART * Vector3(1, 1, 1 if stops.size() % 2 else -1)
		stops[id] = {"at": at, "felt": Color(info.get("felt", GameData.world(id).get("accent", "c9a26a"))), "props": info.get("props", []), "base": info.get("base", "felt")}
		if info.is_empty() and last != "":
			_join({"from": last, "to": id, "kind": "ribbon", "bend": []})
		last = id
	for road in data.roads:
		if stops.has(road.from) and stops.has(road.to):
			_join(road)
	_reach_everybody(worlds)

## A road whose neighbour isn't in the game yet leaves nobody cut off.
func _reach_everybody(worlds: Array) -> void:
	for i in range(1, worlds.size()):
		if path(worlds[0], worlds[i], false).is_empty():
			_join({"from": worlds[i - 1], "to": worlds[i], "kind": "ribbon", "bend": []})

func _join(road: Dictionary) -> void:
	var line := Curve3D.new()
	line.bake_interval = 0.08
	var a: Vector3 = stops[road.from].at
	var b: Vector3 = stops[road.to].at
	var bends: Array = road.get("bend", []).map(func(p): return Vector3(p[0], 0, p[1]))
	var flat := Vector3(1, 0, 1)
	var out_a: Vector3 = ((bends[0] if bends else b) - a) * flat
	var out_b: Vector3 = ((bends[-1] if bends else a) - b) * flat
	var spots: Array[Vector3] = [a * flat + out_a.normalized() * RING]
	for p in bends:
		spots.append(p)
	spots.append(b * flat + out_b.normalized() * RING)
	for i in spots.size():
		var pull := (spots[mini(i + 1, spots.size() - 1)] - spots[maxi(i - 1, 0)]) / 5.0
		if i == 0:
			pull = out_a.normalized() * spots[0].distance_to(spots[1]) / 2.6
		elif i == spots.size() - 1:
			pull = -out_b.normalized() * spots[-1].distance_to(spots[-2]) / 2.6
		line.add_point(spots[i], -pull, pull)
	var points := PackedVector3Array()
	var count := maxi(ceili(line.get_baked_length() / STEP), 4)
	for i in count + 1:
		var t := float(i) / count
		var at := line.sample_baked(line.get_baked_length() * t, true)
		at.y = lerpf(a.y, b.y, _slope(t))      # level where it meets the round roads, one even slope between
		points.append(at)
	roads.append({"from": road.from, "to": road.to, "kind": road.kind, "points": points})

static func _slope(t: float) -> float:
	const E := 0.16
	const MOST := 1.0 / (1.0 - E)
	if t < E: return MOST * t * t / (2.0 * E)
	if t > 1.0 - E: return 1.0 - MOST * (1.0 - t) * (1.0 - t) / (2.0 * E)
	return MOST * (t - E / 2.0)

func is_open(id: String) -> bool: return id in open

func is_road_open(road: Dictionary) -> bool: return is_open(road.from) and is_open(road.to)

func next_to(id: String) -> Array:
	var out := []
	for road in roads:
		if road.from == id: out.append(road.to)
		elif road.to == id: out.append(road.from)
	return out

## The neighbour in this direction (x to the right, y down the screen), or "".
func toward(id: String, way: Vector2) -> String:
	var best := ""
	var most := 0.4
	for other: String in next_to(id):
		var to: Vector3 = stops[other].at - stops[id].at
		# A locked neighbour only gets the nod when it is clearly meant.
		var fits := Vector2(to.x, to.z).normalized().dot(way.normalized()) - (0.0 if is_open(other) else 0.15)
		if fits > most + 0.001:
			most = fits
			best = other
	if best == "" and way.x > 0.7:      # it is one road, and to the right is on along it, wherever it turns
		var order := stops.keys()
		best = order.get(order.find(id) + 1) if id != order[-1] else ""
	return best

## The worlds on the way from one to another, both included. [] if there is none.
func path(from: String, to: String, only_open := true) -> Array:
	var came := {from: ""}
	var queue := [from]
	while not queue.is_empty():
		var id: String = queue.pop_front()
		if id == to:
			var out := [to]
			while came[out[0]] != "":
				out.push_front(came[out[0]])
			return out
		for other in next_to(id):
			if not came.has(other) and (not only_open or is_open(other)):
				came[other] = id
				queue.append(other)
	return []

# --- Riding ------------------------------------------------------------------------------------------

## A place on the round road of a world. 0 is in front of the globe, a quarter turn further is to its right.
func on_ring(id: String, angle: float) -> Vector3:
	return stops[id].at + Vector3(sin(angle), 0, cos(angle)) * RING

## Round the globe from an angle, `far` radians to the right (way 1) or to the left (-1).
func _arc(trip: Trip, id: String, from: float, far: float, way: int) -> void:
	var began := trip.long
	var many := maxi(ceili(far * RING / 0.22), 1)
	for i in many + 1:
		trip.add(on_ring(id, from + way * far * i / many))
	trip.rings.append([began, trip.long, id, from, way])

static func _bend(trip: Trip, a: Vector3, corner: Vector3, b: Vector3) -> void:
	trip.bumps.append(trip.long + a.distance_to(corner))
	for i in range(1, 8):
		var t := i / 8.0
		trip.add(a.lerp(corner, t).lerp(corner.lerp(b, t), t))
	trip.add(b)

static func park_angle(difficulty: int) -> float: return PARK + (2 - difficulty) * PARK_STEP

## Standing beside a globe, with enough of the round road behind it.
func parked(id: String, angle: float) -> Trip:
	var out := Trip.new()
	_arc(out, id, angle + 3.0, 3.0, -1)
	return out

## From a place on one round road, driving that way round, to where a ride parks at another. Without an open
## way it crosses the rolled-up road. It always comes to a stop going round to the left, so its nose looks at you.
func ride(from: String, angle: float, turn: int, to: String, end: float) -> Trip:
	var way := path(from, to)
	if way.is_empty():
		way = path(from, to, false)
	var out := Trip.new()
	var now := angle
	for i in way.size() - 1:
		var points := _between(way[i], way[i + 1])
		var off: Vector3 = points[0] - stops[way[i]].at
		var leaves := atan2(off.x, off.z)
		if i > 0:      # just passing: the shorter side
			var last := now
			turn = 1 if fposmod(leaves - last - 2.0 * JOIN, TAU) < fposmod(last - leaves - 2.0 * JOIN, TAU) else -1
			now = last + turn * JOIN
			_bend(out, out.line[-1], on_ring(way[i], last), on_ring(way[i], now))
		_arc(out, way[i], now, fposmod(turn * (leaves - now) - JOIN, TAU), turn)
		var cut := clampi(roundi(JOIN * RING / STEP), 1, (points.size() - 1) / 2)
		_bend(out, out.line[-1], points[0], points[cut])
		for k in range(cut + 1, points.size() - cut):
			out.add(points[k])
		off = points[-1] - stops[way[i + 1]].at
		now = atan2(off.x, off.z)
	if way.size() > 1:
		var last := now
		turn = -1
		now -= JOIN
		_bend(out, out.line[-1], on_ring(to, last), on_ring(to, now))
	_arc(out, to, now, fposmod(turn * (end - now), TAU), turn)
	return out

func _between(a: String, b: String) -> PackedVector3Array:
	for road in roads:
		if road.from == a and road.to == b:
			return road.points
		if road.to == a and road.from == b:
			var back: PackedVector3Array = road.points.duplicate()
			back.reverse()
			return back
	return PackedVector3Array([stops[a].at, stops[b].at])
