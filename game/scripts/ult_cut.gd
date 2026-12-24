class_name UltCut
extends Control
## The name of a big move on a strip of cloth, with the faces of whoever does it. There is one place for
## it, under the top edge, and one strip at a time: others wait in line. Yours comes first and is bigger.
## Alone, the game holds its breath meanwhile. With friends it can't.

const LONG := 0.95
const HUSH := 0.12           ## how slow the world gets meanwhile
const SHOT := Vector2i(720, 300)
const PLACE := 0.24          ## of the screen's height
const STALE := 3.5           ## seconds; a name that waited longer says nothing any more

static var _faces := {}      ## loadout hash -> its photo, or null while it is being taken
static var _line: Array[UltCut] = []      ## who waits
static var _shown: UltCut

var _who: Array = []         ## their photos
var _color: Color
var _words := ""
var _yours := true
var _time := 0.0             ## real seconds, whatever the speed of the game
var _long := LONG
var _slow := false
var _came := 0.0             ## on the clock of its world
var _world: Node

## The name of somebody's ultimate.
static func play(world: Node, id: int, ult: String) -> void:
	say(world, GameData.ultimate(ult).name, Color(GameData.classes()[GameData.ult_class(ult)].color), [id], id == Net.my_id(), Net.players.size() == 1)

static func say(world: Node, words: String, color: Color, who: Array, yours: bool, slow := false) -> void:
	if world.hud == null or not who.any(func(id): return Net.players.has(id)):
		return
	var cut := UltCut.new()
	cut._who = who.filter(func(id): return Net.players.has(id)).map(func(id): return _faces.get(hash(Net.players[id].loadout)))
	cut._color = color
	cut._words = TranslationServer.translate(words).to_upper() + "!"
	cut._yours = yours
	cut._slow = slow
	cut._long = LONG if slow else 0.8 if yours else 0.7
	cut._world = world
	cut._came = world.now()
	cut.visible = false
	world.hud.root.add_child(cut)
	if yours:
		_line.push_front(cut)
		if is_instance_valid(_shown) and not _shown._yours:
			_shown._long = minf(_shown._long, _shown._time + 0.16)      # makes room at once
	else:
		_line.push_back(cut)
	_next()

## Shows whoever is first in line, if the place is free.
static func _next() -> void:
	_line = _line.filter(func(cut): return is_instance_valid(cut) and not cut.is_queued_for_deletion())
	if is_instance_valid(_shown) and not _shown.is_queued_for_deletion():
		return
	_shown = null
	while _shown == null and not _line.is_empty():
		var cut: UltCut = _line.pop_front()
		if not cut._yours and (not is_instance_valid(cut._world) or cut._world.now() - cut._came > STALE):
			cut.queue_free()
			continue
		_shown = cut
		if not _line.is_empty():
			cut._long = minf(cut._long, 0.8 if cut._yours else 0.5)
		cut._begin()

## How many names wait; for tests.
static func waiting() -> int: return _line.filter(func(cut): return is_instance_valid(cut) and not cut.is_queued_for_deletion()).size()

## Photographs everybody ahead of time, one after the other, so nothing hitches in the fight.
static func prepare(host: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for id in Net.players:
		var loadout: Dictionary = Net.players[id].loadout
		if not _faces.has(hash(loadout)):
			_faces[hash(loadout)] = null
			await _photo(host, loadout)
			if not is_instance_valid(host):
				return

static func _photo(host: Node, loadout: Dictionary) -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = SHOT
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(view)
	var visual := CharacterVisual.new()
	view.add_child(visual)
	visual.setup_hero(loadout, 0.0)
	visual.life.keep_face("effort")
	visual.loop("Idle")
	visual.rotation.y = 0.28
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, 40, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 1.2
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c0b4ff")
	env.ambient_light_energy = 0.75
	cam.environment = env
	view.add_child(cam)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).process_frame      # the host may be leaving the tree
		if not is_instance_valid(view):
			_faces.erase(hash(loadout))
			return
	var middle := Vector3(0, 1.55, 0)
	cam.position = middle + Vector3(0.0, 0.0, 2.15)
	await RenderingServer.frame_post_draw
	if is_instance_valid(view):
		_faces[hash(loadout)] = ImageTexture.create_from_image(view.get_texture().get_image())
		view.queue_free()
	else:
		_faces.erase(hash(loadout))

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5

