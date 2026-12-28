class_name StoryShop
extends Node3D
## The toy shop at night, for the opening and the cliffhanger: the great clock, a counter with Tic behind
## it, a few toys, five snow globes on a shelf. Brings its own light and air, so it may stand anywhere.
## Every line in story.json names what happens meanwhile: a function _act_<name> and a view.

const DIAL := Vector3(0, 7.6, -6.0)      ## the middle of the clock's face
const FACE := 2.7
const COUNTER_AT := Vector3(4.25, 0, 0.6) ## the stall Tic knows, moved here, so her glasses land where they should
const TIC := Vector3(-0.4, 1.42, 0.75)
const KEY_AT := Vector3(2.7, 1.95, 1.9)  ## over the counter, beside Tic
const SHELF := Vector3(12.6, 2.5, -4.6)
const WINDOW := Vector3(-10.6, 6.0, -6.9)
const TOYS := [
	[Vector3(-4.7, 0, 2.4), 0.45, "guard", {"hair": "bun", "hair_color": "ginger", "skin": "honey", "top_color": "teal"}],
	[Vector3(-7.2, 0, 0.6), 0.7, "brawler", {"hair": "mohawk", "hair_color": "teal", "skin": "lilac", "top": "barbarian", "legs": "barbarian", "shape": "chunky"}],
	[Vector3(-2.6, 0, 3.9), 0.15, "engineer", {"hair": "curly", "hair_color": "silver", "skin": "cocoa", "top": "mage", "legs": "mage", "hat": "top_hat", "height": "short"}]]
const KEYHOLE := Vector3(0, 0, -1.25)    ## how deep the Great Key sits in the clock
const NIGHT := Color("171233")

const VIEWS := {
	"shop": [[Vector3(-1.2, 6.4, 25.0), Vector3(0, 4.6, -3.0), 40.0], [Vector3(0.2, 5.0, 19.5), Vector3(0, 4.7, -3.0), 40.0]],
	"dance": [[Vector3(-1.2, 1.9, 11.6), Vector3(-4.6, 1.7, 1.6), 34.0], [Vector3(-3.4, 1.7, 10.4), Vector3(-4.8, 1.6, 1.6), 34.0]],
	"shadow": [[Vector3(-1.6, 5.4, 6.4), Vector3(0, 7.2, -6), 40.0], [Vector3(-0.8, 6.4, 4.0), Vector3(0, 7.5, -6), 40.0]],
	"stop": [[Vector3(-2.6, 6.6, 2.4), DIAL, 42.0], [Vector3(-2.2, 6.4, 1.2), DIAL, 42.0]],
	"slump": [[Vector3(-1.6, 1.8, 10.6), Vector3(-4.6, 1.3, 1.6), 34.0], [Vector3(-2.6, 1.3, 9.0), Vector3(-4.6, 0.9, 2.0), 32.0]],
	"break": [[Vector3(3.4, 9.4, 3.0), DIAL + Vector3(0, 0, 0.8), 42.0], [Vector3(3.6, 8.8, 9.6), DIAL + Vector3(0.4, 0, 1.0), 48.0]],
	"globes": [[Vector3(9.6, 5.0, 4.6), SHELF + Vector3(-1.2, 1.4, 0), 38.0], [Vector3(13.4, 4.6, 4.4), SHELF + Vector3(0.4, 1.2, 0), 38.0]],
	"you": [[Vector3(2.4, 2.6, 12.4), Vector3(0, 1.8, 5.6), 34.0], [Vector3(1.1, 2.0, 9.9), Vector3(0, 1.35, 5.6), 34.0]],
	"title": [[Vector3(0.9, 2.4, 12.4), Vector3(0, 2.6, 3.0), 40.0], [Vector3(0.2, 3.4, 16.4), Vector3(0, 5.4, -3.0), 42.0]],
	"pieces": [[Vector3(2.0, 5.4, 12.0), Vector3(1.4, 2.6, 0.8), 38.0], [Vector3(1.8, 3.8, 8.4), Vector3(1.6, 2.4, 0.9), 36.0]],
	"join": [[Vector3(3.6, 3.6, 7.6), KEY_AT + Vector3(0, 1.5, 0), 38.0], [Vector3(3.2, 3.8, 6.8), KEY_AT + Vector3(0, 1.8, 0), 38.0]],
	"glow": [[Vector3(-1.2, 3.9, 8.6), Vector3(1.1, 3.2, 1.0), 34.0], [Vector3(-0.8, 3.7, 7.8), Vector3(1.0, 3.2, 1.0), 34.0]],
	"turn": [[Vector3(4.4, 8.4, 3.0), DIAL + Vector3(0, 0, 1.2), 40.0], [Vector3(3.6, 9.0, 0.6), DIAL + Vector3(0, 0, 1.0), 38.0]],
	"tick": [[Vector3(0.4, 7.7, 0.4), DIAL, 42.0], [Vector3(0.2, 7.8, -0.8), DIAL + Vector3(0, 0.4, 0), 38.0]],
	"behind": [[Vector3(0, 5.8, 6.4), DIAL, 42.0], [Vector3(0, 6.2, 4.2), DIAL, 42.0]],
	"mask": [[Vector3(-7.4, 5.9, 1.6), WINDOW + Vector3(0.2, -0.5, 0), 34.0], [Vector3(-8.4, 5.7, -0.4), WINDOW + Vector3(0, -0.6, 0), 34.0]],
	"away": [[Vector3(0.6, 3.6, 7.4), Vector3(-0.2, 2.8, 1.1), 34.0], [Vector3(0.3, 3.5, 6.2), Vector3(-0.3, 2.9, 1.1), 34.0]],
	"dark": [[Vector3(0.4, 5.2, 15.5), Vector3(0, 5.6, -5.0), 40.0], [Vector3(0.0, 5.4, 13.0), Vector3(0, 6.2, -5.0), 40.0]]}

