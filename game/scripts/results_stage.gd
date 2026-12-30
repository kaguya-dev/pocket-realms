class_name ResultsStage
extends Control
## The little theatre at the end of a mission: the party's own toys on a stage, the star of the round in
## front, everybody with the title they got. It is its own small 3D world, built while the mission loads
## so that opening it costs nothing.

const GAP := 1.72              ## metres between friends
const HALL := Color("2a1838")
const OPENS := 0.9             ## seconds the curtain takes
## What a title looks like when its owner shows it. Emotes that no longer exist are skipped.
const SHOWS := {"goblin": "cheer", "angel": "wave", "fall": "laugh", "nap": "sleep", "crates": "flex", "chests": "cheer", "boss": "flex", "kills": "clap",
	"heavy": "flex", "roll": "dance", "dodge": "laugh", "doctor": "wave", "show": "dance", "gadget": "cheer", "snack": "clap", "brave": "flex", "spend": "wave",
	"walk": "wave", "mascot": "dance", "mystery": "laugh"}
## How the star of each class stands: a move, stopped at its best moment, and how far it turns.
const POSES := {"guard": ["1H_Melee_Attack_Chop", 0.3, 0.3], "brawler": ["2H_Melee_Attack_Chop", 0.32, -0.3], "tinker": ["Spellcast_Raise", 0.6, 0.1], "puppet": ["Dualwield_Melee_Attack_Stab", 0.3, 0.35],
	"engineer": ["Cheer", 0.5, -0.15], "archer": ["Cheer", 0.5, 0.15]}
const LENS := 30.0
const SIGN_LOW := 0.8          ## share of a sign that hangs lower than the feet
const SAD := ["Sit_Floor_Idle", "Lie_Idle", "Sit_Floor_Idle"]

var view := SubViewport.new()
var cam := Camera3D.new()
var _set := Node3D.new()       ## everything that is built, and the toys
var free := 1.0                ## share of the width, from the left, that is not covered

var held := false              ## the photo mode moves the camera

var _toys := {}                ## slot -> {visual, key}
var _spots := {}               ## slot -> where it stands
var _high := {}                ## slot -> true: stands behind the star, so its sign hangs over it
var _plates := {}              ## slot -> Control
var _star := -1
var _won := true
var _picture := TextureRect.new()
var _halves: Array[Node3D] = []
var _sun := DirectionalLight3D.new()
var _spot := SpotLight3D.new()
var _env := Environment.new()
var _riser: Node3D
var _drum: Node3D
var _trophy: Node3D
var _time := 0.0
var _next_show := {}           ## slot -> when that toy shows off again
var _awards := {}
var _now := {}                 ## the camera: {x, y, tall}
var _goal := {}
var _built := false
var _frame := FilmFrame.new()
var _all_toys := FilmBody.new(toys)

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.add_child(_set)
	for one in [cam, _sun, _spot]:      # they go with the stage, also when nobody ever sees it
		_set.add_child(one)
	add_child(view)
	_picture.texture = view.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)

# --- Building ahead ----------------------------------------------------------------------------

## A bit per frame, while the iris is still shut. `look` draws everything once, for the graphics driver.
func prepare(look := true) -> void:
	var tree := get_tree()
	_build_set()
	_fit()
	await tree.process_frame
	for id in Net.players.keys():
		if not is_inside_tree():
			return
		if Net.players.has(id):
			_make_toy(Net.players[id])
			await tree.process_frame
	if look and is_inside_tree():
		_place_toys(_order(-1))
		_jump()
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 3:
			await tree.process_frame
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_sleep(not visible)

## Nobody on the stage moves or costs anything until the curtain opens.
func _sleep(on: bool) -> void:
	for slot in _toys:
		_toys[slot].visual.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

