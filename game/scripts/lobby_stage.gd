class_name LobbyStage
extends Node3D
## The toymaker's workbench where the party stands between missions.

signal came(slot: int)         ## somebody new stands on the bench

const GAP := 2.9
const STAND := 0.62            ## height of a stand
const PET_SPOT := Vector3(0.74, STAND, 0.52)
const PARTY_WIDTH := 12.1      ## stands and name plates of four friends
const WIDE_GAP := 2.4          ## with more than four they stand closer
const WIDE_WIDTH := 15.4
const EMPTY := Color("b08a62") ## a place nobody stands on keeps quiet

const CABINET := Vector3(4.12, 2.47, -7.15)
const CABINET_WIDTH := 4.95    ## it shrinks when there are more worlds than fit

var trophies := TrophyShelf.new()
var day: LobbyDay
var life := LobbyLife.new(self)
var cam := LobbyCamera.new()
var _toys := {}           ## slot -> {visual, key: what it was built from}
var _stands: Array[Node3D] = []
var _ghosts: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []     ## the painted ring of every stand
var _lent := false        ## the toys are out on the map (WorldMap)
var _gazing := false      ## in front of the trophies
var _globe := Node3D.new()
var _little := WorldGlobe.new(0.115)
var _swirl: CPUParticles3D
var _wanted := ""         ## the world in the globe, or on its way there
var _me := 0
var _wide := false        ## six stands instead of four
var _close := false
var _turn := 0.0          ## extra turn of your own toy, from dragging
var _facing := 0.0
var _look_back := false
var _free := 0.67
var _part := "whole"      ## which part of it the camera leans towards
var _between := Vector2.ZERO      ## or it stands between two heights of the screen, see view_between()
var _alone := false       ## your toy without its pet, see dress()
var _trying := {}         ## an item from the bag shown on your toy before you equip it
var _trying_look := {}    ## the same for a part of its look: {part: choice}

func _ready() -> void:
	add_child(life)
	_build_room()
	_build_bench()
	_build_globe()
	for slot in Net.MAX_PLAYERS:
		_build_stand(slot)
	add_child(cam)
	view(false, _free)
	cam.now.height = 13.0       # drifts in when the lobby opens

func spot(slot: int) -> Vector3:
	if _wide:
		return Vector3((slot - 2.5) * WIDE_GAP, 0, 0.6 if slot % 2 else 0.0)
	return Vector3((slot - 1.5) * GAP, 0, 0.55 if slot in [1, 2] else 0.0)

# --- Characters ----------------------------------------------------------------------

## Four stands, or all six once the fourth friend is here.
func has_stand(slot: int) -> bool: return _wide or slot < 4

func is_wide() -> bool: return _wide