var tic := CraftLobby.tic()
var _page := ""
var _air := Environment.new()
var _moon := DirectionalLight3D.new()
var _front := DirectionalLight3D.new()
var _lamp := OmniLight3D.new()           ## the one lamp that is left on at night
var _dial: ShaderMaterial                ## shines when there is light behind it
var _long := Node3D.new()
var _short := Node3D.new()
var _pendulum := Node3D.new()
var _swing := 1.0
var _beat := 0.0                         ## how fast the clock goes, 0 stands still
var _gone := 0.0                         ## what the hands show, in minutes
var _shape: Node3D                       ## somebody's shadow on the dial
var _key := Node3D.new()                 ## the Great Key, in five parts
var _parts := {}
var _turning := 0.0
var _toys: Array[CharacterVisual] = []
var _you: CharacterVisual
var _thief := RivalLook.toy()  ## made before the film, so nothing stutters in it
var _time := 0.0

func _init(page: String) -> void: _page = page

func _ready() -> void:
	_build_air()
	_build_room()
	_build_clock()
	add_child(_key)
	_parts = StoryProps.whole_key(_key)
	_build_counter()
	if _page == "opening":
		_key.position = DIAL + KEYHOLE
		_key.basis = _in_lock()
		_beat = 1.0
		_gone = 687.0
		_build_shelf()
		for one in TOYS:
			_toys.append(_toy(one[0], one[1], {"class": one[2], "look": one[3]}))
		_you = _toy(Vector3(0, 0, 5.6), 0.2, Profile.loadout() if Profile.has_character() else {})
		_you.visible = false
	else:
		_gone = 690.0
		_swing = 0.0
		_key.position = KEY_AT
		_key.rotation = Vector3.ZERO
		_scatter()
	_thief.visible = false
	add_child(_thief)
	_set_hands()

