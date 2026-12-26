class_name ShopStall
extends Node3D
## Tic's toy stall: a counter, two shelves with goods, the mystery crate, and a corner with a mirror.
## It stands far from the workbench and has its own camera. LobbyShop lays its buttons over it.

const HOME := Vector3(-400, 0, 0)
const LEFT := -6.1               ## what has to be on screen, in metres
const RIGHT := 3.75
const BOTTOM := 0.75
const TOP := 6.55
const HIGH := 4.42               ## the upper board
const LOW := 2.62
const DEEP := -0.3               ## where goods stand
const COUNTER := 1.72
const TIC := Vector3(-4.65, 1.42, 0.15)
const CRATE := Vector3(-2.5, COUNTER, 1.25)
const MIRROR := Vector3(17, 0, 0)
const PERCH := Vector3(-2.75, 1.0, 0.1)      ## where Tic sits beside the mirror
const STEP_HIGH := 1.24
const STEP_LOW := 1.75

signal burst(rarity: int)

var cam := LobbyCamera.new()
var tic := CraftLobby.tic()
var at_mirror := false
var life := Pokes.new()          ## Tic, your toy and the mirror answer when you press them

var _goods := {}                 # key -> {root, spot, model, turn}
var _up := ""                    # the thing in your hand
var _crate: Node3D
var _crate_golden := false
var _toy: CharacterVisual
var _toy_key := ""
var _pet: Pet
var _turn := 0.0
var _pad := Node3D.new()         # what the toy stands on
var _view: SubViewport
var _flying: Array = []          # bits of the crate: {node, speed, spin}
var _glow: MeshInstance3D
var _lamp := OmniLight3D.new()
var _receipt: Node3D
var _time := 0.0
var _hurry := false
var _opening := false

func _ready() -> void:
	position = HOME
	_lights()
	_build_stall()
	_build_mirror()
	add_child(cam)
	cam.cull_mask = 1 | 2
	add_child(tic)
	tic.position = TIC
	tic.scale = Vector3.ONE * 1.14
	tic.stamped.connect(_stamp_receipt)
	_glow = _make_glow()
	add_child(life)
	life.cam = cam
	life.add(_pad, 1.0, 0.75, func(_node): poke())

# --- Goods ---------------------------------------------------------------------------------------------------

static func spot_of(shelf: String, index: int) -> Vector3:
	return Vector3(-1.62 + index * STEP_HIGH, HIGH, DEEP) if shelf == "high" else Vector3(-0.55 + index * STEP_LOW, LOW, DEEP)

## Puts a thing on a shelf, or takes what was there away with null.
func show_good(key: String, spot: Vector3, model: Node3D, size := 0.95) -> void:
	if _goods.has(key):
		_goods[key].root.queue_free()
		_goods.erase(key)
	if model == null:
		return
	var root := Node3D.new()
	root.position = spot
	root.scale = Vector3.ONE * size
	add_child(root)
	root.add_child(model)
	_goods[key] = {"root": root, "spot": spot, "size": size, "lift": 0.0}

func pick_up(key: String) -> void: _up = key

func show_crate(there: bool) -> void:
	_crate.visible = there

## Where a thing is on the screen: from its left top to its right bottom, with room for a price under it.
func rect_of(spot: Vector3, wide: float, tall: float, below: float) -> Rect2:
	var front := global_position + spot + Vector3(0, 0, 0.45)
	var from := cam.unproject_position(front + Vector3(-wide / 2.0, tall, 0))
	var to := cam.unproject_position(front + Vector3(wide / 2.0, -below, 0))
	return Rect2(from, to - from)

func tic_on_screen() -> Vector2: return cam.unproject_position(tic.head_spot())

## `free`: share of the width without panels. `top` and `bottom`: shares of the height that are covered.
func frame(free: float, top: float, bottom: float, glide := true) -> void:
	var room := 1.0 - top - bottom
	var from := Vector2(LEFT, BOTTOM) if not at_mirror else Vector2(MIRROR.x - 3.75, -0.35)
	var to := Vector2(RIGHT, TOP) if not at_mirror else Vector2(MIRROR.x + 2.35, 4.35)
	var height := maxf((to.y - from.y) / room, (to.x - from.x) / (free * cam.aspect()))
	# What is left over goes below, where the counter is, or the floor.
	var upper := to.y + top * height
	if height * room > to.y - from.y:
		upper += (height * room - (to.y - from.y)) * 0.35
	cam.view({"focus": Vector3((from.x + to.x) / 2.0, upper - height / 2.0, 0), "height": height, "lift": 0.35, "free": free})
	if not glide:
		cam.jump()

