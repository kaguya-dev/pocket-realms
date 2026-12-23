class_name LookParts
extends Resource
## Every sculpted piece a toy can wear, as raw arrays (made by tools/looks/bake.py).
## Plain arrays join into one mesh in a moment, without asking the graphics card for anything.

@export var bones: PackedStringArray
@export var models := {}      ## name -> {v, n, o, c, s, l, b, w, i}; o = the smooth normals of the ink line

const KEEP := 24              ## joined meshes remembered, enough for a full lobby

static var _all: LookParts
static var _joined := {}

static func all() -> LookParts:
	if _all == null:
		_all = load("res://assets/looks/parts.res")
	return _all

static func has(part: String) -> bool:
	return all().models.has(part)

## The joined mesh of these parts, remembered while it is likely to be needed again.
static func mesh(parts: Array, moved := {}, skinned := true) -> ArrayMesh:
	var id := str(parts, moved, skinned)
	var made: ArrayMesh = _joined.get(id)
	if made == null:
		made = join(parts, moved, skinned)
	_joined.erase(id)           # newest last
	_joined[id] = made
	if _joined.size() > KEEP:
		_joined.erase(_joined.keys()[0])
	return made

## Joins parts into one mesh. moved: {part: Transform3D} for pieces that sit elsewhere.
static func join(parts: Array, moved := {}, skinned := true) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var o := PackedFloat32Array()
	var rest := PackedVector3Array()          # where a point sat before anything moved it, for patterns and faces
	var c := PackedColorArray()
	var s := PackedVector2Array()
	var l := PackedVector2Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var idx := PackedInt32Array()
	for part: String in parts:
		var m: Dictionary = all().models[part]
		var start := v.size()
		if moved.has(part):
			var to: Transform3D = moved[part]
			v.append_array(to * (m.v as PackedVector3Array))
			n.append_array(Transform3D(to.basis.orthonormalized(), Vector3.ZERO) * (m.n as PackedVector3Array))
			o.append_array(_turned(m.o, to.basis.orthonormalized()))
		else:
			v.append_array(m.v)
			n.append_array(m.n)
			o.append_array(m.o)
		rest.append_array(m.v)
		c.append_array(m.c)
		s.append_array(m.s)
		l.append_array(m.l)
		b.append_array(m.b)
		w.append_array(m.w)
		var from := idx.size()
		idx.append_array(m.i)
		if start > 0:
			for i in range(from, idx.size()):
				idx[i] += start
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TANGENT] = o
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_CUSTOM0] = rest.to_byte_array().to_float32_array()
	arrays[Mesh.ARRAY_TEX_UV] = s
	arrays[Mesh.ARRAY_TEX_UV2] = l
	if skinned:
		arrays[Mesh.ARRAY_BONES] = b
		arrays[Mesh.ARRAY_WEIGHTS] = w
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh

static func _turned(from: PackedFloat32Array, by: Basis) -> PackedFloat32Array:
	var out := from.duplicate()
	for i in range(0, out.size(), 4):
		var line := by * Vector3(out[i], out[i + 1], out[i + 2])
		out[i] = line.x
		out[i + 1] = line.y
		out[i + 2] = line.z
	return out
