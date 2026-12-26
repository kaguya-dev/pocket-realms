extends Node
## Development only: every colour a player can pick shows on the piece it is for, and no cloth covers the boots.
##   LIMIT=60 tools/run --headless res://dev/looks_check.tscn -- --autopilot=none --port=N [--loud]

const SLOTS := ["fixed", "skin", "hair", "top", "legs", "boots", "hat", "cape", "extra", "trim", "gear", "face", "worn", "neck", "back"]     # as in tools/looks/model.py
## colour choice -> [the slot it dyes, the parts it is for, the least of their surface it must reach]
const DYES := {"skin": ["face", ["head"], 0.95], "hair_color": ["hair", ["hair", "beard"], 0.9], "top_color": ["top", ["top"], 0.4], "legs_color": ["legs", ["leg_left"], 0.2],
	"boots_color": ["boots", ["leg_left"], 0.4], "hat_color": ["hat", ["hat"], 0.35], "cape_color": ["cape", ["cape"], 0.55], "face_color": ["worn", ["face"], 0.3],
	"neck_color": ["neck", ["neck"], 0.4], "back_color": ["back", ["back"], 0.35], "extra_color": ["extra", ["horns"], 0.35], "key_color": ["trim", ["key"], 0.6]}
## Handmade pieces keep the lovely detail in its own colour, so a little less is left for the dye: the barbarian's boot has a wide
## fur cuff (39 % boot), the candles their wax (32 %). Everything else still has to reach the numbers above.
const HANDMADE := {"hair_color hair_puffs_hat": 0.87, "boots_color leg_left_barbarian": 0.38, "extra_color horns_candles": 0.31}
const MOVES := {"Idle": [0.4], "Walking_A": [0.1, 0.3, 0.5, 0.8], "Running_A": [0.05, 0.12, 0.25, 0.44], "Dodge_Forward": [0.05, 0.15, 0.3], "Sit_Floor_Idle": [0.3], "Jump_Idle": [0.2], "Lie_Idle": [0.3]}

var _tried := 0
var _failed := 0
var _loud := "--loud" in OS.get_cmdline_user_args()

func _ready() -> void:
	_colors()
	_old_saves()
	_boots()
	print("LOOKS %d checks, %d problems" % [_tried, _failed])
	get_tree().quit(1 if _failed else 0)

func _ok(fine: bool, what: String) -> void:
	_tried += 1
	if not fine:
		_failed += 1
		printerr("PROBLEM: " + what)

# --- Colours -----------------------------------------------------------------------------

func _toy(look: Dictionary, equip := {}) -> CharacterVisual:
	var visual := CharacterVisual.new()
	add_child(visual)
	visual.setup_hero({"look": Loadout.default_look().merged(look, true), "equip": equip, "class": "guard"})
	return visual

## The slots of a finished mesh, exactly as the graphics card gets them: {slot: surface}
static func painted(mesh: ArrayMesh) -> Dictionary:
	var a := mesh.surface_get_arrays(0)
	var out := {}
	for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX].slice(i, i + 3)
		if a[Mesh.ARRAY_CUSTOM1] is PackedByteArray and a[Mesh.ARRAY_CUSTOM1][t[0] * 4 + 3] > 127: continue      # the inside of a sleeve, see CraftBacks
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var slot: String = SLOTS[roundi(a[Mesh.ARRAY_COLOR][t[0]].a * 255.0)]
		out[slot] = out.get(slot, 0.0) + (v[t[1]] - v[t[0]]).cross(v[t[2]] - v[t[0]]).length() / 2.0
	return out

func _colors() -> void:
	var looks := GameData.looks()
	for color: String in looks.color_slots:
		_ok(DYES.has(color), "nothing says what %s paints" % color)
	# The baked number of every corner survives the 8 bits of a mesh.
	for part: String in LookParts.names():
		var baked: PackedColorArray = LookParts.part(part).c
		var kept: PackedColorArray = LookParts.join([part]).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		_ok(range(baked.size()).all(func(i): return roundi(kept[i].a * 255.0) == floori(baked[i].a * 255.0 + 0.2)), "%s loses its colour slots" % part)
	for color: String in DYES:
		var rule: Array = DYES[color]
		for kind: String in rule[1]:
			for part: String in LookParts.names():
				if part == "horns_earmuffs_band" or not part.begins_with(kind + "_") and part != kind:      # that band stays white
					continue
				var found := painted(LookParts.join([part]))
				var sum := 0.0
				for slot in found: sum += found[slot]
				_ok(found.get(rule[0], 0.0) / sum >= (HANDMADE.get(color + " " + part, rule[2]) if LookParts.is_new(part) else rule[2]), "%s reaches only %d%% of %s" % [color, 100.0 * found.get(rule[0], 0.0) / sum, part])
	# Picking a colour changes that dye, on the toy or on its key, and no other.
	var plain := _dyes(_toy({"face": "round_glasses"}))
	for color: String in looks.color_slots:
		var choice: Array = looks.colors[looks.color_slots[color]][3]
		var now := _dyes(_toy({"face": "round_glasses", color: choice[0]}))
		var slot := 1 if color == "skin" else SLOTS.find(DYES[color][0])
		for i in now:
			var mine: bool = i == slot + (100 if color == "key_color" else 0)
			_ok((now[i] != plain[i]) == mine, "%s and dye %d (%s)" % [color, i, SLOTS[i % 100 % SLOTS.size()]])
		if slot != 1 and color != "key_color":
			_ok(now[slot].is_equal_approx(Color(choice[2])), "%s has the wrong shade" % color)