func go_to_mirror(on: bool) -> void:
	if on == at_mirror:
		return
	at_mirror = on
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if on else SubViewport.UPDATE_DISABLED
	tic.position = MIRROR + PERCH if on else TIC
	_turn = 0.0

func open(on: bool) -> void:
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if on:
		cam.current = true
	elif at_mirror:
		go_to_mirror(false)

# --- Your toy at the mirror -------------------------------------------------------------------------------------

func dress(loadout: Dictionary) -> void:
	var key := LobbyStage.toy_key(loadout)
	if key == _toy_key:
		return
	_toy_key = key
	var turned := 0.35
	if _toy:
		turned = _toy.rotation.y
		_toy.queue_free()
	if is_instance_valid(_pet):
		_pet.queue_free()
	_toy = CharacterVisual.new()
	_pad.add_child(_toy)
	_toy.setup_hero(loadout)
	_toy.loop("Idle")
	_toy.rotation.y = turned
	_toy.squash(-1.0)
	_pet = Pet.of(loadout)
	if _pet:
		_pet.sit(_toy, Vector3(0.74, 0, 0.52), _pad)

func turn(by: float) -> void: _turn += by

## Your toy hops, and its pet with it.
func poke() -> void:
	if _toy:
		_toy.once("Jump_Full_Short", 0.55)
		_toy.squash(-1.1)
		_toy.life.feel("joy", 1.6)
		life._click()
	if is_instance_valid(_pet):
		_pet.tickle()

func admire() -> void:
	if _toy:
		_toy.once("Cheer", 1.1)
		_toy.squash(-1.2)

# --- The crate ------------------------------------------------------------------------------------------------------

## Shakes, bursts and glows in the colour of what is inside. hurry() skips to the end.
func open_crate(rarity: int, golden: bool) -> void:
	_opening = true
	_hurry = false
	var box := ShopGoods.crate(golden)
	add_child(box)
	_crate.visible = false
	var from := CRATE
	var to := Vector3((LEFT + RIGHT) / 2.0 + 0.3, COUNTER + 0.05, 2.2)
	var color := Color(GameData.rarity(rarity).color)
	_lamp.light_color = color
	(_glow.material_override as ShaderMaterial).set_shader_parameter("tint", color)
	var time := 0.0
	var length := 1.9
	while time < length and not _hurry and is_inside_tree():
		var part := time / length
		var come := smoothstep(0.0, 0.3, part)
		var wild := smoothstep(0.25, 1.0, part)
		box.position = from.lerp(to, come) + Vector3(0, sin(come * PI) * 0.7 + absf(sin(time * 15.0)) * 0.14 * wild, 0)
		box.scale = Vector3.ONE * lerpf(1.0, 1.75, come) * Vector3(1.0 + sin(time * 27.0) * 0.05 * wild, 1.0 - sin(time * 27.0) * 0.05 * wild, 1.0)
		box.rotation = Vector3(0, sin(time * 11.0) * 0.12 * wild, sin(time * 31.0) * 0.10 * wild)
		_shine(wild * wild * 0.35, to + Vector3(0, 0.9, 0.4))
		await get_tree().process_frame
		time += get_process_delta_time()
	if not is_inside_tree():
		return
	burst.emit(rarity)
	if _hurry:
		box.queue_free()
	else:
		_blow_up(box, to)
		var after := 0.0
		var hold := 0.75 + 0.25 * rarity
		while after < hold and not _hurry and is_inside_tree():
			_shine(lerpf(1.15, 0.7, after / hold), to + Vector3(0, 1.0, 0.4), 1.0 + after)
			await get_tree().process_frame
			after += get_process_delta_time()
	for bit in _flying:
		bit.node.queue_free()
	_flying.clear()
	_shine(0.0, to)
	_opening = false

func hurry() -> void: _hurry = true

func is_opening() -> bool: return _opening

func _shine(power: float, at: Vector3, size := 1.0) -> void:
	_glow.visible = power > 0.01
	_glow.position = at
	_glow.scale = Vector3.ONE * size
	(_glow.material_override as ShaderMaterial).set_shader_parameter("power", power)
	_lamp.visible = power > 0.01
	_lamp.position = at + Vector3(0, 0.3, 0.6)
	_lamp.light_energy = power * 2.6

