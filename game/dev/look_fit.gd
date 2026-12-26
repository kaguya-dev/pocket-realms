extends Node
## Development only: do things cut into each other more on some body sizes than on a regular body? The sculptors fit pieces
## on the regular body (tools/craft/craft fit); this looks at what LookBody and LookPlan make of them.
##   LIMIT=170 tools/run --headless res://dev/look_fit.tscn -- --autopilot=none --port=N [--loud]

const POSES := [["Idle", 0.4], ["Running_A", 0.12]]
const SAME := 0.02                 ## metres; less more than on a regular body nobody sees
const TOYS := [{"hair": "long", "hat": "none", "back": "backpack", "neck": "scarf"}, {"hair": "curly", "back": "backpack", "neck": "ruff", "cape": "knight"}, {"hair": "bob", "hat": "straw", "back": "quiver", "neck": "cards", "top": "rogue"},
	{"hair": "pigtails", "neck": "float", "back": "snail", "top": "mage"}, {"hair": "none", "hat": "knight", "back": "jetpack", "neck": "headphones", "top": "barbarian"}, {"hair": "ponytail", "beard": "long", "back": "music_box", "neck": "bell"},
	{"hair": "short", "hat": "top_hat", "back": "wings", "cape": "mage", "neck": "leaves"}, {"hair": "spiky", "hat": "barbarian", "back": "hourglass", "horns": "ram"}]
const ARMORS := ["", "acorn_plate", "patchwork_robe", "button_mail", "ribbon_cloak", "felt_vest"]
const WAYS := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]

var _worst := {}        # "size pair" -> [depth more than regular, what]

func _ready() -> void:
	var loud := "--loud" in OS.get_cmdline_user_args()
	var sizes := []
	for shape: String in ["regular", "chunky", "slim"]:
		for head: String in ["regular", "big", "small"]:
			for height: String in ["regular", "short", "tall"]:
				if height == "regular" or shape != "regular" and head != "regular": sizes.append({"shape": shape, "head_size": head, "height": height})
	for i in TOYS.size():
		var armor: String = ARMORS[i % ARMORS.size()]
		var usual := {}
		for size: Dictionary in sizes:
			var found := _cuts(TOYS[i].merged(size), armor)
			if usual.is_empty():
				usual = found
			for pair: String in found:
				var more: float = found[pair][0] - usual.get(pair, [0.0])[0]
				var id := "%-8s %-8s %-8s %s" % [size.shape, size.head_size, size.height, pair]
				if loud and more > SAME: print("%s +%.0f mm %s" % [id, more * 1000.0, found[pair][1]])
				if more > _worst.get(id, [0.0])[0]: _worst[id] = [more, found[pair][1]]
	var ids := _worst.keys().filter(func(id): return _worst[id][0] > SAME)
	ids.sort_custom(func(a, b): return _worst[a][0] > _worst[b][0])
	for id: String in ids.slice(0, 40): print("DEEPER %s  +%.0f mm  %s" % [id, _worst[id][0] * 1000.0, _worst[id][1]])
	print("FIT %s look: %d of %d kinds of meeting are more than %d mm deeper than on a regular body" % ["new" if LookParts.crafted else "old", ids.size(), _worst.size(), SAME * 1000.0])
	get_tree().quit()

## {"head/back": [deepest, "hair_long in back_backpack"]}
func _cuts(look: Dictionary, armor: String) -> Dictionary:
	var toy := CharacterVisual.new()
	add_child(toy)
	var equip := {"armor": {"id": armor, "rarity": 2, "level": 1, "affixes": [], "uid": ""}} if armor else {}
	toy.setup_hero({"look": Loadout.default_look().merged(look, true), "equip": equip, "class": "guard"})
	var out := {}
	for pose: Array in POSES:
		toy.anim.play(pose[0])
		toy.anim.seek(pose[1], true)
		if toy.life._apart > 0.0:
			toy.life.nudge("upperarm.l", Vector3(toy.life._apart, 0, 0))
			toy.life.nudge("upperarm.r", Vector3(-toy.life._apart, 0, 0))
		var groups := _posed(toy)
		for pair: Array in [["head", "neck"], ["head", "back"], ["head", "trunk"], ["arm", "trunk"], ["arm", "back"], ["key", "back"], ["key", "head"], ["back", "trunk"], ["neck", "trunk"]]:
			for a: Array in groups.get(pair[0], []):
				for b: Array in groups.get(pair[1], []):
					for two: Array in [[a, b], [b, a]]:
						var deep := _deepest(two[0][1], two[1][2], two[1][3])
						if deep > out.get("/".join(pair), [0.0])[0]: out["/".join(pair)] = [deep, "%s in %s, %s" % [two[0][0], two[1][0], pose[0]]]
	toy.free()
	return out