func _build_set() -> void:
	if _built:
		return
	_built = true
	var tint := Color(LobbyMirror.COLORS.get(Net.mission.world, "9fc4c0"))
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = HALL
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("c9b8f0")
	_env.ambient_light_energy = 0.75
	cam.environment = _env
	cam.fov = LENS
	_sun.rotation_degrees = Vector3(-38, 28, 0)
	_sun.light_color = Color("fff0d2")
	_sun.shadow_enabled = Settings.get_value("shadows") > 0
	_sun.directional_shadow_max_distance = 40.0
	_spot.position = Vector3(0, 7.5, 6.0)
	_spot.rotation_degrees = Vector3(-55, 0, 0)
	_spot.spot_range = 16.0
	_spot.spot_angle = 32.0                 # far wider than it shines: a narrow one is cut off in squares on PCs
	_spot.spot_angle_attenuation = 7.0
	_spot.light_color = Color("ffe9b0")
	_floor(tint)
	_backdrop(tint)
	_curtains()
	_riser = Node3D.new()
	_set.add_child(_riser)
	LevelKit.new().lathe([[1.25, 0.0, Color("a8602f")], [1.25, 1.35, Color("c98243")], [1.32, 1.4, Color("ffc53d")], [1.32, 1.52, Color("e8b06c")], [1.1, 1.55, Color("e8b06c")], [0.0, 1.55, Color("e8b06c")]], 24).node(_riser)
	_drum = Node3D.new()
	_set.add_child(_drum)
	var skin := LevelKit.new().lathe([[1.12, 0.0, Color("ffc53d")], [1.12, 0.09, Color("e2574c")], [1.02, 0.12, Color("e2574c")], [1.02, 0.38, Color("ffc53d")], [1.12, 0.41, Color("ffc53d")], [1.12, 0.5, Color("fff0d2")], [1.0, 0.52, Color("fff6e4")], [0.0, 0.52, Color("fff6e4")]], 28)
	for i in 14:
		var a := TAU * i / 14.0
		skin.ball(0.055, Vector3(sin(a) * 1.03, 0.25, cos(a) * 1.03), Color("fff0d2"), 8)
	skin.node(_drum)
	_trophy = Node3D.new()
	_set.add_child(_trophy)

func _floor(tint: Color) -> void:
	var kit := LevelKit.new()
	var tones := [Color("c98243"), Color("bb7438"), Color("d08b4c"), Color("c07a3d")]
	for i in 18:
		kit.box(Vector3(1.18, 0.5, 9.0), Vector3(-10.2 + i * 1.2, -0.25, -0.4), tones[i * 7 % 4], 0.03)
	kit.box(Vector3(22, 0.26, 0.4), Vector3(0, -0.13, 4.2), Color("ffc53d"), 0.06)
	kit.box(Vector3(22, 3.0, 0.3), Vector3(0, -1.7, 4.15), Color("6b2f4a"), 0.05)
	for i in 23:      # the front of the stage, stitched like a quilt
		kit.box(Vector3(0.1, 2.6, 0.08), Vector3(-11 + i, -1.7, 4.33), Color("8c4560"), 0.02)
	kit.node(_set)
	# A round carpet in the colours of the world they come from.
	LevelKit.new().lathe([[4.9, 0.02, tint.darkened(0.28)], [4.65, 0.035, tint.darkened(0.28)], [4.65, 0.036, tint], [4.2, 0.04, tint], [4.2, 0.041, tint.lightened(0.35)], [0.0, 0.045, tint.lightened(0.35)]], 48, Vector3.ZERO, Vector3(1.25, 1, 0.62)).node(_set)
	var bulbs := LevelKit.new()      # small footlights in brass cups
	var cups := LevelKit.new()
	for i in 12:
		var at := Vector3(-6.05 + i * 1.1, 0.0, 4.2)
		cups.lathe([[0.13, 0.0, Color("8a5a2b")], [0.15, 0.03, Color("c98a3a")], [0.11, 0.07, Color("c98a3a")], [0.0, 0.07, Color("c98a3a")]], 20, at)
		bulbs.ball(0.105, at + Vector3.UP * 0.13, Color("ffc868"), 20)
	cups.node(_set)
	bulbs.node(_set, Vector3.ZERO, LevelKit.tinted(false, 0.0, 0.35))