func _blow_up(box: Node3D, middle: Vector3) -> void:
	for part: MeshInstance3D in box.find_children("*", "MeshInstance3D", true, false):
		var place := part.global_transform
		part.get_parent().remove_child(part)
		if part.mesh is BoxMesh and part.mesh.size.y < 0.5 or part.mesh is BoxMesh and part.mesh.size.x < 0.5:
			add_child(part)
			part.global_transform = place
			var away := (part.position - middle - Vector3(0, 0.7, 0)).normalized()
			_flying.append({"node": part, "speed": away * randf_range(4.0, 7.5) + Vector3(randf_range(-1, 1), randf_range(2.0, 5.0), randf_range(0.0, 1.5)), "spin": Vector3(randf(), randf(), randf()) * 9.0})
		else:
			part.queue_free()
	box.queue_free()
	Fx.dust(self, global_position + middle + Vector3(0, 0.6, 0.6), Color("fff0d2"), 14, 0.42)

func put_crate_back() -> void:
	_crate.visible = true
	_crate.scale = Vector3.ONE * 0.05
	_crate.create_tween().tween_property(_crate, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func crate_here() -> bool: return _crate.visible

# --- Every frame --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	for key in _goods:
		var good: Dictionary = _goods[key]
		good.lift = lerpf(good.lift, 1.0 if key == _up else 0.0, 1.0 - exp(-9.0 * delta))
		var up: float = good.lift
		good.root.position = good.spot + Vector3(0, up * (0.16 + sin(_time * 2.0) * 0.03), up * 1.15)
		good.root.scale = Vector3.ONE * good.size * (1.0 + 0.12 * up)
		good.root.rotation.y = lerp_angle(good.root.rotation.y, sin(_time * 0.9) * 0.55 if key == _up else 0.0, 1.0 - exp(-6.0 * delta))
	if _crate.visible:
		# Something inside bumps now and then.
		var bump := maxf(0.0, sin(_time * 1.7) - 0.93) * 14.0
		_crate.rotation.z = sin(_time * 42.0) * bump * 0.05
		_crate.position = CRATE + Vector3(0, (0.12 + absf(sin(_time * 3.0)) * 0.05) if _up == "crate" else bump * 0.05, 0.0)
	for bit in _flying:
		bit.speed.y -= 13.0 * delta
		bit.node.position += bit.speed * delta
		bit.node.rotation += bit.spin * delta
	if _toy:
		_toy.rotation.y = lerp_angle(_toy.rotation.y, 0.35 + _turn, 1.0 - exp(-9.0 * delta))
	var mouse := get_viewport().get_mouse_position()
	var toward := (mouse - tic_on_screen()) / get_viewport().get_visible_rect().size * 2.0
	tic.watching = tic.watching.lerp(Vector2.ZERO if InputMode.is_touch() else toward.clamp(-Vector2.ONE, Vector2.ONE), 1.0 - exp(-3.0 * delta))

func _stamp_receipt() -> void:
	_receipt.scale = Vector3(1.0, 1.0, 1.0)
	_receipt.get_node("Mark").visible = true
	var tw := _receipt.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_receipt, "scale", Vector3(1.0, 1.0, 0.02), 0.25)
	tw.tween_callback(func(): _receipt.get_node("Mark").visible = false)
	tw.tween_property(_receipt, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# --- Carpentry -------------------------------------------------------------------------------------------------------------

func _lights() -> void:
	for light in [[Vector3(-38, -28, 0), "ffd9a0", 1.0, true], [Vector3(-25, 190, 0), "ff9ecb", 0.3, false], [Vector3(-10, 16, 0), "fff0d8", 0.38, false]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = light[0]
		lamp.light_color = Color(light[1])
		lamp.light_energy = light[2]
		lamp.shadow_enabled = light[3]
		lamp.shadow_blur = 1.4
		lamp.directional_shadow_max_distance = 40.0
		add_child(lamp)
	_lamp.omni_range = 9.0
	_lamp.visible = false
	add_child(_lamp)

func _box(size: Vector3, pos: Vector3, color: Color, line := 0.0) -> MeshInstance3D:
	return ShopKit.put(self, ShopKit.box(size), ShopKit.hard(color, line), pos)

func _build_stall() -> void:
	var wall := Color("6a4a7c")
	for i in 20:
		_box(Vector3(1.0, 14, 0.2), Vector3(-10.5 + i * 1.02, 3, -1.1), wall.lightened(0.05) if i % 2 else wall.darkened(0.04))
	# Shelves.
	for y: float in [HIGH, LOW]:
		_box(Vector3(6.9, 0.16, 1.15), Vector3(0.88, y - 0.08, -0.42), Color("c98243"), 0.02)
		_box(Vector3(6.9, 0.05, 0.05), Vector3(0.88, y - 0.03, 0.17), Color("eab273"))
	for x: float in [-2.62, 4.38]:
		_box(Vector3(0.2, 6.6, 1.2), Vector3(x, 3.0, -0.42), Color("a8653a"), 0.02)
	_box(Vector3(6.9, 5.0, 0.08), Vector3(0.88, 3.4, -0.96), Color("8a5a92"))
	# The counter, with a cloth of felt and a scalloped hem.
	_box(Vector3(18, 0.18, 1.75), Vector3(-1.0, COUNTER - 0.09, 1.22), Color("d08b4c"), 0.022)
	_box(Vector3(18, 5.0, 1.4), Vector3(-1.0, COUNTER - 2.7, 1.1), Color("8f5230"))
	var red := ShopKit.felt(Color("c8463f"), 0.0)
	var cream := ShopKit.felt(Color("f0dcae"), 0.0)
	for i in 24:
		var x := -9.6 + i * 0.74
		ShopKit.put(self, ShopKit.box(Vector3(0.74, 0.34, 0.05)), red if i % 2 else cream, Vector3(x, COUNTER - 0.36, 2.12))
		ShopKit.put(self, ShopKit.rod(0.37, 0.37, 0.05), red if i % 2 else cream, Vector3(x, COUNTER - 0.53, 2.12), Vector3(PI / 2.0, 0, 0))
	# An awning above it all.
	for i in 24:
		var x := -9.6 + i * 0.74
		var strip := ShopKit.felt(Color("2f9e8a") if i % 2 else Color("f3e2bd"), 0.0)
		ShopKit.put(self, ShopKit.box(Vector3(0.74, 1.5, 0.05)), strip, Vector3(x, 6.95, 0.75), Vector3(-0.9, 0, 0))
		ShopKit.put(self, ShopKit.box(Vector3(0.74, 0.26, 0.05)), strip, Vector3(x, 6.38, 1.34))
		ShopKit.put(self, ShopKit.rod(0.37, 0.37, 0.05), strip, Vector3(x, 6.26, 1.34), Vector3(PI / 2.0, 0, 0))
	_clock(Vector3(-4.62, 5.5, -0.9))      # above what Tic says
	_sign(Vector3(-1.86, 3.58, 0.1))
	_things_on_the_counter()
	for i in 3:                         # cushions for the offers
		var at := spot_of("low", i)
		ShopKit.put(self, ShopKit.ball(0.5), ShopKit.felt([Color("d9534a"), Color("3f8f7c"), Color("7a5aa8")][i]), at + Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1.2, 0.2, 0.8))
	_crate = ShopGoods.crate()
	add_child(_crate)
	_crate.position = CRATE

## A clock that stopped. Tic never mentions it.
func _clock(at: Vector3) -> void:
	var flat := Vector3(PI / 2.0, 0, 0)
	ShopKit.put(self, ShopKit.rod(0.62, 0.62, 0.14), ShopKit.hard(Color("a8653a")), at, flat)
	ShopKit.put(self, ShopKit.ring(0.56, 0.05), ShopKit.hard(Color("e0b04a"), 0.0), at + Vector3(0, 0, 0.08), flat)
	ShopKit.put(self, ShopKit.rod(0.52, 0.52, 0.02), ShopKit.hard(Color("f6e8c8"), 0.0), at + Vector3(0, 0, 0.08), flat)
	for i in 12:
		var a := TAU * i / 12.0
		ShopKit.put(self, ShopKit.ball(0.035 if i % 3 == 0 else 0.02), ShopKit.hard(UiKit.INK, 0.0), at + Vector3(sin(a) * 0.42, cos(a) * 0.42, 0.1), Vector3.ZERO, Vector3(1, 1, 0.3))
	for hand in [[0.34, 0.022, 0.18], [0.23, 0.032, -1.05]]:
		var a: float = hand[2]
		ShopKit.put(self, ShopKit.pill(hand[1], hand[0]), ShopKit.hard(UiKit.INK, 0.0), at + Vector3(sin(a), cos(a), 0) * hand[0] * 0.42 + Vector3(0, 0, 0.12), Vector3(0, 0, -a), Vector3(1, 1, 0.5))
	ShopKit.put(self, ShopKit.ball(0.05), ShopKit.hard(Color("e0b04a"), 0.0), at + Vector3(0, 0, 0.12))

## A paper star that points at the offers.
func _sign(at: Vector3) -> void:
	var star := Node3D.new()
	star.position = at
	star.rotation.z = 0.12
	add_child(star)
	for i in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var shape := HudArt.wavy(Vector2.ZERO, 0.72 if i else 0.78, 12, 0.84, true)
		for k in shape.size():
			for p in [Vector2.ZERO, shape[(k + 1) % shape.size()], shape[k]]:
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3(p.x, p.y, 0))
		var node := ShopKit.put(star, tool.commit(), Toy.shared_flat(UiKit.INK) if i == 0 else ShopKit.hard(UiKit.GOLD, 0.0), Vector3(0, 0, 0.02 * i))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var words := Label3D.new()
	words.text = "Special offers"
	words.font = UiKit.title_font()
	words.font_size = 60
	words.line_spacing = -12.0
	words.modulate = UiKit.INK
	words.outline_size = 0
	words.width = 230
	words.autowrap_mode = TextServer.AUTOWRAP_WORD
	words.pixel_size = 0.0047
	words.position.z = 0.05
	star.add_child(words)

