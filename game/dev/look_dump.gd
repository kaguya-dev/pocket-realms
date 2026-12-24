extends Node
## Development only: writes posed toys as plain triangles, for tools/looks/posed.py to draw. Needs no graphics card,
## so clothes can be judged while somebody else is using it.
##   tools/run --headless res://dev/look_dump.tscn -- --autopilot=none --port=N --cases=/abs/cases.json --out=/abs/file.bin
## A case with {"pet": "beetle", "at": 0.4, "pace": 0, "sleepy": 0} is a pet; {"scene": "res://....gd", "args": []} anything else built in code.
## {"lobby": "bench" or "trophies", "party": 3} is the workshop seen through its own camera: draw with --low=-0.476 --high=0.476 --pitch=0 --yaw=0.
## A case: {"name", "look": {}, "equip": {slot: [id, rarity]}, "pose": "Idle", "at": 0.4}, or with "emote": "cry" that emote after so many seconds

func _ready() -> void:
	await get_tree().process_frame
	var args := {}
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var out := FileAccess.open(args["--out"], FileAccess.WRITE)
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(args["--cases"])):
		_write(out, row)
	out.close()
	get_tree().quit()

## Something that isn't a toy on the skeleton: its meshes with colours in their corners.
func _write_thing(out: FileAccess, row: Dictionary) -> void:
	var thing: Node3D
	if row.has("pet"):
		thing = PetLook.new(row.pet)
		thing.pace = row.get("pace", 0.0)
		thing.sleepy = row.get("sleepy", 0.0)
	elif row.has("trophy"):
		var began := Time.get_ticks_msec()
		thing = TrophyFigure.node(row.trophy, row.get("gold", false))
		print("%s: %d ms, %d corners" % [row.trophy, Time.get_ticks_msec() - began, thing.mesh.surface_get_array_len(0)])
	else:
		thing = load(row.scene).new.callv(row.get("args", []))
	add_child(thing)
	if row.has("pet"):
		thing._time = row.get("at", 0.4)
		thing.animate(0.001)
	_store(out, row, _plain_pieces(thing), [])
	thing.free()

func _write_lobby(out: FileAccess, row: Dictionary) -> void:
	Profile.account.medals = row.get("medals", {})
	get_window().size = Vector2i(1280, 720)
	var stage := LobbyStage.new()
	add_child(stage)
	var party := {}
	for i in int(row.get("party", 3)):
		party[i + 1] = {"name": "", "slot": i, "ready": false, "loadout": Loadout.clean({"class": GameData.classes().keys()[i], "look": {"pet": PetLook.KINDS.keys()[i]}})}
	stage.show_party(party, 1)
	for place in stage.trophies._todo:
		stage.trophies._put(place)
	if row.lobby == "trophies":
		stage.look_at_trophies(true, 0.76)
		stage.trophies.look_at_place(0)
	stage.cam.jump()
	var pieces := _plain_pieces(stage)
	for slot in party.size():
		var toy := stage.toy(slot)
		toy.anim.seek(0.4, true)
		for node: MeshInstance3D in toy.find_children("*", "MeshInstance3D", true, false):
			if node.mesh is ArrayMesh and node.material_override is ShaderMaterial and node.material_override.get_shader_parameter("dyes") != null:
				var piece := posed(node, toy)
				piece.v = toy.global_transform * (piece.v as PackedVector3Array)
				piece.n = Transform3D(toy.global_basis.orthonormalized(), Vector3.ZERO) * (piece.n as PackedVector3Array)
				pieces.append(piece)
	var see := stage.cam.global_transform.affine_inverse()
	for piece: Dictionary in pieces:
		var v: PackedVector3Array = see * (piece.v as PackedVector3Array)
		var index := PackedInt32Array()
		for i in range(0, piece.i.size(), 3):
			if v[piece.i[i]].z < -0.3 and v[piece.i[i + 1]].z < -0.3 and v[piece.i[i + 2]].z < -0.3:
				index.append_array((piece.i as PackedInt32Array).slice(i, i + 3))
		for i in v.size():
			var far := maxf(-v[i].z, 0.3)
			v[i] = Vector3(v[i].x / far, v[i].y / far, 1.0 / far)
		piece.v = v
		piece.n = Transform3D(see.basis, Vector3.ZERO) * (piece.n as PackedVector3Array)
		piece.i = index
	_store(out, row, pieces, [])
	stage.free()

func _plain_pieces(thing: Node3D) -> Array:
	var pieces := []
	for node: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
		var paint := node.material_override as ShaderMaterial
		if not node.is_visible_in_tree() or node.skin or paint and (paint.shader == Toy.OUTLINE or paint.shader.resource_path.ends_with("glass.gdshader") or paint.get_shader_parameter("dyes") != null):
			continue
		for i in node.mesh.get_surface_count():
			var mat := (paint if paint else node.get_surface_override_material(i) if node.get_surface_override_material(i) else node.mesh.surface_get_material(i)) as ShaderMaterial
			var a := node.mesh.surface_get_arrays(i)
			var to := thing.global_transform.affine_inverse() * node.global_transform
			var many: int = a[Mesh.ARRAY_VERTEX].size()
			var c := PackedColorArray()
			c.resize(many)
			var tint: Variant = mat.get_shader_parameter("tint") if mat else null
			c.fill(tint if tint is Color else Color.WHITE)
			if mat == null or mat.get_shader_parameter("vertex_tint") == true:
				if a[Mesh.ARRAY_COLOR] != null:
					c = a[Mesh.ARRAY_COLOR]
			var s := PackedVector2Array()
			s.resize(many)
			s.fill(Vector2(1, 0))
			var l := PackedVector2Array()
			l.resize(many)
			var index: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(many))
			pieces.append({"v": to * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array), "n": Transform3D(to.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array), "c": c, "s": s, "l": l, "r": a[Mesh.ARRAY_VERTEX], "i": index})
	return pieces