## Rays in the colour of the world, like the back of a toy theatre, and paper hills.
func _backdrop(tint: Color) -> void:
	var kit := LevelKit.new()
	var middle := Vector3(0, 2.6, -5.0)
	for i in 28:
		var a := TAU * i / 28.0
		var b := TAU * (i + 1) / 28.0
		kit.tri(middle, middle + Vector3(cos(a), sin(a), 0) * 17.0, middle + Vector3(cos(b), sin(b), 0) * 17.0, tint.lightened(0.28) if i % 2 else tint.lightened(0.08), Vector3.BACK)
	kit.node(_set, Vector3.ZERO, LevelKit.tinted(false, 0.0, 0.25, 0.0))
	var hills := LevelKit.new()
	for row in 2:
		var color := tint.darkened(0.16 + 0.14 * row)
		for i in 11:
			hills.lathe([[1.9, 0.0, color], [1.75, 0.7, color], [1.2, 1.35, color], [0.45, 1.7, color], [0.0, 1.75, color]], 14, Vector3(-10.5 + i * 2.1 + row, 0.0, -4.7 + row * 0.5), Vector3(1.0, 1.35 - 0.45 * row + 0.25 * sin(i * 2.3), 0.12))
	hills.node(_set)
	var flags := LevelKit.new()
	for line in 2:
		for i in 17:
			var x := -8.0 + i
			var y := 6.1 + 0.055 * pow(absf(x) - 4.0, 2.0) * 0.5 - line * 0.0 + 0.35 * cos(x * 1.1)
			var color: Color = GameData.SLOT_COLORS[(i + line * 3) % GameData.SLOT_COLORS.size()]
			var at := Vector3(x + line * 0.5, y + line * 0.7, -3.6 + line * 0.7)
			flags.tri(at + Vector3(-0.36, 0, 0), at + Vector3(0.36, 0, 0), at + Vector3(0, -0.78, 0.05), color, Vector3.BACK)
			flags.box(Vector3(1.04, 0.05, 0.05), at, Color("fff0d2"), 0.01)
	flags.node(_set).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # they would hang on the painted sky

func _curtains() -> void:
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = Vector3(side * 9.2, 0.0, 3.4)
		_set.add_child(half)
		_halves.append(half)
		LevelKit.place(half, _cloth(9.25, 9.4, 20, -side))
	var top := LevelKit.new()
	for i in 13:
		var x := -9.6 + i * 1.6
		var steps := 8
		for j in steps:
			var a := x - 0.8 + 1.6 * j / steps
			var b := x - 0.8 + 1.6 * (j + 1) / steps
			var deep := func(p: float) -> float: return 1.0 + 0.75 * sqrt(maxf(1.0 - pow((p - x) / 0.8, 2.0), 0.0))
			var z := func(p: float) -> float: return 3.95 + 0.12 * cos((p - x) / 0.8 * PI / 2.0)
			var shade := Color("d9405c") if j % 2 else Color("c93450")
			top.quad(Vector3(a, 8.8, z.call(a)), Vector3(b, 8.8, z.call(b)), Vector3(b, 7.6 - deep.call(b), z.call(b)), Vector3(a, 7.6 - deep.call(a), z.call(a)), shade, Vector3.BACK)
			top.quad(Vector3(a, 7.6 - deep.call(a), z.call(a) + 0.03), Vector3(b, 7.6 - deep.call(b), z.call(b) + 0.03), Vector3(b, 7.42 - deep.call(b), z.call(b) + 0.03), Vector3(a, 7.42 - deep.call(a), z.call(a) + 0.03), Color("ffc53d"), Vector3.BACK)
	top.node(_set)

## Half a curtain that hangs from its outer edge in folds, with a gold hem.
static func _cloth(wide: float, tall: float, folds: int, way: float) -> Mesh:
	var kit := LevelKit.new()
	var steps := folds * 6
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		var za := sin(a * folds * TAU) * 0.2
		var zb := sin(b * folds * TAU) * 0.2
		var shade := Color("d9405c").darkened(0.12 - 0.12 * sin((a + b) / 2.0 * folds * TAU))
		var top_a := Vector3(a * wide * way, tall, za)
		var top_b := Vector3(b * wide * way, tall, zb)
		kit.quad(top_a, top_b, Vector3(top_b.x, 0.35, zb), Vector3(top_a.x, 0.35, za), shade, Vector3.BACK)
		kit.quad(Vector3(top_a.x, 0.35, za), Vector3(top_b.x, 0.35, zb), Vector3(top_b.x, 0.05, zb), Vector3(top_a.x, 0.05, za), Color("ffc53d"), Vector3.BACK)
	return kit.mesh()

func _make_toy(info: Dictionary) -> void:
	var slot := int(info.slot)
	var key := LobbyStage.toy_key(info.loadout)
	if _toys.has(slot):
		if _toys[slot].key == key:
			return
		_toys[slot].visual.queue_free()
	var visual := CharacterVisual.new()
	_set.add_child(visual)
	visual.setup_hero(info.loadout)
	visual.loop("Idle")
	_toys[slot] = {"visual": visual, "key": key, "class": info.loadout["class"]}

