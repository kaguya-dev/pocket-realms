class_name ShopGoods
## Things as real toys on a shelf: gear from its sculpted parts, the rest made here.
## Every model stands on y = 0, about 1 high, and looks at +Z.

static func make(kind: String, id := "", rarity := 0) -> Node3D:
	var root := Node3D.new()
	match kind:
		"item": _gear(root, id, rarity)
		"consumable": _useful(root, id)
		"pocket": _pocket(root)
		"bundle": _bundle(root, {})
	return root

# --- Gear --------------------------------------------------------------------------------------------------

static func _gear(root: Node3D, id: String, rarity: int) -> void:
	var slot: String = GameData.items()[id].slot
	var parts: Array = []
	var dyes: PackedColorArray
	var item := {"id": id, "rarity": rarity}
	if slot == "weapon":
		var plan := LookPlan.weapon(item)
		dyes = plan.dyes
		parts = plan.right
		if parts.is_empty():      # a bow is held in the left hand alone
			parts = plan.left
		elif plan.left:
			_fit(root, plan.left, dyes, Vector3(0.2, 0, -0.06), Vector3(0, 0.3, 0.32), 1.0)
			_fit(root, parts, dyes, Vector3(-0.2, 0, 0.06), Vector3(0, -0.3, -0.32), 1.0)
			return
		_fit(root, parts, dyes, Vector3.ZERO, Vector3(0, 0.25, -0.3), 1.22)
		return
	dyes = LookPlan.palette()
	dyes[9] = LookPlan.TRIM[rarity]
	if slot == "armor":
		dyes[10] = Color(LookPlan.GEAR[id][rarity])
		parts.append("armor_" + id)
		for rank in range(1, rarity + 1):
			parts.append("armor_%s_%d" % [id, rank])
		if id == "ribbon_cloak":
			parts.append("armor_ribbon_cloak_bow")
		parts = parts.map(_without_hands)
		# On a little tailor's stand.
		ShopKit.put(root, ShopKit.rod(0.035, 0.035, 0.5), ShopKit.hard(Color("a8653a"), 0.012), Vector3(0, 0.25, 0))
		ShopKit.put(root, ShopKit.rod(0.2, 0.25, 0.06), ShopKit.hard(Color("a8653a"), 0.012), Vector3(0, 0.03, 0))
		_fit(root, parts, dyes, Vector3(0, 0.2, 0), Vector3.ZERO, 0.86)
		return
	if slot == "hat":
		# On a milliner's wooden head.
		dyes[6] = Color(LookPlan.GEAR[id][rarity])
		ShopKit.put(root, ShopKit.rod(0.05, 0.07, 0.3), ShopKit.hard(Color("a8653a"), 0.012), Vector3(0, 0.15, 0))
		ShopKit.put(root, ShopKit.rod(0.2, 0.25, 0.06), ShopKit.hard(Color("a8653a"), 0.012), Vector3(0, 0.03, 0))
		ShopKit.put(root, ShopKit.ball(0.2), ShopKit.hard(Color("d9964f"), 0.012), Vector3(0, 0.38, 0))
		_fit(root, ["hat_" + GameData.items()[id].wears], dyes, Vector3(0, 0.36, 0), Vector3(0.1, 0.25, 0), 0.62)
		return
	parts = ["charm_" + id]
	for rank in range(1, rarity + 1):
		parts.append("charm_%d" % rank)
	_fit(root, parts, dyes, Vector3.ZERO, Vector3(0, 0.25, 0), 0.78)