func _things_on_the_counter() -> void:
	# A brass bell nobody dares to ring.
	var brass := ShopKit.hard(Color("e8b33c"), 0.016)
	ShopKit.put(self, ShopKit.ball(0.2), brass, Vector3(-5.95, COUNTER + 0.05, 1.5), Vector3.ZERO, Vector3(1, 0.85, 1))
	ShopKit.put(self, ShopKit.rod(0.24, 0.26, 0.06), ShopKit.hard(Color("5b3b2e"), 0.014), Vector3(-5.95, COUNTER + 0.03, 1.5))
	ShopKit.put(self, ShopKit.ball(0.045), brass, Vector3(-5.95, COUNTER + 0.24, 1.5))
	# The receipt in front of Tic.
	_receipt = Node3D.new()
	_receipt.position = Vector3(-5.15, COUNTER + 0.015, 1.45)
	_receipt.rotation = Vector3(0.12, 0.1, 0)
	add_child(_receipt)
	ShopKit.put(_receipt, ShopKit.box(Vector3(0.62, 0.015, 0.78)), ShopKit.hard(Color("fff6e0"), 0.01))
	for i in 3:
		ShopKit.put(_receipt, ShopKit.box(Vector3(0.4 - 0.08 * i, 0.004, 0.03)), ShopKit.hard(Color("b9a58c"), 0.0), Vector3(-0.02, 0.012, -0.24 + i * 0.12))
	var mark := ShopKit.put(_receipt, ShopKit.ring(0.12, 0.022), ShopKit.hard(Color("d0453a"), 0.0), Vector3(0.1, 0.012, 0.2), Vector3.ZERO, Vector3(1, 0.1, 1))
	ShopKit.put(mark, ShopKit.box(Vector3(0.17, 0.03, 0.03)), ShopKit.hard(Color("d0453a"), 0.0), Vector3.ZERO, Vector3(0, 0.6, 0))
	mark.name = "Mark"
	mark.visible = false
	# Coins she has counted twice.
	for i in 4:
		ShopKit.put(self, ShopKit.rod(0.13, 0.13, 0.05), brass, Vector3(-3.75 + 0.012 * (i % 2), COUNTER + 0.03 + i * 0.055, 1.55))
	ShopKit.put(self, ShopKit.rod(0.13, 0.13, 0.05), brass, Vector3(-3.45, COUNTER + 0.03, 1.72))