func play(on: Node, how: String) -> Cinema:
	var bent := Toy.world_bends      # over a menu it is off, and must stay off: a toy box is far from the middle
	Toy.set_world_bend(false)
	var shots := []
	for line in Story.lines(_page, how):
		var act: String = line[2].trim_prefix("*")
		var shot := {"time": Story.seconds(line[1]), "from": _view(VIEWS[act][0]), "to": _view(VIEWS[act][1]), "do": Callable(self, "_act_" + act)}
		if line[1] != "":
			shot.say = [line[0], line[1]]
		if Story.data().cards.has(act):
			shot.card = Story.data().cards[act]
			shot.time = 3.6
		shots.append(shot)
	var film := Cinema.play(on, shots)
	film._camera.environment = _air
	film.done.connect(func(_skipped): Toy.set_world_bend(bent))
	return film

func _view(view: Array) -> Array: return [to_global(view[0]), to_global(view[1]), view[2]]

func _process(delta: float) -> void:
	_time += delta
	_swing = move_toward(_swing, _beat, delta * 0.45)
	_pendulum.rotation.z = sin(_time * 3.1) * 0.3 * _swing
	var before := _gone
	_gone += delta * _beat * 1.0
	if _beat > 0.0 and int(before) != int(_gone):
		_set_hands()
	if _turning > 0.0:
		_key.rotate_object_local(Vector3.UP, delta * _turning)

## Pointing into the clock, a quarter turned, so its rings can be seen.
static func _in_lock() -> Basis: return Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.7)

## The hands move minute by minute, with a little kick.
func _set_hands() -> void:
	var minute := floorf(_gone)
	var tw := create_tween().set_parallel()
	tw.tween_property(_long, "rotation:z", -minute / 60.0 * TAU, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_short, "rotation:z", -minute / 720.0 * TAU, 0.18)

# --- Building ---------------------------------------------------------------------------------------------

func _build_air() -> void:
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = NIGHT
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ambient_light_color = Color("7a72d8")
	_air.ambient_light_energy = 0.5
	_air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_air.glow_enabled = true
	_air.glow_intensity = 0.45
	_air.glow_bloom = 0.03
	_moon.rotation_degrees = Vector3(-42, -48, 0)
	_moon.light_color = Color("a9c0ff")
	_moon.light_energy = 0.55
	_moon.shadow_enabled = Settings.get_value("shadows") > 0
	_moon.directional_shadow_max_distance = 45.0
	_front.rotation_degrees = Vector3(-16, 14, 0)
	_front.light_color = Color("ffd9a0")
	_front.light_energy = 0.3
	_lamp.position = Vector3(1.5, 6.2, 4.4)
	_lamp.light_color = Color("ffc67a")
	_lamp.light_energy = 2.4
	_lamp.omni_range = 15.0
	_lamp.omni_attenuation = 0.8
	for light: Node3D in [_moon, _front, _lamp]:
		add_child(light)

