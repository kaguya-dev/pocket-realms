class_name CraftBacks
## Development only: finds the few triangles of a handmade piece whose back can be seen from outside (the inside of a sleeve, a
## cape, a leaf) and gives those a second one that looks the other way. So everything handmade is drawn with cull_back: the
## graphics card no longer paints the inside of every toy first, only to cover it again. Called while packing, see dev/look_craft.gd.
## The added points have the normal turned round, and k.w = -1 - what it was, by which craft_ink.gdshader leaves them out.

const DIRECTIONS := 48
const ENOUGH := 1                     ## so many looks must reach the back; with 2 a tree had a hole
const STANDS := -0.5                  ## nobody looks at scenery from further below than this

const HEAD := ["head"]
const MIDDLE := Vector3(0.0, 1.66, 0.0)

static func done(model: Dictionary) -> bool:
	for i in range(3, model.k.size(), 4):
		if model.k[i] > 127: return true
	return false

## Changes the model. Returns [triangles, how many of them got a back].
static func give(name: String, model: Dictionary) -> Array:
	var v: PackedVector3Array = model.v
	var count := v.size()
	var lists: Array = [model.i, model.i1, model.i2]
	var whole := TriangleMesh.new()
	var faces := PackedVector3Array()
	var model_size: int = model.i.size()
	for at: int in model.i: faces.append(v[at])
	if name.begins_with("hair_") or name.begins_with("beard_"):       # they never leave the head, which hides their inside
		for part: String in HEAD:
			var head: Dictionary = LookParts.handmade().piece(part)
			for at: int in head.i: faces.append(MIDDLE + (head.v[at] - MIDDLE) * 0.97)
	whole.create_from_faces(faces)
	var ways: Array[Vector3] = []
	for i in DIRECTIONS * 2:                     # evenly over the whole ball; half of them lie behind any triangle
		var y := 1.0 - (i + 0.5) / DIRECTIONS
		var way := Vector3(sqrt(1.0 - y * y) * cos(i * 2.39996), y, sqrt(1.0 - y * y) * sin(i * 2.39996))
		if way.y > STANDS or not name.begins_with("scene_"): ways.append(way)
	# What bends opens gaps that are shut at rest, as between a sleeve and a wrist: there each closed or open shape hides only itself.
	var bends := range(0, model.w.size()).any(func(k): return model.w[k] > 0.0 and model.b[k] != model.b[0])
	var lumps := {}                              # shape -> what it hides
	var lump_of := _lumps(v, model.i) if bends else {}
	if bends:
		var parts := {}
		for i in range(0, model.i.size(), 3):
			var lump: int = lump_of[_spot(v[model.i[i]])]
			if not parts.has(lump): parts[lump] = PackedVector3Array()
			for k in 3: parts[lump].append(v[model.i[i + k]])
		for lump: int in parts:
			lumps[lump] = TriangleMesh.new()
			parts[lump].append_array(faces.slice(model_size))
			if not lumps[lump].create_from_faces(parts[lump]): lumps[lump] = whole
	var seen := {}                               # a triangle of a lighter version that the full one has too
	var twin := {}                               # point -> its turned one
	var from := PackedInt32Array()
	var told := [model.i.size() / 3, 0]
	for level in 3:
		var list: PackedInt32Array = lists[level]
		var more := PackedInt32Array()
		var reach := whole
		if level > 0 and not bends:              # a lighter shape hides less, or more
			var own := PackedVector3Array()
			for at: int in list: own.append(v[at])
			own.append_array(faces.slice(model_size))
			reach = TriangleMesh.new()
			if own.size() < 9 or not reach.create_from_faces(own): reach = whole
		var beside := {}                         # edges of those that show: a neighbour may show too, between two looks
		for i in range(0, list.size(), 3):
			var id := Vector3i(list[i], list[i + 1], list[i + 2])
			if not seen.has(id): seen[id] = _shows(lumps[lump_of[_spot(v[id.x])]] if bends else reach, v[id.x], v[id.y], v[id.z], ways)
			if seen[id]:
				for k in 3: beside[_edge(v[id[k]], v[id[(k + 1) % 3]])] = true
		for i in range(0, list.size(), 3):
			var id := Vector3i(list[i], list[i + 1], list[i + 2])
			if not seen[id] and not range(3).any(func(k): return beside.has(_edge(v[id[k]], v[id[(k + 1) % 3]]))): continue
			if level == 0: told[1] += 1
			for at: int in [id.x, id.z, id.y]:
				if not twin.has(at):
					twin[at] = count + from.size()
					from.append(at)
				more.append(twin[at])
		list.append_array(more)
		lists[level] = list
	model.i = lists[0]
	model.i1 = lists[1]
	model.i2 = lists[2]
	turn(model, from)
	return told