## A piece of clothing without its gloves, which would hang in the air on a tailor's stand.
static func _without_hands(part: String) -> String:
	var bare := "stand_%s%s" % ["new_" if LookParts.crafted else "", part]
	if LookParts.has(bare) or not LookParts.has(part):
		return bare
	var arms := []
	for i in LookParts.rig_bones().size():
		var bone: String = LookParts.rig_bones()[i]
		if "wrist" in bone or "hand" in bone:
			arms.append(i)
	var piece: Dictionary = LookParts.part(part).duplicate()
	@warning_ignore("integer_division")
	var each: int = piece.b.size() / piece.v.size()
	var on_arm := func(v: int) -> bool:
		var weight := 0.0
		for k in each:
			if piece.b[v * each + k] in arms:
				weight += piece.w[v * each + k]
		return weight > 0.5
	for level: String in ["i", "i1", "i2"]:
		var kept := PackedInt32Array()
		for t in range(0, piece[level].size(), 3):
			if not on_arm.call(piece[level][t]):
				kept.append_array(piece[level].slice(t, t + 3))
		piece[level] = kept
	if LookParts.crafted: CraftBacks.both(piece)       # without the hand one looks into the sleeve
	LookParts.keep(bare, piece)
	return bare

## Joins the parts, turns them, and puts them on the ground at `at`, `tall` high at most.
static func _fit(root: Node3D, parts: Array, dyes: PackedColorArray, at: Vector3, turn: Vector3, tall: float) -> void:
	var known := parts.filter(LookParts.has)
	var mesh := LookParts.mesh(known, {}, false)
	var basis := Basis.from_euler(turn)
	var box := Transform3D(basis, Vector3.ZERO) * mesh.get_aabb()
	var zoom := tall / maxf(box.size.y, box.size.x * 0.95)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Toy.look(dyes, 0.0, 0.02 / zoom)
	node.basis = basis.scaled(Vector3.ONE * zoom)
	node.position = at - Vector3(box.get_center().x, box.position.y, box.get_center().z) * zoom
	root.add_child(node)

# --- Useful things -------------------------------------------------------------------------------------------

static func _useful(root: Node3D, id: String) -> void:
	match id:
		"oil_can": _oil_can(root)
		"firecracker": _firecracker(root)
		"candy": _candy(root)
		"spare_key": _spare_key(root)

static func _oil_can(root: Node3D) -> void:
	var tin := ShopKit.hard(Color("ef6a50"))
	var brass := ShopKit.hard(Color("f0b93c"), 0.016)
	ShopKit.put(root, ShopKit.rod(0.34, 0.37, 0.36), tin, Vector3(-0.06, 0.2, 0))
	ShopKit.put(root, ShopKit.ring(0.355, 0.03), brass, Vector3(-0.06, 0.05, 0))
	ShopKit.put(root, ShopKit.rod(0.1, 0.33, 0.26), tin, Vector3(-0.06, 0.5, 0))
	ShopKit.put(root, ShopKit.rod(0.11, 0.11, 0.09), brass, Vector3(-0.06, 0.66, 0))
	ShopKit.put(root, ShopKit.rod(0.022, 0.05, 0.55), brass, Vector3(0.15, 0.83, 0), Vector3(0, 0, -0.85))
	ShopKit.put(root, ShopKit.ring(0.19, 0.035), tin, Vector3(-0.46, 0.33, 0), Vector3(PI / 2.0, 0, 0), Vector3(0.8, 1.0, 1.15))
	ShopKit.put(root, ShopKit.ball(0.065), ShopKit.hard(Color("5b4030"), 0.012), Vector3(0.40, 0.92, 0), Vector3.ZERO, Vector3(0.8, 1.2, 0.8))
	var label := ShopKit.put(root, ShopKit.rod(0.366, 0.378, 0.17), ShopKit.hard(Color("fff0cf"), 0.0), Vector3(-0.06, 0.21, 0))
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ShopKit.put(root, ShopKit.ball(0.06), ShopKit.hard(Color("e0503c"), 0.0), Vector3(-0.06, 0.2, 0.37), Vector3.ZERO, Vector3(1, 1.15, 0.25))