## The toy's dyes, and from 100 on the key's.
func _dyes(visual: CharacterVisual) -> Dictionary:
	var out := {}
	for i in SLOTS.size():
		out[i] = visual._materials[0].get_shader_parameter("dyes")[i]
		out[100 + i] = visual.key.material_override.get_shader_parameter("dyes")[i]
	out[200] = visual._materials[0].get_shader_parameter("glass").a > 0.5
	_ok(out[200] == (visual._materials[0].get_shader_parameter("dyes")[12].a > 0.5), "glass is tinted when its frame is")
	out.erase(200)
	visual.free()
	return out

## Glasses, scarves and backpacks used to share the colour of the ears.
func _old_saves() -> void:
	var old := Loadout.default_look().merged({"extra_color": "moss"}, true)
	for slot in ["face_color", "neck_color", "back_color"]:
		old.erase(slot)
	var now := Loadout.look(old)
	_ok(["face_color", "neck_color", "back_color", "extra_color"].all(func(s): return now[s] == "moss"), "an old save keeps the colour of its scarf")
	now.neck_color = "own"
	_ok(Loadout.look(now).neck_color == "own", "a new save keeps each colour apart")

# --- Boots -------------------------------------------------------------------------------

## Where one part is in the pose of a skeleton: {v, n}
static func posed(part: String, skin: Skin, skeleton: Skeleton3D) -> Dictionary:
	var m: Dictionary = LookParts.part(part)
	var bones: Array[Transform3D] = []
	for i in skin.get_bind_count():
		bones.append(skeleton.get_bone_global_pose(skeleton.find_bone(skin.get_bind_name(i))) * skin.get_bind_pose(i))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for i in m.v.size():
		var spot := Vector3.ZERO
		var way := Vector3.ZERO
		for k in range(i * 4, i * 4 + 4):
			if m.w[k] > 0.0:
				spot += bones[m.b[k]] * m.v[i] * m.w[k]
				way += bones[m.b[k]].basis * m.n[i] * m.w[k]
		v.append(spot)
		n.append(way.normalized())
	return {"v": v, "n": n}

## How much of a boot's outside lies under the cloth of a leg, 0..1. A knee that folds up all the way
## always buries some of the boot's top edge; before the hems were tucked in it was up to a fifth.
static func covered(boot: String, cloth: Array, skin: Skin, skeleton: Skeleton3D, wider := 0.0) -> float:
	var faces := PackedVector3Array()
	for part: String in cloth:
		var m: Dictionary = LookParts.part(part)
		var at := posed(part, skin, skeleton)
		for i in range(0, m.i.size(), 3):
			if floori(m.c[m.i[i]].a * 255.0) == 4:
				for k in 3: faces.append(at.v[m.i[i + k]] + at.n[m.i[i + k]] * wider)
	var net := TriangleMesh.new()
	if not net.create_from_faces(faces):
		return 0.0
	var m: Dictionary = LookParts.part(boot)
	var at := posed(boot, skin, skeleton)
	var under := 0
	var all := 0
	for i in m.v.size():
		if floori(m.c[i].a * 255.0) == 5:
			if LookParts.is_new(boot) and m.v[i].y > 0.20:
				continue          # a handmade boot is a closed shape whose top is sewn into the trouser leg
			all += 1
			# Leaving the cloth from within means that this spot is inside the leg.
			var hit := net.intersect_segment(at.v[i] + at.n[i] * 0.004, at.v[i] + at.n[i] * 0.16)
			if hit.is_empty():
				continue
			var f: int = hit.face_index * 3
			if (faces[f + 2] - faces[f]).cross(faces[f + 1] - faces[f]).dot(at.n[i]) > 0.0:
				under += 1
	return float(under) / all

func _boots() -> void:
	var worst := {}
	var now := LookParts.crafted
	LookParts.crafted = false        # trousers of today's set hang low enough to prove that this check sees them
	var control := _toy({"legs": "mage"})
	control.anim.play("Idle")
	control.anim.seek(0.4, true)
	_ok(covered("leg_left_mage", ["leg_left_knight"], LookBody.skin(Loadout.default_look(), control._skeleton), control._skeleton, 0.06) > 0.08, "trousers over the boots are noticed")
	control.free()
	LookParts.crafted = now
	for legs: Array in GameData.looks().parts.legs:
		for shape: Array in GameData.looks().parts.shape:
			var visual := _toy({"legs": legs[0], "shape": shape[0]})
			var skin := LookBody.skin(Loadout.default_look().merged({"shape": shape[0]}, true), visual._skeleton)
			for move: String in MOVES:
				for at: float in MOVES[move]:
					visual.anim.play(move)
					visual.anim.seek(at, true)
					for side in ["left", "right"]:
						var boot := "leg_%s_%s" % [side, legs[0]]
						var hidden := covered(boot, [boot, "top_knight", "armor_felt_vest"], skin, visual._skeleton)
						var id := "%s %s %s" % [legs[0], shape[0], move]
						worst[id] = maxf(worst.get(id, 0.0), hidden)
			visual.free()
	for id in worst:
		_ok(worst[id] < (0.135 if "Walking" in id or "Dodge" in id else 0.09), "%s: the leg covers %.1f%% of the boot" % [id, worst[id] * 100.0])
		if _loud: print("%s: %.1f%% of the boot is under the leg" % [id, worst[id] * 100.0])