## Adds these points once more, looking the other way.
static func turn(model: Dictionary, from: PackedInt32Array) -> void:
	var count: int = model.v.size()
	for key: String in ["v", "n", "o", "c", "s", "l", "p", "k", "b", "w"]:
		if not model.has(key): continue
		var list: Variant = model[key]
		var each: int = list.size() / count
		for at in from:
			for j in each: list.append(list[at * each + j])
		model[key] = list
	var n: PackedVector3Array = model.n
	var k: PackedByteArray = model.k
	for i in range(count, count + from.size()):
		n[i] = -n[i]
		for j in 3: k.encode_s8(i * 4 + j, -maxi(k.decode_s8(i * 4 + j), -127))
		k.encode_s8(i * 4 + 3, -1 - k.decode_s8(i * 4 + 3))
	model.n = n
	model.k = k

## The triangles in the order in which the graphics card meets the same points again soonest, and the points in the order it asks for
## them: fewer points to work out twice, and a smaller file. The picture stays.
static func sort(model: Dictionary) -> void:
	var count: int = model.v.size()
	var to := PackedInt32Array()
	to.resize(count)
	to.fill(-1)
	var from := PackedInt32Array()
	for key: String in ["i", "i1", "i2"]:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = model.v
		arrays[Mesh.ARRAY_INDEX] = model[key]
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.optimize_indices_for_cache()
		var list: PackedInt32Array = tool.commit_to_arrays()[Mesh.ARRAY_INDEX]
		assert(list.size() == model[key].size())
		for i in list.size():
			if to[list[i]] < 0:
				to[list[i]] = from.size()
				from.append(list[i])
			list[i] = to[list[i]]
		model[key] = list
	for key: String in ["v", "n", "o", "c", "s", "l", "p", "k", "b", "w"]:
		if not model.has(key): continue
		var was: Variant = model[key]
		var each: int = was.size() / count
		var list: Variant = was.duplicate()
		list.resize(from.size() * each)
		for i in from.size():
			for j in each: list[i * each + j] = was[from[i] * each + j]
		model[key] = list

## Both sides of all of it, for a piece borrowed from the old look.
static func both(model: Dictionary) -> void:
	var count: int = model.v.size()
	turn(model, PackedInt32Array(range(count)))
	for key: String in ["i", "i1", "i2"]:
		var list: PackedInt32Array = model[key]
		for i in range(0, list.size(), 3): list.append_array([list[i] + count, list[i + 2] + count, list[i + 1] + count])
		model[key] = list

static func _spot(at: Vector3) -> Vector3i: return Vector3i((at * 10000.0).round())

## Which points hang together: place -> number of the shape.
static func _lumps(v: PackedVector3Array, list: PackedInt32Array) -> Dictionary:
	var number := {}
	var up := PackedInt32Array()
	for at in list:
		var spot := _spot(v[at])
		if not number.has(spot):
			number[spot] = up.size()
			up.append(up.size())
	for i in range(0, list.size(), 3):
		var a: int = number[_spot(v[list[i]])]
		while up[a] != a: a = up[a]
		for k in [1, 2]:
			var b: int = number[_spot(v[list[i + k]])]
			while up[b] != b: b = up[b]
			up[b] = a
	var out := {}
	for spot: Vector3i in number:
		var a: int = number[spot]
		while up[a] != a: a = up[a]
		out[spot] = a
	return out

static func _edge(a: Vector3, b: Vector3) -> Vector3i: return Vector3i(((a + b) * 5000.0).round())

## The same for the arrays of a mesh that a script made for the handmade materials (CUSTOM1 as bytes, tangents, no bones).
static func both_arrays(arrays: Array) -> void:
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()
	for at in Mesh.ARRAY_MAX:
		if arrays[at] == null or at == Mesh.ARRAY_INDEX: continue
		var list: Variant = arrays[at]
		var more: Variant = list.duplicate()
		if at == Mesh.ARRAY_NORMAL:
			for i in count: more[i] = -more[i]
		elif at == Mesh.ARRAY_CUSTOM1:
			for i in count:
				for j in 3: more.encode_s8(i * 4 + j, -maxi(more.decode_s8(i * 4 + j), -127))
				more.encode_s8(i * 4 + 3, -1 - more.decode_s8(i * 4 + 3))
		list.append_array(more)
		arrays[at] = list
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, index.size(), 3): index.append_array([index[i] + count, index[i + 2] + count, index[i + 1] + count])
	arrays[Mesh.ARRAY_INDEX] = index

static func _shows(whole: TriangleMesh, a: Vector3, b: Vector3, c: Vector3, ways: Array[Vector3]) -> bool:
	var front := (c - a).cross(b - a).normalized()
	if front == Vector3.ZERO: return false
	var hits := 0
	for spot: Vector3 in [(a + b + c) / 3.0, a * 0.8 + b * 0.1 + c * 0.1, a * 0.1 + b * 0.8 + c * 0.1, a * 0.1 + b * 0.1 + c * 0.8]:
		for way in ways:
			if way.dot(front) > -0.05: continue
			if whole.intersect_ray(spot - front * 0.0002, way).is_empty():
				hits += 1
				if hits >= ENOUGH: return true
	return false