func _ready() -> void: set_process(false)      # its clock starts when it is shown

func _begin() -> void:
	visible = true
	set_process(true)
	if _slow:
		Engine.time_scale *= HUSH

func _exit_tree() -> void:
	_wake()
	if _shown == self:
		_shown = null

## Undoes only its own share: a house rule may have changed the speed too.
func _wake() -> void:
	if _slow and is_processing():
		_slow = false
		Engine.time_scale /= HUSH

func _process(delta: float) -> void:
	_time += delta / Engine.time_scale
	if _time > 0.6:
		_wake()
	if _time > _long:
		queue_free()
		_shown = null
		_next()
	queue_redraw()

func _draw() -> void:
	var come := ease(clampf(_time / 0.16, 0.0, 1.0), 0.3)
	var go := ease(clampf((_time - _long + 0.16) / 0.16, 0.0, 1.0), 3.0)
	var ci := get_canvas_item()
	var tall := size.y * (0.125 if _yours else 0.085)
	var face_wide := tall * float(SHOT.x) / SHOT.y
	var each := minf(face_wide * 0.5, size.x * 0.5 / _who.size())
	var letters := int(tall * (0.42 if _yours else 0.46))
	var words_wide := UiKit.title_font().get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	# As wide as faces and words need, never wider than the screen.
	var room := size.x * 0.94 - each * _who.size() - tall * 0.9
	if words_wide > room:
		letters = maxi(int(letters * room / words_wide), 8)
		words_wide = room
	var wide := each * _who.size() + words_wide + tall * 0.9
	var slide := (1.0 - come) * -size.x + go * size.x
	draw_set_transform(Vector2(size.x / 2.0 + slide, size.y * PLACE), -0.035)
	var half := Vector2(wide, tall) / 2.0
	var lean := tall * 0.22
	var strip := func(by: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-half.x + lean - by, -half.y - by), Vector2(half.x + lean + by, -half.y - by), Vector2(half.x - lean + by, half.y + by), Vector2(-half.x - lean - by, half.y + by)])
	HudArt.fill(ci, strip.call(tall * 0.1), Fx.INK)
	HudArt.fill(ci, strip.call(tall * 0.055), UiKit.CREAM)
	var band: PackedVector2Array = strip.call(0.0)
	HudArt.fill(ci, band, _color)
	# A seam along both edges, like everything friends leave behind.
	var seam := _color.darkened(0.28)
	var many := int(wide / (tall * 0.26))
	for i in many:
		for side: float in [-1.0, 1.0]:
			var x := lerpf(-half.x + tall * 0.12, half.x - tall * 0.12, (i + 0.5) / many) - side * lean * 0.8
			HudArt.fill(ci, HudArt.rounded(Rect2(Vector2(x - tall * 0.075, side * half.y * 0.8 - tall * 0.018), Vector2(tall * 0.15, tall * 0.036)), tall * 0.018), seam)
	for i in _who.size():
		if _who[i]:
			var middle := -half.x + each * (i + 0.62) + tall * 0.1
			draw_texture_rect_region(_who[i], Rect2(Vector2(middle - each / 2.0, -tall / 2.0), Vector2(each, tall)), Rect2(SHOT.x * 0.5 * (1.0 - each / face_wide), 0, SHOT.x * each / face_wide, SHOT.y))
	var pop := 1.0 + 0.35 * (1.0 - ease(clampf((_time - 0.1) / 0.16, 0.0, 1.0), 0.3))
	HudArt.text(self, _words, Vector2(half.x - words_wide / 2.0 - tall * 0.3, 0.0), int(letters * pop), UiKit.CREAM)