# --- Who stands where ----------------------------------------------------------------------------

## Slots of the party, the star first.
func _order(star: int) -> Array:
	var slots: Array = Net.players.values().map(func(p): return int(p.slot))
	slots.sort()
	if star in slots:
		slots.erase(star)
		slots.push_front(star)
	return slots

## The star in front, friends to both sides, and an odd one on a box behind, in the gap beside the star.
func _place_toys(order: Array) -> void:
	_spots.clear()
	_high.clear()
	var friends := order.slice(1)
	var behind: int = friends.pop_back() if friends.size() in [3, 5] else -1
	var shift := -0.95 if friends.size() == 1 else 0.0
	_drum.visible = _won
	_riser.visible = behind != -1
	_spots[order[0]] = Vector3(shift, 0.52 if _won else 0.04, 1.5)
	_drum.position = Vector3(shift, 0.0, 1.5)
	for i in friends.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var step := i / 2
		_spots[friends[i]] = Vector3(shift + side * (1.95 + step * GAP), 0.04, 0.7 - step * 0.45)
	if behind != -1:
		_spots[behind] = Vector3(-1.05, 1.55, -1.9)
		_high[behind] = true
		_riser.position = Vector3(-1.05, 0, -1.9)
	for slot in _toys:
		var visual: CharacterVisual = _toys[slot].visual
		visual.visible = _spots.has(slot)
		if _spots.has(slot):
			visual.position = _spots[slot]
			visual.rotation.y = -_spots[slot].x * 0.06
	var half: float = 0.0
	for slot in _spots:
		half = maxf(half, absf(_spots[slot].x - shift))
	_goal = {"x": shift + (0.95 if friends.size() == 1 else 0.0), "wide": (half + (1.6 if friends.size() != 1 else 0.6)) * 2.0, "high": behind != -1}

# --- The show --------------------------------------------------------------------------------------

