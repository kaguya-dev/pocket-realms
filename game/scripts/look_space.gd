class_name LookSpace
extends RefCounted
## Where a toy is solid: head, hair, hat, belly, necklace and armour as two small grids of distances,
## made from the very parts it wears. Emotes ask it where a hand may be. Made once per outfit, on a
## spare thread, the first time somebody shows an emote.

const CELL := 0.07
const HAND := 0.135                 ## radius of a mitt
const PALM := Vector3(0.051, -0.012, 0.02)     ## the middle of a mitt, from its bone, for the left hand at rest
const PALM_NEW := Vector3(0.026, -0.004, 0.034)         ## the same for the handmade doll
const KEEP := 12
const NEAR := 0.8                   ## no hand is ever interested in more than this
const BODY := ["root", "hips", "spine", "chest"]
const NECK := 1.24                  ## height of the head bone at rest
const HIPS := 0.97                  ## height of the chest bone at rest

static var _made := {}              # outfit -> LookSpace

var ready := false
var head := Field.new(Vector3(-1.02, 0.72, -0.42), Vector3i(30, 19, 23))
var body := Field.new(Vector3(-0.88, 0.16, -0.42), Vector3i(26, 21, 22))

## The space of this toy; `ready` turns true a moment later, or at once when `now`.
static func of(parts: Array, moved: Dictionary, look: Dictionary, now := false) -> LookSpace:
	var id := str(parts, moved, look.height, look.shape, look.head_size, LookParts.crafted)
	var space: LookSpace = _made.get(id)
	if space == null:
		space = LookSpace.new()
		var work := space._make.bind(parts.map(LookParts.part), LookParts.all().bones, parts.duplicate(), moved.duplicate(), LookBody.head_size(look), LookBody.wide(look))
		if now:
			work.call()
			space._done()
		else:
			WorkerThreadPool.add_task(func():
				work.call()
				space._done.call_deferred(), false, "toy space")
	_made.erase(id)
	_made[id] = space
	if _made.size() > KEEP:
		_made.erase(_made.keys()[0])
	return space

func _done() -> void: ready = true

func _make(models: Array, bones: PackedStringArray, parts: Array, moved: Dictionary, big: float, wide: float) -> void:
	for at in parts.size():
		var part: String = parts[at]
		if part.begins_with("arm_") or part.begins_with("leg_"):
			continue
		var m: Dictionary = models[at]
		var v: PackedVector3Array = (moved[part] as Transform3D) * (m.v as PackedVector3Array) if moved.has(part) else (m.v as PackedVector3Array).duplicate()
		var n: PackedVector3Array = m.n
		var bone_of: PackedInt32Array = m.b
		var weight: PackedFloat32Array = m.w
		var kind := PackedByteArray()          # 1 head, 2 body, 0 neither
		kind.resize(v.size())
		for i in v.size():
			var best := i * 4
			for k in range(i * 4 + 1, i * 4 + 4):
				if weight[k] > weight[best]:
					best = k
			var bone := bones[bone_of[best]]
			if bone == "head":
				kind[i] = 1
				v[i] = Vector3(0, NECK, 0) + (v[i] - Vector3(0, NECK, 0)) * big
			elif bone in BODY:
				kind[i] = 2
				v[i] = Vector3(v[i].x * wide, v[i].y, v[i].z * wide)
		var corners: PackedInt32Array = m.i2 if not (m.i2 as PackedInt32Array).is_empty() else m.i
		for t in range(0, corners.size(), 3):
			var a := corners[t]
			var b := corners[t + 1]
			var c := corners[t + 2]
			if kind[a] == 0 or kind[a] != kind[b] or kind[a] != kind[c]:
				continue
			(head if kind[a] == 1 else body).add_triangle(v[a], v[b], v[c], n[a])
	head.finish(false)
	body.finish(true)

## The first free place for a hand that comes from the front, at rest. `lower`: on the belly, not on the face.
func front(at: Vector2, on_head: bool, gap := 0.02) -> Vector3:
	var field := head if on_head else body
	var spot := Vector3(at.x, at.y, 1.0)
	while spot.z > 0.1:
		var free := field.at(spot) - HAND - gap
		if not on_head:
			free = minf(free, head.at(spot) - HAND - gap)      # a long beard hangs over the belly
		if free <= 0.012:
			break
		spot.z -= maxf(free * 0.8, 0.01)
	return spot

## The same from the side, for hands on the hips. `side` 1 is the left.
func beside(side: float, high: float, z: float, gap := 0.02) -> Vector3:
	var spot := Vector3(0.85 * side, high, z)
	while absf(spot.x) > 0.2:
		var free := body.at(spot) - HAND - gap
		if free <= 0.012:
			break
		spot.x -= side * maxf(free * 0.8, 0.01)
	return spot