static func _firecracker(root: Node3D) -> void:
	for i in 3:
		var at: Vector3 = [Vector3(-0.2, 0, 0.02), Vector3(0.2, 0, 0.02), Vector3(0, 0, -0.16)][i]
		var color: Color = [Color("e84f45"), Color("ffc53d"), Color("4fae8b")][i]
		var tall: float = [0.62, 0.56, 0.78][i]
		ShopKit.put(root, ShopKit.rod(0.165, 0.165, tall), ShopKit.hard(color), at + Vector3(0, tall / 2.0, 0))
		for y: float in [0.09, tall - 0.09]:
			ShopKit.put(root, ShopKit.rod(0.17, 0.17, 0.06), ShopKit.hard(Color("fff3d9"), 0.0), at + Vector3(0, y, 0))
		var from := at + Vector3(0, tall, 0)
		for k in 3:
			ShopKit.put(root, ShopKit.pill(0.018, 0.11), ShopKit.hard(Color("8a6a50"), 0.008), from + Vector3(0.02 + k * k * 0.018, 0.04 + k * 0.07, 0), Vector3(0, 0, -0.15 - k * 0.3))
	ShopKit.put(root, ShopKit.ring(0.33, 0.028), ShopKit.felt(Color("7a5aa8"), 0.01), Vector3(0, 0.3, -0.02), Vector3.ZERO, Vector3(1.1, 1.6, 0.86))

static func _candy(root: Node3D) -> void:
	var green := ShopKit.hard(Color("8fdc55"))
	ShopKit.put(root, ShopKit.ball(0.32), green, Vector3(0, 0.36, 0), Vector3(0, 0, 0.2), Vector3(1.06, 0.98, 0.98))
	for i in 3:
		ShopKit.put(root, ShopKit.ring(0.30 - absf(i - 1) * 0.045, 0.036), ShopKit.hard(Color("fff6d8"), 0.0), Vector3((i - 1) * 0.17, 0.36 + (i - 1) * 0.034, 0), Vector3(0, 0, PI / 2.0 + 0.2))
	for side: float in [-1.0, 1.0]:
		var wrap := ShopKit.put(root, ShopKit.rod(0.2, 0.03, 0.24), green, Vector3(side * 0.44, 0.36 + side * 0.09, 0), Vector3(0, 0, -side * PI / 2.0 + 0.2), Vector3(1.0, 1.0, 0.45))
		ShopKit.put(wrap, ShopKit.rod(0.13, 0.02, 0.05), ShopKit.hard(Color("fff6d8"), 0.0), Vector3(0, 0.115, 0))

static func _spare_key(root: Node3D) -> void:
	ShopKit.put(root, ShopKit.box(Vector3(0.62, 0.16, 0.36)), ShopKit.felt(Color("3f68b0")), Vector3(0, 0.08, 0))
	var blue := ShopKit.hard(Color("55b5f5"))
	ShopKit.put(root, ShopKit.rod(0.06, 0.06, 0.5), blue, Vector3(0, 0.38, 0))
	ShopKit.put(root, ShopKit.rod(0.09, 0.09, 0.06), blue, Vector3(0, 0.56, 0))
	for side: float in [-1.0, 1.0]:
		ShopKit.put(root, ShopKit.ring(0.155, 0.055), blue, Vector3(side * 0.18, 0.78, 0), Vector3(PI / 2.0, 0, 0))

## Felt, a flap with a big button, and room for more.
static func _pocket(root: Node3D) -> void:
	var cloth := ShopKit.felt(Color("c65f7c"))
	ShopKit.put(root, ShopKit.ball(0.45), cloth, Vector3(0, 0.38, 0), Vector3.ZERO, Vector3(0.98, 0.84, 0.42))
	ShopKit.put(root, ShopKit.ball(0.45), ShopKit.felt(Color("a94867")), Vector3(0, 0.62, 0.03), Vector3(-0.08, 0, 0), Vector3(1.04, 0.42, 0.5))
	ShopKit.put(root, ShopKit.rod(0.09, 0.09, 0.04), ShopKit.hard(Color("ffd873"), 0.012), Vector3(0, 0.52, 0.25), Vector3(PI / 2.0, 0, 0))
	for i in 9:
		var a := lerpf(-1.25, 1.25, i / 8.0)
		ShopKit.stitches(root, [Vector3(sin(a - 0.07) * 0.37, 0.38 - cos(a - 0.07) * 0.31, 0.115), Vector3(sin(a + 0.07) * 0.37, 0.38 - cos(a + 0.07) * 0.31, 0.115)], Color("ffd9c0"), 0.055)