func _build_room() -> void:
	StoryProps.put(self, "room", func(kit: HauntedKit):
		var wall := Color("5a4386")
		for i in 48:
			kit.box(Vector3(1.32, 17, 0.3), wall.lightened(0.05) if i % 2 else wall.darkened(0.05), Vector3((i - 23.5) * 1.3, 8.4, -7.6))
		kit.box(Vector3(62, 1.1, 0.4), Color("8a5a3c"), Vector3(0, 0.5, -7.4))
		kit.box(Vector3(62, 0.2, 0.5), Color("a8703f"), Vector3(0, 1.1, -7.35))
		for i in 18:      # floorboards
			kit.box(Vector3(62, 0.3, 1.5), Color("8c5a38").lightened(0.05 * (i % 3)), Vector3(0, -0.15, -7.0 + i * 1.52)), Vector3.ZERO, 0.0)
	StoryProps.put(self, "things", func(kit: HauntedKit):
		# A window with a round top; its panes are added below, they shine.
		kit.box(Vector3(4.3, 0.35, 1.3), Color("a8703f"), WINDOW + Vector3(0, -2.15, 0.35))
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.3, 4.2, 0.4), Color("a8703f"), WINDOW + Vector3(side * 1.75, 0, 0))
		kit.box(Vector3(3.8, 0.3, 0.4), Color("a8703f"), WINDOW + Vector3(0, 2.0, 0))
		kit.box(Vector3(0.16, 4.0, 0.2), Color("a8703f"), WINDOW)
		kit.box(Vector3(3.4, 0.16, 0.2), Color("a8703f"), WINDOW + Vector3(0, 0.3, 0))
		for side: float in [-1.0, 1.0]:      # curtains
			for i in 3:
				kit.tube(0.36, 0.22, 4.7, Color("b8455f").darkened(0.08 * (i % 2)), WINDOW + Vector3(side * (2.0 + i * 0.42), -0.1, 0.3))
		kit.tube(0.1, 0.1, 6.6, StoryProps.BRASS, WINDOW + Vector3(0, 2.4, 0.35), Vector3(0, 0, PI / 2))
		# Building blocks, a ball and a drum, left lying about.
		for block in [[Vector3(-9.2, 0.6, -3.6), "e2574c", 0.3], [Vector3(-10.6, 0.6, -3.2), "2bb8ae", -0.2], [Vector3(-9.9, 1.75, -3.4), "ffc53d", 0.6]]:
			kit.box(Vector3.ONE * 1.15, Color(block[1]), block[0], Vector3(0, block[2], 0))
		kit.ball(0.9, Color("fff0d2"), Vector3(-6.6, 0.9, -4.6))
		kit.ring(0.88, 0.09, Color("e2574c"), Vector3(-6.6, 0.9, -4.6), Vector3(0.5, 0, 0.4))
		kit.tube(1.0, 1.0, 1.1, Color("e2574c"), Vector3(5.4, 0.55, -4.9))
		for y: float in [0.1, 1.05]:
			kit.ring(1.0, 0.09, StoryProps.BRASS, Vector3(5.4, y, -4.9))
		kit.tube(0.95, 0.95, 0.05, Color("fff0d2"), Vector3(5.4, 1.13, -4.9)))
	_shine(ShopKit.box(Vector3(3.4, 4.0, 0.05)), Color("8fb0ff"), 0.55, WINDOW + Vector3(0, 0, -0.45))
	_shine(ShopKit.ball(0.55), Color("fff6d8"), 1.0, WINDOW + Vector3(0.75, 1.0, -0.42), Vector3(1, 1, 0.1))