## Distances to a surface, below zero inside of it.
class Field:
	var from: Vector3
	var count: Vector3i
	var far := PackedFloat32Array()
	var _under := PackedFloat32Array()      # the same for surfaces that face the other way
	var _touched := PackedByteArray()

	func _init(start: Vector3, cells: Vector3i) -> void:
		from = start
		count = cells
		far.resize(cells.x * cells.y * cells.z)
		far.fill(NEAR)
		_under.resize(far.size())
		_under.fill(NEAR)
		_touched.resize(far.size())

	func add_triangle(a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
		var steps := maxi(1, ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / (CELL * 0.75)))
		for i in steps + 1:
			for k in steps + 1 - i:
				_dot(a + (b - a) * (float(i) / steps) + (c - a) * (float(k) / steps), normal)

	## One point of the surface: the cells around it learn how far they are from it.
	func _dot(p: Vector3, normal: Vector3) -> void:
		var q := (p - from) / CELL
		var cx := roundi(q.x)
		var cy := roundi(q.y)
		var cz := roundi(q.z)
		if cx < -1 or cy < -1 or cz < -1 or cx > count.x or cy > count.y or cz > count.z:
			return
		for z in range(maxi(cz - 1, 0), mini(cz + 2, count.z)):
			for y in range(maxi(cy - 1, 0), mini(cy + 2, count.y)):
				for x in range(maxi(cx - 1, 0), mini(cx + 2, count.x)):
					var way := Vector3(x, y, z) - q
					var d := way.length() * CELL
					var i := x + count.x * (y + count.y * z)
					if way.dot(normal) >= 0.0:
						far[i] = minf(far[i], d)
					else:
						_under[i] = minf(_under[i], d)
					if x == cx and y == cy and z == cz:
						_touched[i] = 1

	## Finds out what is inside, then spreads the distances. `layers`: open at the neck and below, so every height is closed by itself.
	func finish(layers: bool) -> void:
		var row := count.x
		var layer := count.x * count.y
		var open := PackedByteArray()
		open.resize(far.size())
		var todo := PackedInt32Array()
		for y in count.y:
			for x in count.x:
				var i := x + row * y + layer * (count.z - 1)
				open[i] = 1
				todo.append(i)
		var ways := [1, -1, layer, -layer] if layers else [1, -1, layer, -layer, row, -row]
		while not todo.is_empty():
			var i := todo[todo.size() - 1]
			todo.resize(todo.size() - 1)
			var x := i % row
			var y := (i / row) % count.y
			var z := i / layer
			for k in ways.size():
				if k == 0 and x == row - 1 or k == 1 and x == 0 or k == 2 and z == count.z - 1 or k == 3 and z == 0 or k == 4 and y == count.y - 1 or k == 5 and y == 0:
					continue
				var to: int = i + ways[k]
				if open[to] == 0 and _touched[to] == 0:
					open[to] = 1
					todo.append(to)
		for i in far.size():
			if _touched[i] == 0:
				far[i] = minf(far[i], _under[i]) * (1.0 if open[i] else -1.0)
			elif absf(far[i] - _under[i]) < 0.03:
				far[i] = 0.0            # thin cloth has two sides; this is somewhere between them
			elif _under[i] < far[i]:
				far[i] = -_under[i]
		_under.clear()
		_spread(1.0, open)
		_spread(-1.0, open)

	## Two sweeps through the grid, there and back.
	func _spread(sign: float, open: PackedByteArray) -> void:
		var row := count.x
		var layer := count.x * count.y
		var near: Array[Vector4i] = []
		for z in range(-1, 1):
			for y in range(-1, 2):
				for x in range(-1, 2):
					if z < 0 or y < 0 or y == 0 and x < 0:
						near.append(Vector4i(x, y, z, x + row * y + layer * z))
		var gaps := PackedFloat32Array()
		for way in near:
			gaps.append(Vector3(way.x, way.y, way.z).length() * CELL)
		for turn: int in [1, -1]:
			for step in far.size():
				var i := step if turn == 1 else far.size() - 1 - step
				if _touched[i] or (open[i] == 1) != (sign > 0.0):
					continue
				var x := i % row
				var y := (i / row) % count.y
				var z := i / layer
				var best := far[i] * sign
				for k in near.size():
					var way := near[k]
					var nx := x + way.x * turn
					var ny := y + way.y * turn
					var nz := z + way.z * turn
					if nx < 0 or ny < 0 or nz < 0 or nx >= row or ny >= count.y or nz >= count.z:
						continue
					best = minf(best, maxf(far[i + way.w * turn] * sign, 0.0) + gaps[k])
				far[i] = best * sign

	func at(p: Vector3) -> float:
		var q := ((p - from) / CELL).clamp(Vector3.ZERO, Vector3(count) - Vector3.ONE * 1.001)
		var x := int(q.x)
		var y := int(q.y)
		var z := int(q.z)
		var fx := q.x - x
		var fy := q.y - y
		var i := x + count.x * (y + count.y * z)
		var up := i + count.x
		var on := count.x * count.y
		var a := lerpf(lerpf(far[i], far[i + 1], fx), lerpf(far[up], far[up + 1], fx), fy)
		var b := lerpf(lerpf(far[i + on], far[i + on + 1], fx), lerpf(far[up + on], far[up + on + 1], fx), fy)
		return lerpf(a, b, q.z - z)

	## The way out, a unit vector.
	func away(p: Vector3) -> Vector3:
		var e := CELL * 0.6
		var way := Vector3(at(p + Vector3(e, 0, 0)) - at(p - Vector3(e, 0, 0)), at(p + Vector3(0, e, 0)) - at(p - Vector3(0, e, 0)), at(p + Vector3(0, 0, e)) - at(p - Vector3(0, 0, e)))
		return way.normalized() if way.length_squared() > 0.000001 else Vector3.BACK