func _store(out: FileAccess, row: Dictionary, pieces: Array, face: Array) -> void:
	out.store_line(JSON.stringify({"name": row.name, "pieces": pieces.map(func(p): return [p.v.size(), p.i.size()]), "face": face}))
	for p: Dictionary in pieces:
		for key in ["v", "n", "c", "s", "l", "r", "i"]:
			out.store_buffer(p[key].to_byte_array())

func _write(out: FileAccess, row: Dictionary) -> void:
	if row.has("pet") or row.has("scene") or row.has("trophy"):
		_write_thing(out, row)
		return
	if row.has("lobby"):
		_write_lobby(out, row)
		return
	var equip := {}
	for slot: String in row.get("equip", {}):
		equip[slot] = {"id": row.equip[slot][0], "rarity": int(row.equip[slot][1]), "level": 1, "affixes": [], "uid": ""}
	var visual := CharacterVisual.new()
	add_child(visual)
	visual.setup_hero({"look": Loadout.default_look().merged(row.get("look", {}), true), "equip": equip, "class": "guard"})
	visual.anim.play(row.get("pose", "Idle"))
	visual.anim.seek(row.get("at", 0.4), true)
	visual.anim.pause()
	if row.has("emote"):
		show_emote(visual, row.emote, row.at)
	var pieces := []
	for node: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if node.mesh is ArrayMesh and node.material_override is ShaderMaterial:
			pieces.append(posed(node, visual))
	_store(out, row, pieces, _face(visual))
	visual.free()

## Plays an emote up to a moment, without a screen.
static func show_emote(visual: CharacterVisual, id: String, until: float) -> void:
	visual.set_process(false)
	visual.space(true)
	visual.show_emote(id)
	var time := 0.0
	while time < until and visual.emote.step(visual, 1.0 / 30.0):
		time += 1.0 / 30.0
		visual._skeleton.reset_bone_poses()
		visual.anim.play(Emotes.KINDS[id][5])
		visual.anim.seek(fmod(time, visual.anim.current_animation_length), true)
		visual.emote.pose(visual.life)
	visual._body.position.y = visual.emote.lift
	visual._body.rotation = Vector3(0, visual.emote.turn.y, visual.emote.turn.z)

## What the shader would paint: the numbers of LookLife.FACES, then the kind of eyes, stubble, gaze and the hair's colour.
func _face(visual: CharacterVisual) -> Array:
	var paint: ShaderMaterial = visual.life._paint
	var hair: Color = paint.get_shader_parameter("dyes")[2]
	var glass: Color = paint.get_shader_parameter("glass")
	var out := Array(visual.life._now)
	out[16] = maxf(out[16], visual.life._lid)
	out[17] = maxf(out[17], visual.life._lid)
	out[19] += visual.life._slant
	return out.slice(0, 22) + [paint.get_shader_parameter("eye_kind"), paint.get_shader_parameter("stubble"), visual.life._eyes.x, visual.life._eyes.y, hair.r, hair.g, hair.b, glass.r, glass.g, glass.b, glass.a]

## A mesh as it looks right now, in the space of the whole toy, with its dyes worked in.
static func posed(node: MeshInstance3D, visual: CharacterVisual) -> Dictionary:
	var a := node.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var s: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	if node.skin:
		var skeleton: Skeleton3D = node.get_node(node.skeleton)
		var bones: Array[Transform3D] = []
		for i in node.skin.get_bind_count():
			bones.append(skeleton.get_bone_global_pose(skeleton.find_bone(node.skin.get_bind_name(i))) * node.skin.get_bind_pose(i))
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		for i in v.size():
			var spot := Vector3.ZERO
			var way := Vector3.ZERO
			for k in range(i * 4, i * 4 + 4):
				if w[k] > 0.0:
					spot += bones[b[k]] * v[i] * w[k]
					way += bones[b[k]].basis * n[i] * w[k]
			v[i] = spot
			n[i] = way.normalized()
	var to := place(node, visual)
	v = to * v
	n = Transform3D(to.basis.orthonormalized(), Vector3.ZERO) * n
	var dyes: PackedColorArray = node.material_override.get_shader_parameter("dyes")
	for i in c.size():
		var slot := roundi(c[i].a * 255.0)
		var dye := dyes[1 if slot == 11 else slot]
		if dye.a > 0.5:
			c[i] = Color(dye.r * s[i].x, dye.g * s[i].x, dye.b * s[i].x, c[i].a)
	return {"v": v, "n": n, "c": c, "s": s, "l": a[Mesh.ARRAY_TEX_UV2], "r": a[Mesh.ARRAY_CUSTOM0], "i": a[Mesh.ARRAY_INDEX]}

## Where a node sits inside the toy. Bone attachments are asked directly: without a frame they lag behind.
static func place(node: Node3D, visual: Node3D) -> Transform3D:
	var to := Transform3D()
	var at: Node = node
	while at != visual:
		if at is BoneAttachment3D:
			var skeleton: Skeleton3D = at.get_parent()
			to = skeleton.get_bone_global_pose(skeleton.find_bone(at.bone_name)) * to
		elif at is Node3D:
			to = at.transform * to
		at = at.get_parent()
	return to