func _make_room(wide: bool) -> void:
	if wide == _wide:
		return
	_wide = wide
	for slot in _stands.size():
		_stands[slot].visible = has_stand(slot)
		_stands[slot].create_tween().tween_property(_stands[slot], "position", spot(slot), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	view(_close, _free)

func show_party(players: Dictionary, my_id: int) -> void:
	_make_room(players.size() >= 4 or players.values().any(func(p): return p.slot >= 4))
	var seen := []
	for id in players:
		var p: Dictionary = players[id]
		seen.append(p.slot)
		if id == my_id:
			_me = p.slot
		_show_toy(p.slot, _my_loadout() if id == my_id else p.loadout)
	for slot: int in _toys.keys():
		if not slot in seen:
			Fx.dust(self, _toys[slot].visual.global_position)
			_toys[slot].visual.queue_free()
			if _toys[slot].pet:
				_toys[slot].pet.queue_free()
			_toys.erase(slot)
	for slot in Net.MAX_PLAYERS:
		_ghosts[slot].visible = not slot in seen
		_rings[slot].material_override = Toy.solid(GameData.SLOT_COLORS[slot] if slot in seen else EMPTY.lerp(GameData.SLOT_COLORS[slot], 0.18))

func _my_loadout() -> Dictionary:
	var mine := Loadout.clean(Profile.loadout())
	if not _trying.is_empty():
		var slot := LobbyItems.slot_of(_trying)
		mine.equip[slot] = _trying
		mine.look.hide[slot] = false
	for part in _trying_look:
		mine.look[part] = _trying_look[part]
		if part == "hat":
			mine.look.hide.hat = true      # or the one from your gear would cover it
	return mine

## Dresses your toy in a look that isn't yours yet. {} ends it.
func try_look(changes: Dictionary) -> void:
	if changes != _trying_look:
		_trying_look = changes
		if _toys.has(_me):
			_show_toy(_me, _my_loadout())

## Dresses your toy in something from the bag, just to look. {} ends it.
func try_on(item: Dictionary) -> void:
	_trying = item
	if _toys.has(_me):
		_show_toy(_me, _my_loadout())

## The toy on a stand, or null.
func toy(slot: int) -> CharacterVisual: return _toys[slot].visual if _toys.has(slot) else null

func is_trying() -> bool: return not _trying.is_empty()

static func toy_key(loadout: Dictionary) -> String:
	var worn := []
	for slot in Profile.SLOTS:
		worn.append([loadout.equip[slot].get("id"), loadout.equip[slot].get("rarity")])
	return str(loadout["class"], loadout.look, worn, loadout.get("golden", false))

func _show_toy(slot: int, loadout: Dictionary) -> void:
	var key := toy_key(loadout)
	var old: Dictionary = _toys.get(slot, {})
	if not old.is_empty():
		if old.key == key:
			return
		old.visual.queue_free()
	var visual := CharacterVisual.new()
	_stands[slot].add_child(visual)
	visual.position.y = STAND
	visual.setup_hero(loadout)
	visual.life.watch_pointer = true
	visual.loop("Idle")
	visual.rotation.y = old.visual.rotation.y if old else cam.facing(spot(slot))
	_toys[slot] = {"visual": visual, "key": key, "pet": _show_pet(slot, visual, loadout, old)}
	if slot == _me:
		_aim()
	hop(slot, old.is_empty())
	if old.is_empty():
		came.emit(slot)

## Its pet sits at its feet and only comes in anew when it is another one.
func _show_pet(slot: int, visual: CharacterVisual, loadout: Dictionary, old: Dictionary) -> Pet:
	var before: Pet = old.get("pet")
	if before and before.look.kind == loadout.look.get("pet", "none"):
		before._toy = visual
		return before
	if before:
		before.queue_free()
	var pet := Pet.of(loadout)
	if pet:
		pet.sit(visual, PET_SPOT, _stands[slot])
	return pet

## The pet of the toy on a stand, or null.
func pet(slot: int) -> Pet: return _toys[slot].pet if _toys.has(slot) else null

func hop(slot: int, cheer := false) -> void:
	if not _toys.has(slot):
		return
	var visual: CharacterVisual = _toys[slot].visual
	visual.once("Cheer" if cheer else "Jump_Full_Short", 1.1 if cheer else 0.55)
	visual.squash(-1.1)
	Fx.dust(self, _stands[slot].global_position + Vector3.UP * 0.6, Color("fff0d2"), 7, 0.24)

func cheer(slot: int) -> void: hop(slot, true)

func turn(by: float) -> void: _turn += by

## Shows the back of your toy, where the cape and key are.
func look_back(on: bool) -> void:
	_look_back = on
	_turn = 0.0

func looks_back() -> bool: return _look_back

# --- Out on the map ------------------------------------------------------------------

## While the toys are away nothing here moves them, and the little world is free for its place on the map.
func lend(on: bool) -> void:
	_lent = on
	_little.show_now(_wanted)
	_little.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if not on:
		view(_close, _free)

## A toy and its pet come back to their stand.
func take_back(slot: int) -> void:
	var visual: CharacterVisual = _toys[slot].visual
	visual.reparent(_stands[slot], false)
	visual.position = Vector3(0, STAND, 0)
	visual.rotation = Vector3(0, cam.facing(spot(slot)), 0)
	var its: Pet = _toys[slot].pet
	if its:
		its.reparent(_stands[slot], false)
		its.transform = Transform3D(Basis.IDENTITY, PET_SPOT)
		its.look.pace = 0.0

# --- Camera --------------------------------------------------------------------------

## free: the share of the screen, from the left, that panels leave open.
func view(close: bool, free: float) -> void:
	_alone = false
	_turn = 0.0
	_look_back = false
	_free = free
	_close = close
	if _gazing or _lent:
		return
	_part = "whole"
	_between = Vector2.ZERO
	if close:
		_aim()
	else:
		cam.view({"focus": Vector3(0, 2.15, 0), "height": (WIDE_WIDTH if _wide else PARTY_WIDTH) / (free * cam.aspect()), "free": free, "lift": 2.6})

## Points the camera at your toy again: as tall as it is now, with every hat and whatever it carries.
func _aim() -> void:
	if _gazing or _lent or not _close:
		return
	var feet := spot(_me) + Vector3.UP * STAND
	var top: float = _toys[_me].visual.top() if _toys.has(_me) else 2.6
	if _between != Vector2.ZERO:
		var tall := maxf(top + 0.45, 2.95) / maxf(_between.y - _between.x, 0.2)
		cam.view({"focus": feet + Vector3.UP * (maxf(top + 0.1, 2.65) / 2.0 - 0.12 + ((_between.x + _between.y) / 2.0 - 0.5) * tall), "height": tall, "lift": 0.15 * tall, "free": 1.0})
	else:
		cam.view(LobbyCamera.on_part(feet, maxf(top, 2.5), _part, _free, Vector2(0.125, 0.05 if _alone or _part == "pet" else 0.16), cam.aspect()))

## Leans towards the part of your toy that is being changed. The pet waits outside, unless it is the one.
func dress(part: String) -> void:
	if _gazing or not _toys.has(_me):
		return
	_alone = part != "pet"
	_part = part
	_aim()

## Your toy alone in the middle, between two heights of the screen (0 is the top, 1 the bottom).
func view_between(top: float, bottom: float) -> void:
	_between = Vector2(top, bottom)
	_aim()

func _process(delta: float) -> void:
	if _lent:
		return
	_little.rotation.y += delta * 0.12
	if _toys.has(_me) and _toys[_me].pet:
		_toys[_me].pet.visible = not _alone
	for slot: int in _toys:
		var visual: CharacterVisual = _toys[slot].visual
		var goal := cam.facing(spot(slot))
		if slot == _me:
			goal += _turn + (PI * 0.86 if _look_back else 0.0)
		visual.rotation.y = lerp_angle(visual.rotation.y, goal, 1.0 - exp(-9.0 * delta))

## Where a name plate belongs on screen, just under a stand.
func plate_point(slot: int) -> Vector2:
	return cam.unproject_position(_stands[slot].global_position + Vector3(0, 0.0, 1.2))

# --- The trophies --------------------------------------------------------------------

## Goes up to the cabinet, or back. open: the share of the height, from the top, that nothing covers.
func look_at_trophies(on: bool, open := 1.0) -> void:
	_gazing = on
	if not on:
		view(_close, _free)
		return
	var whole := TrophyShelf.size() * trophies.scale.x
	var tall := maxf((whole.y + 0.35) / open, (whole.x + 1.0) / cam.aspect())
	cam.view({"focus": CABINET + Vector3.UP * (whole.y / 2.0 + (open / 2.0 - 0.5) * tall), "height": tall, "lift": 0.08 * tall, "free": 1.0})

func _box_on_screen(low: Vector3, high: Vector3) -> Rect2:
	return Rect2(cam.unproject_position(low), Vector2.ZERO).expand(cam.unproject_position(high))

## Where one place of the cabinet is on the screen.
func trophy_rect(index: int) -> Rect2:
	var spot: Vector3 = trophies.places[index].spot
	var half := TrophyShelf.CELL * 0.48
	return _box_on_screen(trophies.to_global(spot + Vector3(-half.x, -0.08, 0.3)), trophies.to_global(spot + Vector3(half.x, half.y * 2.0 - 0.1, 0.3)))

## Where the whole cabinet is.
func cabinet_rect() -> Rect2:
	var all := TrophyShelf.size()
	return _box_on_screen(trophies.to_global(Vector3(-all.x / 2.0, 0, 0.3)), trophies.to_global(Vector3(all.x / 2.0, all.y, 0.3)))

# --- The room ------------------------------------------------------------------------

func _build_room() -> void:
	var light := Realm.new()
	add_child(light)
	light.add_atmosphere(false)
	# A desk lamp near the camera, so faces under big hats stay friendly.
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-8, 14, 0)
	lamp.light_color = Color("fff0d8")
	lamp.light_energy = 0.3
	add_child(lamp)
	day = LobbyDay.new(light, lamp)
	add_child(day)
	life.add(day.switch(), 0.0, 0.8, func(_n): day.lamps_on = not day.lamps_on)
	# Green-blue boards with a window to the evening sky.
	var wall := Color("3f8583")
	for i in 26:
		var x := -24.0 + i * 1.9
		var tint := wall.lightened(0.05) if i % 2 else wall.darkened(0.05)
		if x > -10.5 and x < -4.0:
			_box(Vector3(1.86, 6.0, 0.3), Vector3(x, -1.6, -8), tint)
			_box(Vector3(1.86, 6.0, 0.3), Vector3(x, 11.2, -8), tint)
		else:
			_box(Vector3(1.86, 20.0, 0.3), Vector3(x, 4.0, -8), tint)
	var frame := Color("f3e2bd")
	for bar in [[Vector3(7.9, 0.5, 0.6), Vector3(-7.25, 1.5, -7.8)], [Vector3(7.9, 0.5, 0.6), Vector3(-7.25, 8.1, -7.8)], [Vector3(0.5, 6.8, 0.6), Vector3(-11.1, 4.8, -7.8)],
			[Vector3(0.5, 6.8, 0.6), Vector3(-3.4, 4.8, -7.8)], [Vector3(0.25, 6.8, 0.3), Vector3(-7.25, 4.8, -7.8)], [Vector3(7.6, 0.25, 0.3), Vector3(-7.25, 5.0, -7.8)]]:
		_box(bar[0], bar[1], frame)
	_box(Vector3(8.6, 0.3, 1.3), Vector3(-7.25, 1.2, -7.4), frame)
	# Shelf with toys that wait for their turn.
	_box(Vector3(14, 0.4, 2.0), Vector3(8.3, 2.25, -7.0), Color("b9713f"))
	for x: float in [2.2, 6.5, 13.0]:
		_box(Vector3(0.35, 1.1, 1.5), Vector3(x, 1.65, -7.1), Color("8f5230"))
	trophies.position = CABINET
	trophies.scale = Vector3.ONE * minf(1.0, CABINET_WIDTH / TrophyShelf.size().x)
	add_child(trophies)
	_blocks(Vector3(8.2, 2.45, -6.8), "TOY")
	for i in 3:
		_paint_pot(Vector3(12.3 + i * 1.25, 2.45, -6.9), [Color("ff6b52"), Color("ffc53d"), Color("22b5ad")][i])
	# Tools on their pegs.
	var x := 8.8
	for tool in [["shield_round", 1.5, 0.0], ["sword_2handed", 1.25, PI], ["axe_2handed", 1.25, 0.0], ["shield_spikes", 1.5, 0.0]]:
		var node: Node3D = load("res://assets/items/%s.gltf" % tool[0]).instantiate()
		node.position = Vector3(x, 6.6, -7.45)
		node.scale = Vector3.ONE * tool[1]
		node.rotation.z = tool[2]
		if tool[0].begins_with("shield"):
			node.rotation.y = 0.0
		add_child(node)
		Toy.paint(node, 0.02)
		x += 1.9

