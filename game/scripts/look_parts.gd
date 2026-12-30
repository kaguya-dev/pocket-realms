class_name LookParts
extends Resource
## Every sculpted piece a toy can wear, as raw arrays. Plain arrays join into one mesh in a moment,
## without asking the graphics card for anything.
## There are two sets: the handmade one (tools/craft/pack.py), and the old one (tools/looks/bake.py), which only development
## still sees and which no build carries.

@export var bones: PackedStringArray
## name -> {v, n, o, c, s, l, b, w, i, i1, i2}; o = the smooth normals of the ink line.
## Handmade: {v, n, o, c, s, k, b, w, i, i1, i2}, sometimes p. See dressed().
@export var models := {}
## The handmade sets keep each piece pressed: name -> [size, bytes], see press(). All of them open would take 120 MB of a phone's
## memory and a third more of its storage. piece() opens one when it is needed, in about a tenth of a millisecond.
@export var pressed := {}

const FAR := [0.016, 0.034]    ## how far off, in metres, the two lighter versions of a part may be
const KEEP := 24              ## joined meshes remembered, enough for a full lobby
## What things are made of. The order is that of KINDS in tools/craft/pack.py.
enum Kind {SKIN, HAIR, FELT, KNIT, PLUSH, LEATHER, WOOD, PAPER, CLAY, PLASTIC, CERAMIC, GLASS, TIN, BRASS, GLOW}

static var crafted := not ("--look=old" in OS.get_cmdline_user_args() and ResourceLoader.exists("res://assets/looks/parts.res"))      ## the handmade look; toys keep the look they were made with
const OPEN := 32               ## pieces that stay open in case they are needed again
var _open := {}

static var _all: LookParts
static var _new: LookParts
static var _joined := {}
static var _borrowed := {}      ## today's pieces, converted when somebody wears them

func has_piece(name: String) -> bool: return pressed.has(name) or models.has(name)

func piece_names() -> Array: return pressed.keys() if pressed else models.keys()

## The arrays of one piece. Don't change what you get.
func piece(name: String) -> Dictionary:
	if not pressed.has(name): return models[name]
	var out: Variant = _open.get(name)
	if out == null:
		out = bytes_to_var((pressed[name][1] as PackedByteArray).decompress(pressed[name][0], FileAccess.COMPRESSION_ZSTD))
	_open.erase(name)             # newest last
	_open[name] = out
	if _open.size() > OPEN: _open.erase(_open.keys()[0])
	return out

## Development: puts a piece in.
func press(name: String, model: Dictionary) -> void:
	var raw := var_to_bytes(model)
	pressed[name] = [raw.size(), raw.compress(FileAccess.COMPRESSION_ZSTD)]

## The names of the bones, in the order the pieces count them; both sets have the same.
static func rig_bones() -> PackedStringArray: return handmade().bones if crafted else all().bones

static func all() -> LookParts:
	if _all == null:
		_all = load("res://assets/looks/parts.res")
		_all.models.merge(load("res://assets/looks/eggs_parts.res").models)      # made by tools/looks/eggs.py
	return _all

static func handmade() -> LookParts:
	if _new == null:
		_new = load("res://assets/craft/worn.res")
	return _new

static func has(name: String) -> bool:
	return CircusWorn.has(name) or (handmade().has_piece(name) or _borrowed.has(name) or EngineerTools.knows(name) if crafted else all().models.has(name))

## Is this one really handmade, not borrowed?
static func is_new(name: String) -> bool:
	return crafted and (handmade().has_piece(name) or CircusWorn.has(name))

## The arrays of one piece, in the look that is worn now. Don't change what you get.
static func part(name: String) -> Dictionary:
	if CircusWorn.has(name) and not has_made(name): keep(name, CircusWorn.make(name))      # made in code
	if not crafted:
		return all().models[name]
	if handmade().has_piece(name):
		return handmade().piece(name)
	if not _borrowed.has(name):
		_borrowed[name] = EngineerTools.make(name) if EngineerTools.knows(name) else dressed(all().models[name])
	return _borrowed[name]

static func has_made(name: String) -> bool: return _borrowed.has(name) if crafted else all().models.has(name)

## Adds a piece made while playing.
static func keep(name: String, model: Dictionary) -> void:
	if crafted: _borrowed[name] = model
	else: all().models[name] = model

## Every name of the set that is worn now.
static func names() -> Array: return handmade().piece_names() if crafted else all().models.keys()