## Dresses the stage for this ending. Call before showing it.
func open(victory: bool, state: Dictionary) -> void:
	_won = victory
	_awards = state.get("awards", {})
	_star = int(state.get("star", -1))
	_build_set()
	for id in Net.players:
		_make_toy(Net.players[id])
	var order := _order(_star)
	_star = order[0] if order else -1
	visible = true
	_sleep(false)
	_place_toys(order)
	_light(victory)
	_hang_trophy(victory)
	_jump()
	Toy.set_world_bend(false)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in order.size():
		var toy: Dictionary = _toys[order[i]]
		if victory:
			toy.visual.once("Cheer", 1.6 + 0.15 * i)
			toy.visual.life.keep_face("joy")
			_next_show[order[i]] = 2.6 + i * 1.7
		else:
			toy.visual._busy = false
			toy.visual.loop(SAD[i % SAD.size()])
			toy.visual.key_speed = 0.06
			toy.visual.life.keep_face(["worried", "asleep", "sleepy"][i % 3])
	for i in _halves.size():
		_halves[i].scale.x = 1.0
		create_tween().tween_property(_halves[i], "scale:x", 0.17, OPENS).set_delay(0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _light(victory: bool) -> void:
	_sun.light_energy = 1.05 if victory else 0.4
	_sun.light_color = Color("fff0d2") if victory else Color("9fb4ff")
	_env.ambient_light_energy = 0.75 if victory else 0.62
	_spot.light_energy = 3.0 if victory else 0.0
	_spot.position.x = _spots.get(_star, Vector3.ZERO).x
	if victory and DisplayServer.get_name() != "headless":
		_confetti()

func _confetti() -> void:
	var bits := CPUParticles3D.new()
	bits.amount = 60
	bits.lifetime = 5.0
	bits.preprocess = 0.5
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(5.5, 0.2, 2.0)
	bits.position = Vector3(0, 7.4, 0.6)
	bits.direction = Vector3.DOWN
	bits.gravity = Vector3(0, -0.5, 0)
	bits.initial_velocity_min = 0.7
	bits.initial_velocity_max = 1.4
	bits.angular_velocity_max = 220.0
	bits.particle_flag_rotate_y = true
	bits.scale_amount_min = 0.7
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paper := QuadMesh.new()
	paper.size = Vector2(0.13, 0.09)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.material = paint
	bits.mesh = paper
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray(Mission.CONFETTI)
	bits.color_initial_ramp = colors
	_set.add_child(bits)

## The boss's key, won and put on a cushion.
func _hang_trophy(victory: bool) -> void:
	LobbyKit.clear(_trophy)
	_trophy.visible = victory
	if not victory:
		return
	var boss: Dictionary = GameData.enemies()[GameData.known_boss(Net.mission.world, Net.mission.get("boss"))]
	_trophy.position = _spots.get(_star, Vector3.ZERO) * Vector3(1, 0, 0) + Vector3(1.05, 0.0, 2.9)
	_trophy.scale = Vector3.ONE * 0.6      # small enough to hide nobody
	LevelKit.new().lathe([[0.62, 0.0, Color("8f3f9a")], [0.72, 0.16, Color("a957b4")], [0.6, 0.34, Color("a957b4")], [0.2, 0.4, Color("8f3f9a")], [0.0, 0.38, Color("8f3f9a")]], 18).node(_trophy)
	var key := Toy.wind_up_key(Color(boss.look.key))
	key.scale = Vector3.ONE * 1.9
	key.position = Vector3(0, 0.95, 0)
	key.rotation = Vector3(0.55, 0.0, 0.0)      # leans back, so you look at its two rings
	key.name = "Key"
	_trophy.add_child(key)

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for key in ["x", "wide", "free"]:
		var to: float = free if key == "free" else _goal[key]
		_now[key] = lerpf(_now[key], to, 1.0 - exp(-4.5 * delta))
	if not held:
		_aim(delta)
		_place_plates()
	if not _won or held:
		return
	var key := _trophy.get_node_or_null("Key")
	if key:
		key.rotation.y = sin(_time * 0.9) * 0.6
	for slot in _next_show:
		if _time > _next_show[slot]:
			_show_off(slot)

## Everybody has a turn, one after another, so the stage is never still and never a mess.
func _show_off(slot: int) -> void:
	_next_show[slot] = _time + 6.0 + 1.6 * _toys.size()
	var visual: CharacterVisual = _toys[slot].visual
	if slot == _star:
		var pose: Array = POSES.get(_toys[slot]["class"], POSES.guard)
		_next_show[slot] = INF
		stop_at(visual, pose[0], pose[1])
		visual.create_tween().tween_property(visual, "rotation:y", pose[2], 0.4)
		visual.squash(-0.6)
		visual.life.keep_face("proud")
		return
	var which: String = SHOWS.get(_awards.get(slot, ""), "clap")
	if Emotes.KINDS.has(which):
		visual.show_emote(which)

## Goes to one moment of a move and stays there.
static func stop_at(visual: CharacterVisual, move: String, part: float) -> void:
	var long := visual.anim.get_animation(move).length
	visual.once(move, long)
	var tw := visual.create_tween()
	tw.tween_interval(long * part)
	tw.tween_callback(visual.anim.pause)

## For the photo mode.
func toys() -> Array[CharacterVisual]:
	var out: Array[CharacterVisual] = []
	for slot in _spots:
		out.append(_toys[slot].visual)
	return out

func _exit_tree() -> void:
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED

# --- Camera ------------------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit()

## As sharp as the rest of the 3D picture, whatever the size of the window.
func _fit() -> void:
	if not is_inside_tree():
		return
	var pixels := Vector2(get_window().size) * float(Settings.get_value("scale"))
	view.size = Vector2i(pixels.max(Vector2(64, 64)))
	view.msaa_3d = get_tree().root.msaa_3d
	view.screen_space_aa = get_tree().root.screen_space_aa

func _jump() -> void:
	_now = {"x": _goal.x, "wide": _goal.wide, "free": free}
	_frame.cut()
	_aim()

## Frames the whole party in the part of the screen that is free, with hats and wings, and room for the signs.
func _aim(delta := 0.0) -> void:
	var aspect := view.size.x / float(view.size.y)
	var tall := maxf(_now.wide / (aspect * _now.free), 6.0 if _goal.high else 5.0)
	var far := tall / 2.0 / tan(deg_to_rad(cam.fov / 2.0))
	# The sign of the star needs room under its feet.
	var look := Vector3(_now.x + (1.0 - _now.free) * tall / 2.0 * aspect, 1.25 + (0.45 if _goal.high else 0.0), 0.8)
	cam.position = look + Vector3(0, tall * 0.16, far)
	cam.rotation = Vector3(-atan2(tall * 0.16, far), 0, 0)
	if size.y < 8.0:
		return
	var above := 0.0
	var below := 0.0
	for slot in _plates:
		if _high.has(slot):
			above = maxf(above, _plates[slot].size.y + 6.0)
		else:
			below = maxf(below, _plates[slot].size.y * SIGN_LOW)
	# A narrow sign is a tall one, and a camera that flees from it makes it narrower still.
	above = minf(above, size.y * 0.28)
	below = minf(below, size.y * 0.3)
	var room := Rect2(0, above, size.x * _now.free, size.y - above - maxf(below, size.y * 0.08))
	var seen := _frame.follow([cam.position, look, LENS], _all_toys.now(), room, size, delta)
	cam.look_at_from_position(seen[0], seen[1])

## A place on the stage, in this control's own pixels.
func on_screen(at: Vector3) -> Vector2:
	return cam.unproject_position(at) / Vector2(view.size) * size

# --- Signs --------------------------------------------------------------------------------------------

## One sign per toy, a while after the curtain. Returns them so the results can pop them in.
func make_plates() -> Array[Control]:
	var out: Array[Control] = []
	for id in Net.players:
		var info: Dictionary = Net.players[id]
		var slot := int(info.slot)
		if not _spots.has(slot) or not _awards.has(slot):
			continue
		var plate := _plate(info, Awards.title(_awards[slot]), slot == _star and _won)
		plate.visible = false
		add_child(plate)
		_plates[slot] = plate
		out.append(plate)
	return out

func _plate(info: Dictionary, words: Array, star: bool) -> Control:
	var color: Color = GameData.SLOT_COLORS[int(info.slot)]
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiKit.block(color.lerp(UiKit.CREAM, 0.55), 12, 7, 4))
	var col := LobbyKit.column(-3)
	plate.add_child(col)
	var who := LobbyKit.row(5)
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	if star:
		who.add_child(LobbyKit.centered(LobbyGlyph.new("crown", 20, Color("e0921a"))))
	var called: Label = LobbyKit.as_is(UiKit.label(info.name, UiKit.SMALL, UiKit.INK.lerp(UiKit.MUTED, 0.6)))
	if Net.players.size() > 4:      # little room, and people choose long names
		called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		LobbyKit.grow(called)
	who.add_child(called)
	col.add_child(who)
	for line in [[words[0], 23 if star else 18, true], [words[1], UiKit.SMALL, false]]:
		if not line[2] and Net.players.size() > (4 if star else 3):
			continue      # with many friends only the titles fit
		var label: Label = LobbyKit.title(line[0], line[1]) if line[2] else UiKit.label(line[0], line[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(label)
	plate.custom_minimum_size.x = 160.0      # or its words stand in a column until it finds its place
	plate.set_meta("star", star)
	LobbyKit.ignore_mouse(plate)
	return plate

func plates() -> Array: return _plates.values()

func show_plates(on: bool) -> void:
	for slot in _plates:
		_plates[slot].modulate.a = 1.0 if on else 0.0

func _place_plates() -> void:
	for slot in _plates:
		var plate: Control = _plates[slot]
		if not plate.visible:
			continue
		var metre := on_screen(Vector3(1, 0, 1)).x - on_screen(Vector3(0, 0, 1)).x
		var star: bool = plate.get_meta("star")
		var wide := clampf(metre * (2.05 if star and _spots.size() < 5 else GAP - 0.1), 104.0, 260.0 if star else 210.0)
		if plate.custom_minimum_size.x != roundf(wide):
			plate.custom_minimum_size.x = roundf(wide)
		if plate.size != plate.get_combined_minimum_size():      # words know their height only once they know their width
			plate.reset_size()
		var feet := on_screen(_spots[slot] * Vector3(1, 0, 1) + Vector3(0, 0.0, 1.1 if star else 0.75))
		var spot := feet - Vector2(plate.size.x / 2.0, 0)
		if _high.has(slot):
			spot = on_screen(_spots[slot] + Vector3.UP * maxf(2.75, _toys[slot].visual.top() + 0.15)) - Vector2(plate.size.x / 2.0, plate.size.y)
		spot.x = clampf(spot.x, 6.0, maxf(size.x * free - plate.size.x - 6.0, 6.0))
		spot.y = clampf(spot.y, 6.0, size.y - plate.size.y - 8.0)
		plate.position = spot