static func bundle(goods: Dictionary) -> Node3D:
	var root := Node3D.new()
	_bundle(root, goods)
	return root

## A paper bag with things looking out of it.
static func _bundle(root: Node3D, goods: Dictionary) -> void:
	var ids: Array = goods.keys()
	for i in ids.size():
		var thing := make("consumable", ids[i])
		thing.scale = Vector3.ONE * 0.52
		thing.position = Vector3((i - (ids.size() - 1) / 2.0) * 0.3, 0.42 + 0.06 * (i % 2), -0.04)
		thing.rotation = Vector3(0, 0.3 - i * 0.3, 0.16 - i * 0.16)
		root.add_child(thing)
	ShopKit.put(root, ShopKit.box(Vector3(0.8, 0.56, 0.42)), ShopKit.hard(Color("d9b078")), Vector3(0, 0.28, 0))
	ShopKit.put(root, ShopKit.box(Vector3(0.84, 0.09, 0.46)), ShopKit.hard(Color("ecc994"), 0.016), Vector3(0, 0.55, 0))
	ShopKit.put(root, ShopKit.box(Vector3(0.12, 0.56, 0.44)), ShopKit.felt(Color("d9534a"), 0.0), Vector3(0, 0.28, 0))
	for side: float in [-1.0, 1.0]:
		ShopKit.put(root, ShopKit.ring(0.09, 0.03), ShopKit.felt(Color("d9534a"), 0.01), Vector3(side * 0.1, 0.36, 0.24), Vector3(PI / 2.0, 0, side * 0.5), Vector3(1.2, 1, 0.8))

# --- The crate -------------------------------------------------------------------------------------------------

## Planks as separate pieces, so it can burst: the children are what flies.
static func crate(golden := false) -> Node3D:
	var root := Node3D.new()
	var wood := Color("f0b93c") if golden else Color("c98545")
	var light := Color("ffdc7a") if golden else Color("e8b06c")
	ShopKit.put(root, ShopKit.box(Vector3(0.86, 0.86, 0.86)), ShopKit.hard(Color("7a4a2c"), 0.0), Vector3(0, 0.5, 0))
	for face in 4:
		var side := Node3D.new()
		side.rotation.y = face * PI / 2.0
		side.position = Vector3(0, 0.5, 0) + Vector3(0, 0, 0.45).rotated(Vector3.UP, face * PI / 2.0)
		root.add_child(side)
		for i in 3:
			ShopKit.put(side, ShopKit.box(Vector3(0.92, 0.28, 0.06)), ShopKit.hard(wood.darkened(0.06 * (i % 2)), 0.014), Vector3(0, (i - 1) * 0.3, 0))
		for x: float in [-0.42, 0.42]:
			ShopKit.put(side, ShopKit.box(Vector3(0.14, 0.98, 0.07)), ShopKit.hard(light, 0.014), Vector3(x, 0, 0.045))
			for y: float in [-0.36, 0.36]:
				ShopKit.put(side, ShopKit.ball(0.025), ShopKit.hard(UiKit.INK, 0.0), Vector3(x, y, 0.09))
		if face == 0:
			var mark := Label3D.new()
			mark.text = "?"
			mark.font = UiKit.title_font()
			mark.font_size = 150
			mark.outline_size = 40
			mark.modulate = UiKit.CREAM if golden else UiKit.GOLD
			mark.outline_modulate = UiKit.INK
			mark.pixel_size = 0.0046
			mark.position.z = 0.1
			side.add_child(mark)
	var lid := Node3D.new()
	lid.position = Vector3(0, 1.0, 0)
	root.add_child(lid)
	for i in 3:
		ShopKit.put(lid, ShopKit.box(Vector3(1.0, 0.07, 0.31)), ShopKit.hard(light if i % 2 else wood, 0.014), Vector3(0, 0, (i - 1) * 0.33))
	return root