func _build_bench() -> void:
	var tones := [Color("c98243"), Color("bb7438"), Color("d08b4c"), Color("c07a3d")]
	for i in 9:
		var plank := _box(Vector3(44, 0.6, 1.36), Vector3(0, -0.3, -6.6 + i * 1.4), tones[i % 4])
		plank.position.y -= 0.02 * (i % 3)
	# The front edge doubles as a ruler.
	_box(Vector3(44, 1.1, 0.5), Vector3(0, -0.5, 5.4), Color("f0c465"))
	_box(Vector3(44, 5.0, 0.4), Vector3(0, -3.5, 5.3), Color("8a4b2f"))
	for i in 81:
		var tall := 0.55 if i % 5 == 0 else 0.3
		_box(Vector3(0.06, tall, 0.04), Vector3(-16 + i * 0.4, -tall / 2, 5.66), UiKit.INK)
	# A green cutting mat under the party.
	_box(Vector3(13.6, 0.06, 4.6), Vector3(0, 0.03, 0.2), Color("3f9c7c"))
	_box(Vector3(13.1, 0.06, 4.1), Vector3(0, 0.045, 0.2), Color("4fae8b"))
	for i in 13:
		_box(Vector3(0.03, 0.02, 4.1), Vector3(-6 + i, 0.08, 0.2), Color("73c6a5"))
	for i in 4:
		_box(Vector3(13.1, 0.02, 0.03), Vector3(0, 0.08, -1.3 + i), Color("73c6a5"))
	_spool(Vector3(-8.0, 0, -3.2), Color("ff7eb0"), 1.0)
	_spool(Vector3(-9.6, 0, -1.6), Color("ffc53d"), 0.75)
	_spool(Vector3(9.9, 0, -2.2), Color("6fc3ff"), 0.95)
	_blocks(Vector3(-5.2, 0, -4.2), "PR")
	_pencil_tin(Vector3(8.0, 0, -4.4))
	_paint_pot(Vector3(9.6, 0, 0.2), Color("ff6b52"))
	_paint_pot(Vector3(-8.4, 0, 0.6), Color("22b5ad"))
	for b in [[Vector3(-7.2, 0.1, 2.6), "ffc53d"], [Vector3(7.4, 0.1, 2.3), "ff7eb0"], [Vector3(-2.7, 0.1, 3.4), "6fc3ff"], [Vector3(3.6, 0.1, 3.6), "ff6b52"]]:
		_button(b[0], Color(b[1]))