func _shine(mesh: Mesh, color: Color, glow: float, pos: Vector3, size := Vector3.ONE) -> MeshInstance3D:
	var node := ShopKit.put(self, mesh, ShopKit.hard(color, 0.0, glow), pos, Vector3.ZERO, size)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _build_clock() -> void:
	var up := Vector3(PI / 2, 0, 0)
	StoryProps.put(self, "clock", func(kit: HauntedKit):
		var wood := Color("7a4630")
		var light := Color("a8663c")
		kit.box(Vector3(6.4, 1.2, 2.2), wood, Vector3(0, 0.6, -6.6))
		kit.box(Vector3(6.8, 0.25, 2.4), light, Vector3(0, 1.25, -6.6))
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.75, 3.8, 1.9), light, Vector3(side * 2.1, 3.1, -6.7))
			kit.tube(0.2, 0.2, 3.6, StoryProps.BRASS, Vector3(side * 2.1, 3.1, -5.65))
			kit.ball(0.42, StoryProps.BRASS, Vector3(side * 2.75, 11.0, -6.4))
			kit.ball(0.17, StoryProps.BRASS, Vector3(side * 2.75, 11.5, -6.4))
		kit.box(Vector3(3.6, 3.8, 0.3), Color("3b2140"), Vector3(0, 3.1, -7.2))
		kit.box(Vector3(6.6, 5.9, 1.7), wood, Vector3(0, 7.7, -6.95))
		kit.box(Vector3(7.0, 0.35, 2.1), light, Vector3(0, 4.85, -6.85))
		kit.box(Vector3(7.0, 0.35, 2.1), light, Vector3(0, 10.6, -6.85))
		kit.tube(2.6, 1.0, 1.1, wood, Vector3(0, 11.3, -6.8), Vector3.ZERO, Vector3(1, 1, 0.4))
		kit.ball(0.5, StoryProps.BRASS, Vector3(0, 12.2, -6.7))
		kit.ring(FACE, 0.24, StoryProps.BRASS, DIAL + Vector3(0, 0, -0.02), up))
	_dial = ShaderMaterial.new()
	_dial.shader = Toy.TOY
	_dial.set_shader_parameter("tint", Color("fff0cf"))
	_dial.set_shader_parameter("glow", 0.12)
	ShopKit.put(self, ShopKit.rod(FACE, FACE, 0.12), _dial, DIAL + Vector3(0, 0, -0.1), up)
	StoryProps.put(self, "dial", func(kit: HauntedKit):
		for i in 12:
			var way := Vector3(sin(i * TAU / 12.0), cos(i * TAU / 12.0), 0)
			var big := i % 3 == 0
			kit.box(Vector3(0.22 if big else 0.13, 0.56 if big else 0.32, 0.08), StoryProps.INK, way * 2.16, Vector3(0, 0, -i * TAU / 12.0))
		kit.ring(0.32, 0.07, StoryProps.BRASS, Vector3(0, 0, 0.04), up)
		kit.tube(0.2, 0.2, 0.06, StoryProps.INK, Vector3(0, 0, 0.1), up), DIAL, 0.0)
	for hand in [[_long, 1.95, 0.09, "hand_long"], [_short, 1.3, 0.14, "hand_short"]]:
		hand[0].position = DIAL + Vector3(0, 0, 0.12 if hand[0] == _short else 0.2)
		add_child(hand[0])
		StoryProps.put(hand[0], hand[3], func(kit: HauntedKit):
			kit.box(Vector3(hand[2] * 2.0, hand[1], 0.05), StoryProps.INK, Vector3(0, hand[1] / 2.0 + 0.2, 0))
			kit.ball(hand[2] * 2.2, StoryProps.INK, Vector3(0, hand[1] * 0.78, 0), Vector3(1, 1.3, 0.2))
			kit.ring(0.27, 0.07, StoryProps.INK, Vector3.ZERO, up), Vector3.ZERO, 0.0)
	_pendulum.position = Vector3(0, 4.6, -6.3)
	add_child(_pendulum)
	StoryProps.put(_pendulum, "pendulum", func(kit: HauntedKit):
		kit.tube(0.06, 0.06, 2.3, StoryProps.BRASS, Vector3(0, -1.15, 0))
		kit.tube(0.62, 0.62, 0.16, StoryProps.BRASS, Vector3(0, -2.4, 0), up)
		kit.ring(0.6, 0.08, StoryProps.DEEP, Vector3(0, -2.4, 0.05), up))

func _build_counter() -> void:
	StoryProps.put(self, "counter", func(kit: HauntedKit):
		var y := ShopStall.COUNTER
		kit.box(Vector3(7.6, 0.18, 1.8), Color("d08b4c"), Vector3(1.5, y - 0.09, 1.85))
		kit.box(Vector3(7.2, y - 0.18, 1.4), Color("8f5230"), Vector3(1.5, (y - 0.18) / 2.0, 1.75))
		for i in 10:
			kit.box(Vector3(0.76, 0.34, 0.06), Color("c8463f") if i % 2 else Color("f0dcae"), Vector3(-1.92 + i * 0.76, y - 0.35, 2.76)))
	var stall := Node3D.new()
	stall.position = COUNTER_AT
	add_child(stall)
	stall.add_child(tic)
	tic.position = TIC - COUNTER_AT
	tic.scale = Vector3.ONE * 1.14