## A piece of today's set, ready for the new materials: s = brightness and sway, k = the normal at rest, the kind of stuff + 16 x (thickness of the ink line, 0..7).
static func dressed(old: Dictionary) -> Dictionary:
	if old.has("k"):
		return old
	var out := old.duplicate()
	var count: int = old.v.size()
	var s: PackedVector2Array = old.s.duplicate()
	var k := PackedByteArray()
	k.resize(count * 4)
	for i in count:
		var n: Vector3 = old.n[i]
		var shine: float = old.s[i].y
		var slot := int(old.c[i].a * 255.0)
		var kind := Kind.FELT
		if shine > 1.0: kind = Kind.GLOW
		elif slot == 1 or slot == 11: kind = Kind.SKIN
		elif slot == 2: kind = Kind.HAIR
		elif shine > 0.75: kind = Kind.BRASS
		elif shine > 0.5: kind = Kind.TIN
		elif shine > 0.2: kind = Kind.PLASTIC
		elif slot == 5: kind = Kind.LEATHER
		k.encode_s8(i * 4, roundi(n.x * 127.0))
		k.encode_s8(i * 4 + 1, roundi(n.y * 127.0))
		k.encode_s8(i * 4 + 2, roundi(n.z * 127.0))
		k[i * 4 + 3] = kind + 16 * clampi(roundi(old.l[i].x * 8.0) - 1, 0, 7)
		s[i].y = old.l[i].y
	out.s = s
	out.k = k
	CraftBacks.both(out)
	return out

## The joined mesh of these parts, remembered while it is likely to be needed again.
static func mesh(parts: Array, moved := {}, skinned := true) -> ArrayMesh:
	var id := str(parts, moved, skinned, crafted)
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
	return joined(parts.map(func(p): return _on_skin(part(p)) if crafted and p.begins_with("face_") else part(p)), parts.map(func(p): return moved.get(p)), skinned, true)

## The same piece, marked for craft_ink.gdshader as one that lies on the skin. Nothing on a face sways, so its sway says it.
static func _on_skin(m: Dictionary) -> Dictionary:
	var out := m.duplicate()
	var s: PackedVector2Array = m.s.duplicate()
	for i in s.size():
		s[i].y = -1.0
	out.s = s
	return out

## The same for any arrays. where: a Transform3D or null for each. inked: with what the ink line needs.
static func joined(pieces: Array, where: Array, skinned: bool, inked: bool, far: Array = FAR) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var o := PackedFloat32Array()
	var rest := PackedVector3Array()          # where a point sat before anything moved it, for patterns and faces
	var c := PackedColorArray()
	var s := PackedVector2Array()
	var l := PackedVector2Array()
	var k := PackedByteArray()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var idx: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]      # near, far, further
	for at in pieces.size():
		var m: Dictionary = pieces[at]
		var start := v.size()
		if where[at] != null:
			var to: Transform3D = where[at]
			v.append_array(to * (m.v as PackedVector3Array))
			n.append_array(Transform3D(to.basis.orthonormalized(), Vector3.ZERO) * (m.n as PackedVector3Array))
			if inked: o.append_array(_turned(m.o, to.basis.orthonormalized()))
		else:
			v.append_array(m.v)
			n.append_array(m.n)
			if inked: o.append_array(m.o)
		rest.append_array(m.v)
		c.append_array(m.c)
		s.append_array(m.s)
		if inked and not m.has("k"):
			l.append_array(m.l)
		else:
			k.append_array(m.k)
			if m.has("p"):
				l.append_array(m.p)
			else:
				var none := PackedVector2Array()      # no picture of its own
				none.resize(m.v.size())
				l.append_array(none)
		b.append_array(m.b)
		w.append_array(m.w)
		for level in 3:
			var more: PackedInt32Array = m[["i", "i1", "i2"][level]].duplicate()
			for i in more.size():
				more[i] += start
			idx[level].append_array(more)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_CUSTOM0] = rest.to_byte_array().to_float32_array()
	arrays[Mesh.ARRAY_TEX_UV] = s
	arrays[Mesh.ARRAY_TEX_UV2] = l
	var format := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if inked:
		arrays[Mesh.ARRAY_TANGENT] = o
	if not k.is_empty():
		arrays[Mesh.ARRAY_CUSTOM1] = k
		format |= Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	if skinned:
		arrays[Mesh.ARRAY_BONES] = b
		arrays[Mesh.ARRAY_WEIGHTS] = w
	arrays[Mesh.ARRAY_INDEX] = idx[0]
	var lighter := {}
	for level in far.size():
		if idx[level + 1].size() < idx[level].size():
			lighter[far[level]] = idx[level + 1]
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lighter, format)
	return made

static func _turned(from: PackedFloat32Array, by: Basis) -> PackedFloat32Array:
	var out := from.duplicate()
	for i in range(0, out.size(), 4):
		var line := by * Vector3(out[i], out[i + 1], out[i + 2])
		out[i] = line.x
		out[i + 1] = line.y
		out[i + 2] = line.z
	return out

## Development: two lighter triangle lists over the same points, for toys far from the camera.
static func simplify(model: Dictionary, far: Array = FAR) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = model.v
	arrays[Mesh.ARRAY_NORMAL] = model.n
	arrays[Mesh.ARRAY_INDEX] = model.i
	var whole := ImporterMesh.new()
	whole.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	whole.generate_lods(45.0, 60.0, [])
	for level in far.size():
		var best: PackedInt32Array = model.i
		for k in whole.get_surface_lod_count(0):
			var fewer := whole.get_surface_lod_indices(0, k)
			if whole.get_surface_lod_size(0, k) <= far[level] and fewer.size() < best.size():
				best = fewer
		model["i%d" % (level + 1)] = best.duplicate()      # or a piece that has no lighter shape shares one list three times