## The little world you are about to visit, on the bench behind the party.
func _build_globe() -> void:
	_globe.position = Vector3(-0.5, 2.6, -4.3)
	add_child(_globe)
	_globe.add_child(_little)
	var glass := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 2.0
	ball.height = 4.0
	glass.mesh = ball
	glass.material_override = ShaderMaterial.new()
	glass.material_override.shader = preload("res://shaders/glass.gdshader")
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_globe.add_child(glass)
	_cylinder(1.35, 1.65, 0.8, Vector3(-0.5, 0.5, -4.3), Color("e2574c"))
	_cylinder(1.75, 1.85, 0.25, Vector3(-0.5, 0.12, -4.3), Color("ffc53d"))
	_swirl = _snow(70, 2.2)
	_swirl.emitting = false
	_swirl.one_shot = true
	_swirl.explosiveness = 0.85
	_swirl.tangential_accel_min = 1.0
	_swirl.tangential_accel_max = 2.0
	_swirl.radial_accel_min = -2.0        # keeps it inside the glass
	_swirl.radial_accel_max = -1.2
	_snow(22, 7.0).preprocess = 7.0
	life.add(_globe, 0.0, 1.9, func(_n): _swirl.restart())

func _snow(amount: int, seconds: float) -> CPUParticles3D:
	var snow := CPUParticles3D.new()
	snow.amount = amount
	snow.lifetime = seconds
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	snow.emission_sphere_radius = 1.15
	snow.position.y = 0.45
	snow.gravity = Vector3(0, -0.12, 0)
	snow.initial_velocity_max = 0.12
	snow.spread = 180.0
	snow.mesh = Fx.ball(0.026, Toy.shared_flat(Color.WHITE))
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_globe.add_child(snow)
	return snow

