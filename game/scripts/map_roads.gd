class_name MapRoads
extends RefCounted
## Where the snow globes stand on the map and which roads join them. Knows nothing about pictures.
## Everything comes from data/map.json; a world that isn't there yet gets a place behind the last one.

const STEP := 0.34             ## metres between two points of a road
const APART := Vector2(7.8, 1.6)

var stops := {}                ## world id -> {at: where the party stands, felt, props}
var roads: Array = []          ## [{from, to, kind, points: PackedVector3Array}]
var open := []                 ## worlds the host may enter

func _init(worlds: Array = GameData.WORLDS) -> void:
	var data: Dictionary = GameData.map()
	var last := ""
	for id: String in worlds:
		var info: Dictionary = data.stops.get(id, {})
		var at := Vector2.ZERO
		if info:
			at = Vector2(info.at[0], info.at[1])
		elif last != "":
			at = Vector2(stops[last].at.x, stops[last].at.z) + APART * Vector2(1, 1 if stops.size() % 2 else -1)
		stops[id] = {"at": Vector3(at.x, 0, at.y), "felt": Color(info.get("felt", GameData.world(id).get("accent", "c9a26a"))), "props": info.get("props", [])}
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
	line.bake_interval = 0.1
	var spots: Array[Vector3] = [stops[road.from].at]
	for b in road.get("bend", []):
		spots.append(Vector3(b[0], 0, b[1]))
	spots.append(stops[road.to].at)
	for i in spots.size():
		var before: Vector3 = spots[maxi(i - 1, 0)]
		var after: Vector3 = spots[mini(i + 1, spots.size() - 1)]
		var pull := (after - before) / 6.0
		line.add_point(spots[i], -pull, pull)
	var points := PackedVector3Array()
	var count := ceili(line.get_baked_length() / STEP)
	for i in count + 1:
		points.append(line.sample_baked(line.get_baked_length() * i / count, true))
	roads.append({"from": road.from, "to": road.to, "kind": road.kind, "points": points})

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

## The whole walk as points. Without an open way the toys simply hop across the rolled-up road.
func walk(from: String, to: String) -> PackedVector3Array:
	var way := path(from, to)
	if way.is_empty():
		way = path(from, to, false)
	var out := PackedVector3Array([stops[from].at])
	for i in way.size() - 1:
		out.append_array(_between(way[i], way[i + 1]).slice(1))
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

static func length(points: PackedVector3Array) -> float:
	var sum := 0.0
	for i in points.size() - 1:
		sum += points[i].distance_to(points[i + 1])
	return sum
