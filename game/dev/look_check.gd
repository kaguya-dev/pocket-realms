extends Node
## Development only: builds a toy for every look option and every item at every rarity.
##   tools/run --headless res://dev/look_check.tscn -- --autopilot=none --port=25700

const PLAYS := ["Idle", "Running_A", "1H_Melee_Attack_Chop", "Dodge_Forward", "Lie_Idle", "Cheer"]

var _built := 0
var _failed := 0
var _used := {}
var _most := 0               ## triangles of the heaviest toy
var _heaviest := ""

func _ready() -> void:
	var looks: Dictionary = GameData.looks()
	for part: String in looks.parts:
		for option: Array in looks.parts[part]:
			_try("%s=%s" % [part, option[0]], {part: option[0]})
	for slot: String in looks.color_slots:
		for option: Array in looks.colors[looks.color_slots[slot]]:
			_try("%s=%s" % [slot, option[0]], {slot: option[0]})
	for hat: Array in looks.parts.hat:
		for hair: Array in looks.parts.hair:
			_try("hat %s, hair %s" % [hat[0], hair[0]], {"hat": hat[0], "hair": hair[0]})
		for horns: Array in looks.parts.horns:
			_try("hat %s, horns %s" % [hat[0], horns[0]], {"hat": hat[0], "horns": horns[0]})
	for hair: Array in looks.parts.hair:
		for back: Array in looks.parts.back:
			for hat in ["none", "crown", "beanie"]:
				_try("hair %s, back %s, hat %s" % [hair[0], back[0], hat], {"hair": hair[0], "back": back[0], "hat": hat})
	for eyes: Array in looks.parts.eyes:
		_ok(eyes[0] in LookLife.EYES, "nobody paints %s eyes" % eyes[0])
	for id: String in GameData.items():
		var slot: String = GameData.items()[id].slot
		for rarity in 4:
			var equip := {slot: {"id": id, "rarity": rarity, "level": 1, "affixes": [], "uid": ""}}
			_try("%s %d" % [id, rarity], {}, equip)
			if slot == "armor":
				for back: Array in looks.parts.back:
					_try("%s %d, back %s" % [id, rarity, back[0]], {"back": back[0], "cape": "mage", "neck": "scarf"}, equip)
			elif slot == "charm":
				for armor: String in LookPlan.CHARM_SPOT:
					_try("%s on %s" % [id, armor], {}, equip.merged({"armor": _item(armor, rarity) if armor else {}}))
			_ok(_parts({}, equip) == _parts({"hide": {"hat": true, "armor": true, "charm": true}}, equip) if slot == "weapon" else _parts({}, equip) != _parts({"hide": {"hat": true, "armor": true, "charm": true}}, equip), "hiding %s" % id)
	for size in 125:
		_try("body %d" % size, {"shape": looks.parts.shape[size % 5][0], "height": looks.parts.height[size / 5 % 5][0], "head_size": looks.parts.head_size[size / 25][0]})
	var spare: Array = LookParts.all().models.keys().filter(func(p): return not _used.has(p) and not p.begins_with("weapon_staff") )
	_ok(spare.is_empty(), "sculpted but never worn: %s" % [spare])
	_time()
	print("%d toys built, %d problems. Heaviest: %s, %d triangles" % [_built, _failed, _heaviest, _most])
	get_tree().quit(1 if _failed else 0)

func _ok(fine: bool, what: String) -> void:
	if not fine:
		_failed += 1
		printerr("PROBLEM: " + what)

func _item(id: String, rarity: int) -> Dictionary:
	return {"id": id, "rarity": rarity, "level": 1, "affixes": [], "uid": ""}

func _loadout(changes: Dictionary, equip: Dictionary) -> Dictionary:
	return {"look": Loadout.default_look().merged(changes, true), "equip": equip, "class": "guard"}

func _parts(changes: Dictionary, equip: Dictionary) -> Array:
	return LookPlan.new(_loadout(changes, equip)).parts

func _try(what: String, changes: Dictionary, equip := {}) -> void:
	var loadout := _loadout(changes, equip)
	var look: Dictionary = Loadout.look(loadout.look)
	_ok(look == loadout.look, "%s does not survive Loadout.look" % what)
	var plan := LookPlan.new(loadout)
	var wanted: Array = plan.parts + ["key_" + plan.key_shape] + (["spin_cap"] if plan.spins else [])
	if equip.has("weapon"):
		var held := LookPlan.weapon(equip.weapon)
		wanted += held.right + held.left
	for part: String in wanted:
		_used[part] = true
		_ok(LookParts.has(part), "%s needs %s, which was never sculpted" % [what, part])
	var visual := CharacterVisual.new()
	add_child(visual)
	visual.setup_hero(loadout)
	_built += 1
	_ok(visual.anim != null and visual.key != null, what + " has no animations or key")
	var triangles := 0
	var draws := 0
	for node: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		draws += node.mesh.get_surface_count() * 2
		for i in node.mesh.get_surface_count():
			triangles += _triangles(node.mesh.surface_get_arrays(i))
	_ok(triangles > 3000, what + " is nearly empty")
	_ok(draws <= 25, "%s takes %d draw calls" % [what, draws])
	if triangles > _most:
		_most = triangles
		_heaviest = what
	var play: String = PLAYS[_built % PLAYS.size()]
	visual.loop("Idle")
	visual.once(play, 0.5)
	visual.flash()
	visual.squash(0.5)
	for feeling in ["hurt", LookLife.FACES.keys()[_built % LookLife.FACES.size()]]:
		visual.feel(feeling)
		visual._process(0.016)
		visual.life.live(0.016)
	for habit: String in LookLife.HABITS:
		visual.life.start(habit)
		visual.life.live(0.016)
	visual.free()

## How long a toy takes to build, the first time and again.
func _time() -> void:
	for equip: Dictionary in [{}, {"armor": _item("button_mail", 3), "charm": _item("loaded_die", 3), "weapon": _item("letter_openers", 3)}]:
		LookParts._joined.clear()
		var spent := []
		for again in 2:
			var start := Time.get_ticks_usec()
			var visual := CharacterVisual.new()
			visual.setup_hero(_loadout({"hair": "curly", "hat": "none", "beard": "long"}, equip))
			spent.append("%.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
			visual.free()
		print("built in %s, again in %s" % spent)

func _triangles(arrays: Array) -> int:
	return (arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX]).size() / 3