func _build_shelf() -> void:
	StoryProps.put(self, "shelf", func(kit: HauntedKit):
		kit.box(Vector3(12.2, 0.3, 2.8), Color("a8663c"), SHELF - Vector3(0, 0.15, 0))
		for x: float in [-5.4, 0.0, 5.4]:
			kit.box(Vector3(0.4, 2.3, 2.2), Color("7a4630"), SHELF + Vector3(x, -1.4, 0)))
	for i in Story.key_worlds().size():
		StoryProps.globe(self, Story.key_worlds()[i], _globe_spot(i))

func _globe_spot(i: int) -> Vector3: return SHELF + Vector3((i - 2) * 2.35, 0, 0.1 if i % 2 else -0.15)

func _toy(at: Vector3, yaw: float, loadout: Dictionary) -> CharacterVisual:
	var toy := CharacterVisual.new()
	add_child(toy)
	toy.setup_hero(Loadout.clean(loadout))
	toy.position = at
	toy.rotation.y = yaw
	toy.loop("Idle")
	return toy

# --- The opening -------------------------------------------------------------------------------------------

func _tween() -> Tween: return create_tween().set_parallel()

func _act_shop() -> void: pass

func _act_dance() -> void:
	for i in _toys.size():
		_toys[i].loop("Cheer", 0.9 + i * 0.12)