## The world in the globe, or on its way there.
func shown_world() -> String: return _wanted

## Puts a world in the globe. With `twirl` the old one spins away in a flurry of snow.
func show_world(id: String, twirl := true) -> void:
	if _wanted == id:
		return
	_wanted = id
	if _lent:
		return
	if not twirl or DisplayServer.get_name() == "headless":
		_little.show_now(id)
		return
	_little.swap(id, _swirl.restart)
	var tw := create_tween()
	tw.tween_property(_globe, "scale", Vector3(1.05, 0.93, 1.05), 0.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_globe, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _build_stand(slot: int) -> void:
	var stand := Node3D.new()
	stand.position = spot(slot)
	add_child(stand)
	_stands.append(stand)
	stand.visible = has_stand(slot)
	var color: Color = GameData.SLOT_COLORS[slot]
	_cylinder(1.12, 1.2, 0.2, Vector3(0, 0.16, 0), Color("b9713f"), stand)
	_rings.append(_cylinder(0.98, 0.98, 0.3, Vector3(0, 0.36, 0), color, stand))
	_cylinder(1.12, 1.12, 0.14, Vector3(0, 0.55, 0), Color("e8b06c"), stand)
	stand.add_child(_ghost())

func _ghost() -> Node3D:
	var key := spare_key(EMPTY.lightened(0.12))      # carved from wood, so it waits without shouting
	key.scale = Vector3.ONE * 0.62
	key.position.y = 1.05
	key.rotation.y = 0.35
	_ghosts.append(key)
	return key

## A spare wind-up key marks every place that has no toy yet.
static func spare_key(brass := Color("ffc53d")) -> Node3D:
	var key := Node3D.new()
	for rod in [[0.11, 1.0, -0.1], [0.2, 0.14, 0.3]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = rod[0]
		mesh.bottom_radius = rod[0]
		mesh.height = rod[1]
		put(mesh, Vector3(0, rod[2], 0), brass, key)
	for side: float in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.17
		ring.outer_radius = 0.4
		put(ring, Vector3(side * 0.33, 0.62, 0), brass, key).rotation.x = PI / 2
	return key

func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return put(mesh, pos, color, self)

func _cylinder(top: float, bottom: float, height: float, pos: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 40
	return put(mesh, pos, color, parent)

static func put(mesh: Mesh, pos: Vector3, color: Color, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = Toy.solid(color)
	parent.add_child(node)
	return node

func _group(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	return root

func _spool(pos: Vector3, color: Color, size: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * size
	add_child(root)
	for y: float in [0.15, 2.25]:
		_cylinder(1.0, 1.0, 0.3, Vector3(0, y, 0), Color("e8b06c"), root)
	for i in 6:
		_cylinder(0.8, 0.8, 0.27, Vector3(0, 0.46 + i * 0.3, 0), color, root)
		_cylinder(0.74, 0.74, 0.06, Vector3(0, 0.6 + i * 0.3, 0), color.darkened(0.25), root)
	life.add(root, 1.2 * size, size, life.spin)

func _paint_pot(pos: Vector3, color: Color) -> void:
	var pot := _group(pos)
	_cylinder(0.5, 0.45, 0.85, Vector3(0, 0.42, 0), Color("e9e2d6"), pot)
	_cylinder(0.52, 0.52, 0.4, Vector3(0, 0.4, 0), color, pot)
	_cylinder(0.56, 0.56, 0.12, Vector3(0, 0.88, 0), Color("c9c1b4"), pot)
	_cylinder(0.46, 0.46, 0.04, Vector3(0, 0.95, 0), color, pot)
	life.add(pot, 0.45, 0.5, life.bounce)

func _blocks(pos: Vector3, letters: String) -> void:
	var colors := [Color("ff8a65"), Color("ffd45e"), Color("6fc3ff"), Color("aed581")]
	for i in letters.length():
		var cube := _box(Vector3.ONE * 1.1, pos + Vector3(i * 1.28, 0.55, 0), colors[i % 4])
		cube.rotation.y = [0.2, -0.15, 0.1][i % 3]
		var face := Label3D.new()
		face.text = letters[i]
		face.font = UiKit.title_font()
		face.font_size = 170
		face.outline_size = 36
		face.outline_modulate = UiKit.INK
		face.pixel_size = 0.005
		face.position.z = 0.56
		cube.add_child(face)
		life.add(cube, 0.0, 0.62, life.flip)

func _pencil_tin(pos: Vector3) -> void:
	var tin := _group(pos)
	_cylinder(0.85, 0.85, 1.9, Vector3(0, 0.95, 0), Color("6fc3ff"), tin)
	_cylinder(0.9, 0.9, 0.15, Vector3(0, 1.85, 0), Color("e9e2d6"), tin)
	_cylinder(0.9, 0.9, 0.15, Vector3(0, 0.15, 0), Color("e9e2d6"), tin)
	life.add(tin, 1.6, 1.0, life.rattle)
	for i in 5:
		var pencil := Node3D.new()
		var a := TAU * i / 5.0
		pencil.position = Vector3(sin(a) * 0.4, 1.4, cos(a) * 0.4)
		pencil.rotation = Vector3(cos(a) * 0.2, 0, -sin(a) * 0.2)
		tin.add_child(pencil)
		var color: Color = [Color("ffc53d"), Color("ff6b52"), Color("7fd65a"), Color("ff7eb0"), Color("ce93d8")][i]
		_cylinder(0.17, 0.17, 2.0, Vector3(0, 0.6, 0), color, pencil)
		_cylinder(0.06, 0.17, 0.35, Vector3(0, 1.77, 0), Color("ffe2b0"), pencil)
		_cylinder(0.0, 0.06, 0.14, Vector3(0, 2.0, 0), color, pencil)

func _button(pos: Vector3, color: Color) -> void:
	var button := _group(pos)
	_cylinder(0.42, 0.42, 0.14, Vector3.ZERO, color, button)
	life.add(button, 0.0, 0.45, life.flip)
	for a in 4:
		_cylinder(0.07, 0.07, 0.03, Vector3(sin(a * PI / 2 + 0.6), 0, cos(a * PI / 2 + 0.6)) * 0.15 + Vector3.UP * 0.075, color.darkened(0.55), button)