## group -> [[part, points, TriangleMesh]], in the pose of the skeleton and the size of the body.
func _posed(toy: CharacterVisual) -> Dictionary:
	var bones: Array[Transform3D] = []
	var names: Array[String] = []
	var skin := LookBody.skin(toy._worn.look, toy._skeleton)
	for i in skin.get_bind_count():
		names.append(skin.get_bind_name(i))
		bones.append(toy._skeleton.get_bone_global_pose(toy._skeleton.find_bone(names[i])) * skin.get_bind_pose(i))
	var out := {}
	for part: String in toy._worn.parts:
		if part.begins_with("leg_") or part.begins_with("strap_") or part.begins_with("charm_"): continue
		var m := LookParts.part(part)
		var v := PackedVector3Array()
		var side := PackedByteArray()         # what each point hangs on: 0 trunk, 1 arm, 2 head, 3 legs
		var to: Transform3D = toy._worn.moved.get(part, Transform3D())
		for i in m.v.size():
			var spot := Vector3.ZERO
			var best: int = i * 4
			for k in range(i * 4, i * 4 + 4):
				if m.w[k] > 0.0: spot += bones[m.b[k]] * (to * m.v[i]) * m.w[k]
				if m.w[k] > m.w[best]: best = k
			v.append(spot)
			var bone := names[m.b[best]]
			side.append(2 if bone == "head" else 1 if "arm" in bone or "wrist" in bone or "hand" in bone else 3 if "leg" in bone or "foot" in bone or "toe" in bone else 0)
		for which in 3:
			var faces := PackedVector3Array()
			var points := {}
			for t in range(0, m.i.size(), 3):
				if side[m.i[t]] == which:
					for k in 3:
						faces.append(v[m.i[t + k]])
						points[v[m.i[t + k]]] = true
			if faces.size() < 60: continue
			var net := TriangleMesh.new()
			if not net.create_from_faces(faces): continue
			var group: String = "head" if which == 2 else "arm" if which == 1 else "neck" if part.begins_with("neck_") else "back" if part.begins_with("back_") else "cape" if part.begins_with("cape_") else "trunk"
			if not out.has(group): out[group] = []
			var list := points.keys()
			out[group].append([part, list.filter(func(p): return hash(p) % 3 == 0) if list.size() > 900 else list, net, faces])
	var key := toy.key.get_parent() as BoneAttachment3D
	var at := toy._skeleton.get_bone_global_pose(toy._skeleton.find_bone(key.bone_name)) * toy.key.transform
	var k: Dictionary = LookParts.part("key_" + toy._worn.look.key)
	var spots: Array = Array(at * (k.v as PackedVector3Array)).filter(func(p): return (at.affine_inverse() * p).z < 0.12)      # the lobes; the shaft belongs inside
	var round_ := PackedVector3Array()
	for i in k.i: round_.append(at * k.v[i])
	var solid := TriangleMesh.new()
	solid.create_from_faces(round_)
	out.key = [["key", spots, solid, round_]]
	return out

## How deep the deepest of these points lies inside: the shortest way out, along six ways.
func _deepest(points: Array, net: TriangleMesh, faces: PackedVector3Array) -> float:
	var deep := 0.0
	for p: Vector3 in points:
		var shortest := 9.0
		for way: Vector3 in WAYS:
			var hit := net.intersect_ray(p, way)
			var f: int = hit.get("face_index", 0) * 3
			if hit.is_empty() or (faces[f + 2] - faces[f]).cross(faces[f + 1] - faces[f]).dot(way) < 0.0:      # nothing there, or its outside
				shortest = 0.0
				break
			shortest = minf(shortest, p.distance_to(hit.position))
			if shortest <= deep: break
		if shortest < 9.0: deep = maxf(deep, shortest)
	return deep