## A round back, an arm held out, and no more to see than that.
func _act_shadow() -> void:
	_shape = _shadow(DIAL + Vector3(-7.4, -1.6, 0.42))
	_tween().tween_property(_shape, "position:x", -0.4, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween().tween_property(_lamp, "light_energy", 1.2, 2.4)

func _shadow(at: Vector3) -> Node3D:
	var outline := Curve2D.new()      # a cloak, and an arm that holds something out
	for one in [[-2.0, -5.0, 0.0, 0.0], [-1.7, -0.5, 0.0, 0.7], [-0.95, 0.55, 0.35, 0.08], [-0.5, 0.75, 0.05, 0.12], [-0.72, 1.5, 0.0, 0.45], [0.0, 2.3, 0.4, 0.0], [0.72, 1.5, 0.0, -0.45], [0.5, 0.75, 0.05, -0.12],
			[1.0, 0.5, 0.35, -0.1], [2.5, 1.55, 0.15, 0.12], [2.95, 1.75, 0.12, -0.1], [2.8, 1.4, -0.15, -0.15], [1.55, -0.45, -0.1, -0.3], [1.9, -5.0, 0.0, 0.0]]:
		outline.add_point(Vector2(one[0], one[1]), -Vector2(one[2], one[3]), Vector2(one[2], one[3]))
	var points := outline.tessellate(4)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(points):
		st.set_color(Color.WHITE)
		st.add_vertex(Vector3(points[i].x, points[i].y, 0))
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = Toy.flat(Color(NIGHT.darkened(0.3), 0.85))
	node.material_override.render_priority = 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	add_child(node)
	return node

func _act_stop() -> void:
	_beat = 0.0
	Sound.play("gate_close")
	if _shape:
		_tween().tween_property(_shape, "position:x", 8.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween().tween_callback(_shape.hide).set_delay(1.8)
	var tw := create_tween()
	for angle: float in [0.05, -0.04, 0.03, -0.015, 0.0]:
		tw.tween_property(_long, "rotation:z", -floorf(_gone) / 60.0 * TAU + angle, 0.16)
	_tween().tween_property(_dial, "shader_parameter/glow", 0.0, 1.4)

func _act_slump() -> void:
	for i in _toys.size():
		var toy := _toys[i]
		var tw := create_tween()
		tw.tween_interval(0.25 + i * 0.75)
		tw.tween_callback(func():
			toy.loop("Idle")
			toy.life.keep_face("sleepy"))
		tw.tween_interval(0.15)
		tw.tween_property(toy.anim, "speed_scale", 0.0, 0.7)
		tw.parallel().tween_property(toy, "key_speed", 0.0, 0.7)
		tw.parallel().tween_property(toy, "rotation:x", 0.34, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func _act_break() -> void:
	_tween().tween_property(_lamp, "light_energy", 2.0, 0.5)
	await _wait(0.8)
	if not is_inside_tree():
		return
	Fx.star(self, to_global(_key.position), 5.0, StoryProps.BRASS)
	Sound.play("chest_open")
	var i := 0
	for which in _parts:
		var part: Node3D = _parts[which]
		part.reparent(self)
		var from := part.position
		var to := _globe_spot(i) + Vector3(0, 1.6, 0)
		var out := from + Vector3([-3.0, 1.2, 3.4, -1.5, 1.2][i], [0.8, 2.3, -0.6, -2.4, -1.9][i], 2.6)
		var tw := create_tween()
		tw.tween_property(part, "position", out, 0.9).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(part, "rotation", Vector3(1.4 + i, 2.1 * i, 0.8), 2.4)
		tw.tween_interval(1.4 + i * 0.1)
		tw.tween_property(part, "position", to + Vector3(-4.0, 6.0, 5.0), 0.6)
		i += 1

func _act_globes() -> void:
	_tween().tween_property(_lamp, "position", SHELF + Vector3(-1.0, 4.6, 5.0), 0.1)
	var i := 0
	for which in _parts:
		var part: Node3D = _parts[which]
		if part.get_parent() != self:
			part.reparent(self)
		var to := _globe_spot(i) + Vector3(0, 1.5, 0)
		var tw := create_tween()
		tw.tween_property(part, "position", to + Vector3(-2.0 - i * 0.4, 6.0, 1.0), 0.0)
		tw.tween_interval(0.15 + i * 0.36)
		tw.tween_property(part, "position", to, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(part, "scale", Vector3.ONE * 0.3, 0.5)
		tw.tween_callback(func():
			part.visible = false
			Fx.star(self, to_global(to + Vector3(0, 0, 1.1)), 1.8, StoryProps.BRASS))
		i += 1
	# Somebody small, with a long beak, was about that night.
	_thief.visible = true
	_thief.position = SHELF + Vector3(7.6, 0, -1.9)
	_thief.rotation.y = -PI / 2
	_thief.scale = Vector3.ONE * 1.15
	_thief.loop("Walking_D_Skeletons")
	_thief.waddle = 0.6
	_tween().tween_property(_thief, "position:x", SHELF.x - 2.0, 4.4).set_delay(0.8)

func _act_you() -> void:
	_lamp.position = Vector3(1.6, 5.0, 9.0)
	_tween().tween_property(_lamp, "light_energy", 3.0, 0.8)
	_you.visible = true
	_you.squash(1.6)
	_you.rotation.y = 0.2
	_you.feel("joy", 3.0)
	_you.once("Cheer", 1.6)
	Fx.sparkle(self, _you.global_position + Vector3.UP, StoryProps.BRASS)

func _act_title() -> void: _you.loop("Idle")

# --- The cliffhanger ---------------------------------------------------------------------------------------------

const LAID := {"handle": [Vector3(-1.1, 0.16, 0.35), Vector3(-PI / 2, 0, 0.3)], "stem": [Vector3(0.5, 0.18, 0.55), Vector3(0, 0, PI / 2)],
	"teeth": [Vector3(1.7, 0.12, 0.1), Vector3(-PI / 2, 0, 0)], "collar": [Vector3(0.45, 0.1, -0.3), Vector3.ZERO], "heart": [Vector3(2.6, 0.12, 0.45), Vector3(-PI / 2, 0, 0)]}

func _scatter() -> void:
	for which in _parts:
		var part: Node3D = _parts[which]
		part.position = LAID[which][0] + Vector3(0, ShopStall.COUNTER - KEY_AT.y, 0)
		part.rotation = LAID[which][1]

func _act_pieces() -> void: tic.act("look")

func _act_join() -> void:
	var i := 0
	for which in ["teeth", "stem", "collar", "heart", "handle"]:
		var part: Node3D = _parts[which]
		var tw := create_tween()
		tw.tween_interval(i * 0.22)
		tw.tween_property(part, "position", StoryProps.SPOTS[which] + Vector3(sin(i * 2.4) * 1.1, 0.5, cos(i * 2.4) * 0.6), 0.6).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(part, "rotation", Vector3.ZERO, 0.6)
		tw.tween_property(part, "position", StoryProps.SPOTS[which], 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		i += 1
	await _wait(1.75)
	if is_inside_tree():
		Fx.star(self, to_global(KEY_AT + Vector3(0, 1.9, 0.4)), 5.0, StoryProps.BRASS)
		Sound.play("item_rare")
		_turning = 0.9

func _act_glow() -> void:
	tic.act("look")
	_tween().tween_property(_lamp, "light_energy", 3.0, 1.0)

func _act_turn() -> void:
	_turning = 0.0
	var tw := create_tween()
	tw.tween_property(_key, "position", DIAL + Vector3(0, 0, 4.4), 0.01)
	tw.parallel().tween_callback(func(): _key.basis = _in_lock())
	tw.tween_property(_key, "position", DIAL + KEYHOLE, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): Sound.play("room_wait"))
	tw.tween_interval(0.25)
	tw.tween_callback(func(): _turning = 1.6)

## One tick, the wrong way round.
func _act_tick() -> void:
	_turning = 0.0
	_key.visible = false      # it has gone all the way in
	await _wait(1.0)
	if is_inside_tree():
		_gone -= 1.0
		_set_hands()
		Sound.play("gate_close")

func _act_behind() -> void:
	if _shape:
		return
	_tween().tween_property(_lamp, "light_energy", 0.5, 1.0)
	_tween().tween_property(_dial, "shader_parameter/glow", 0.9, 1.4)
	_shape = _shadow(DIAL + Vector3(0.2, -4.6, 0.06))
	_shape.scale = Vector3(0.62, 0.62, 1)
	_tween().tween_property(_shape, "position:y", DIAL.y - 1.1, 4.0).set_trans(Tween.TRANS_SINE)

func _act_mask() -> void:
	_shape.visible = false
	_lamp.position = WINDOW + Vector3(3.0, 1.0, 5.0)
	_lamp.light_energy = 1.6
	_thief.visible = true
	_thief.position = WINDOW + Vector3(0.1, -1.96, 0.35)
	_thief.rotation.y = PI + 0.25
	_thief.loop("Idle")
	var look: RivalLook = _thief.get_meta("look")
	look.scissors.visible = false
	look.mask.reparent(FoeLook.on_bone(_thief, "handslot.r"), false)
	look.mask.position = Vector3(0, -0.35, 0.05)
	look.mask.rotation = Vector3(0, PI / 2, 0)
	look.mask.scale = Vector3.ONE * 0.85

func _act_away() -> void:
	_lamp.position = Vector3(1.5, 4.6, 6.4)
	_lamp.light_energy = 2.0
	tic.act("rare")

func _act_dark() -> void:
	_thief.visible = false
	tic.act("hide")
	await _wait(0.5)
	if is_inside_tree():
		Sound.play("gate_close")
		_tween().tween_property(_lamp, "light_energy", 0.0, 0.15)
		_tween().tween_property(_front, "light_energy", 0.0, 0.15)
		_tween().tween_property(_moon, "light_energy", 0.16, 0.15)
		_tween().tween_property(_air, "ambient_light_energy", 0.22, 0.15)
		_tween().tween_property(_dial, "shader_parameter/glow", 0.35, 0.8)

func _wait(seconds: float) -> Signal: return get_tree().create_timer(seconds, true, false, true).timeout