func _build_mirror() -> void:
	var corner := Node3D.new()
	corner.position = MIRROR
	add_child(corner)
	var wall := Color("3d7a86")
	for i in 24:
		ShopKit.put(corner, ShopKit.box(Vector3(1.0, 14, 0.2)), ShopKit.hard(wall.lightened(0.06) if i % 2 else wall.darkened(0.03), 0.0), Vector3(-9 + i * 1.02, 4, -2.3))
	ShopKit.put(corner, ShopKit.box(Vector3(24, 0.3, 9)), ShopKit.hard(Color("b06c38"), 0.0), Vector3(2, -0.15, 1.5))
	ShopKit.put(corner, ShopKit.rod(2.1, 2.1, 0.05), ShopKit.felt(Color("b04f78"), 0.02), Vector3(-0.55, 0.03, 0.2))
	ShopKit.put(corner, ShopKit.ring(1.85, 0.05), ShopKit.felt(Color("f0c0a8"), 0.0), Vector3(-0.55, 0.04, 0.2), Vector3.ZERO, Vector3(1, 0.4, 1))
	corner.add_child(_pad)
	_pad.position = Vector3(-0.75, 0.3, 0.25)
	ShopKit.put(_pad, ShopKit.rod(0.92, 1.0, 0.26), ShopKit.hard(Color("e0a35e")), Vector3(0, -0.13, 0))
	# The mirror: tall, oval, a little proud of itself.
	var glass := Node3D.new()
	glass.position = Vector3(1.28, 2.05, -0.95)
	glass.rotation = Vector3(-0.05, -0.42, 0)
	corner.add_child(glass)
	life.add(glass, 0.0, 1.1, life.rattle)
	var gold := ShopKit.hard(Color("e8b33c"))
	var oval := Vector3(0.98, 1.0, 1.72)
	ShopKit.put(glass, ShopKit.ring(1.04, 0.1), gold, Vector3.ZERO, Vector3(PI / 2.0, 0, 0), oval)
	ShopKit.put(glass, ShopKit.rod(1.0, 1.0, 0.06), ShopKit.hard(Color("8f5230"), 0.0), Vector3(0, 0, -0.06), Vector3(PI / 2.0, 0, 0), oval)
	ShopKit.put(glass, ShopKit.ball(0.17), ShopKit.hard(Color("ff6b52")), Vector3(0, 1.9, 0.02))
	for side: float in [-1.0, 1.0]:
		ShopKit.put(glass, ShopKit.ball(0.12), gold, Vector3(side * 0.26, 1.83, 0))
		ShopKit.put(glass, ShopKit.pill(0.08, 2.0), ShopKit.hard(Color("a8653a")), Vector3(side * 0.62, -1.35, -0.32), Vector3(0.22, 0, side * 0.12))
	_view = SubViewport.new()
	_view.size = Vector2i(300, 520)
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var eye := Camera3D.new()
	eye.fov = 34.0
	_view.add_child(eye)
	# What the mirror sees: the toy from behind, and the room on this side of the camera.
	eye.position = HOME + MIRROR + Vector3(1.75, 2.0, -5.6)
	eye.look_at_from_position(eye.position, HOME + MIRROR + Vector3(-0.62, 1.6, 0.25))
	eye.cull_mask = 1 | 4
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/shop_mirror.gdshader")
	paint.set_shader_parameter("picture", _view.get_texture())
	var quad := QuadMesh.new()
	quad.size = Vector2(1.98, 3.44)
	ShopKit.put(glass, quad, paint, Vector3(0, 0, 0.03))
	for far in [[Vector3(26, 16, 0.2), Vector3(-6, 5, 17), Color("5f9aa0")], [Vector3(26, 0.5, 0.3), Vector3(-6, 1.2, 16.8), Color("e0a35e")]]:
		ShopKit.put(corner, ShopKit.box(far[0]), Toy.shared_flat(far[2]), far[1]).layers = 4        # only for the mirror
	# The wall and the mirror itself would stand between the eye and the toy.
	for node: VisualInstance3D in corner.find_children("*", "VisualInstance3D", true, false):
		if node.position.z < -2.0 or glass.is_ancestor_of(node):
			node.layers = 2
	# Books for Tic to sit on.
	for i in 4:
		var book := ShopKit.put(corner, ShopKit.box(Vector3(1.5 - 0.1 * i, 0.24, 1.05)), ShopKit.hard([Color("7a5aa8"), Color("d9534a"), Color("3f8f7c"), Color("e8b33c")][i]), Vector3(PERCH.x, 0.13 + i * 0.25, PERCH.z), Vector3(0, [0.1, -0.16, 0.08, -0.05][i], 0))
		ShopKit.put(book, ShopKit.box(Vector3(1.44 - 0.1 * i, 0.15, 0.06)), ShopKit.hard(Color("fff3d9"), 0.0), Vector3(0, 0, 0.51))

func _make_glow() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 8.0
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/shop_glow.gdshader")
	var node := ShopKit.put(self, quad, paint)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	return node
