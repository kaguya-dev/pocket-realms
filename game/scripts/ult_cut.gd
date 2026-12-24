class_name UltCut
extends Control
## The moment an ultimate is used: a slanted strip flies across the screen with the hero's face, very
## close, and the name of the move in big letters. Your own fills the screen; friends get a small one.
## Alone, the game holds its breath meanwhile. With friends it can't, so there it is shorter.

const LONG := 0.95
const HUSH := 0.12           ## how slow the world gets meanwhile
const SHOT := Vector2i(720, 300)

static var _faces := {}      ## loadout hash -> its photo, or null while it is being taken

var _face: Texture2D
var _color: Color
var _words := ""
var _small := false
var _time := 0.0             ## real seconds, whatever the speed of the game
var _began := Time.get_ticks_msec()
var _long := LONG
var _slow := false

static func play(world: Node, id: int, ult: String) -> void:
	if not Net.players.has(id) or world.hud == null:
		return
	var cut := UltCut.new()
	cut._face = _faces.get(hash(Net.players[id].loadout))
	cut._color = Color(GameData.classes()[GameData.ult_class(ult)].color)
	cut._words = TranslationServer.translate(GameData.ultimate(ult).name).to_upper() + "!"
	cut._small = id != Net.my_id()
	cut._slow = Net.players.size() == 1
	for old in world.hud.root.get_children():
		if old is UltCut and old._small == cut._small:
			old.queue_free()
	world.hud.root.add_child(cut)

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

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	if _slow:
		Engine.time_scale *= HUSH
	else:
		_long *= 0.62

func _exit_tree() -> void:
	_wake()

## Undoes only its own share: a house rule may have changed the speed too.
func _wake() -> void:
	if _slow:
		_slow = false
		Engine.time_scale /= HUSH

func _process(_delta: float) -> void:
	_time = (Time.get_ticks_msec() - _began) / 1000.0
	if _time > 0.6:
		_wake()
	if _time > _long:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var come := ease(clampf(_time / 0.16, 0.0, 1.0), 0.3)
	var go := ease(clampf((_time - _long + 0.16) / 0.16, 0.0, 1.0), 3.0)
	var ci := get_canvas_item()
	var wide := size.x * 1.2
	var tall := size.y * 0.34
	var at := Vector2(size.x / 2.0, size.y * 0.42)
	if not _small and _long < LONG:      # the fight goes on behind it, so it stays out of the way
		tall = size.y * 0.21
		at.y = size.y * 0.24
	if _small:
		wide = size.x * 0.34
		tall = size.y * 0.13
		at = Vector2(size.x - wide * 0.46, size.y * 0.44)
	var slide := (1.0 - come) * wide - go * wide
	draw_set_transform(at + Vector2(-slide if not _small else absf(slide), 0), -0.09)
	var half := Vector2(wide, tall) / 2.0
	var lean := tall * 0.3
	var strip := func(by: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-half.x + lean, -half.y - by), Vector2(half.x + lean + by, -half.y - by), Vector2(half.x - lean, half.y + by), Vector2(-half.x - lean - by, half.y + by)])
	HudArt.fill(ci, strip.call(tall * 0.11), Fx.INK)
	HudArt.fill(ci, strip.call(tall * 0.06), UiKit.CREAM)
	var band: PackedVector2Array = strip.call(0.0)
	HudArt.fill(ci, band, _color)
	# Dots that shrink toward the face, and long strokes that rush by.
	for x in 22:
		for y in 5:
			var dot := Vector2(-half.x + wide * (x + 0.5 * (y % 2)) / 21.0, -half.y + tall * (y + 0.5) / 5.0)
			var r := tall * 0.075 * absf(dot.x) / half.x
			if r > 1.0 and absf(dot.x) < half.x * 0.94:
				HudArt.disc(ci, dot, r, _color.darkened(0.2))
	for i in 7:
		var y := lerpf(-half.y, half.y, (i + 0.5) / 7.0)
		var x := fmod(i * 0.37 + _time * (1.6 + i * 0.13), 1.0) * wide - half.x
		var long := wide * 0.16
		HudArt.fill_inside(ci, PackedVector2Array([Vector2(x, y - tall * 0.02), Vector2(x + long, y), Vector2(x, y + tall * 0.02)]), band, Color(1, 1, 1, 0.55))
	var face_wide := tall * float(SHOT.x) / SHOT.y
	var drift := (_time / _long - 0.5) * tall * 0.25
	var middle := Vector2((-wide * 0.17 if not _small else wide * 0.14) + drift, 0)
	if _face:
		draw_texture_rect(_face, Rect2(middle - Vector2(face_wide, tall) / 2.0, Vector2(face_wide, tall)), false)
	if _small:
		HudArt.text(self, _words, Vector2(-wide * 0.2, tall * 0.42), int(tall * 0.27))
	else:
		var pop := 1.0 + 0.5 * (1.0 - ease(clampf((_time - 0.1) / 0.16, 0.0, 1.0), 0.3))
		var letters := int(minf(tall * 0.36, size.x * 0.72 / maxf(_words.length() * 0.62, 1.0)) * pop)
		HudArt.text(self, _words, Vector2(size.x * 0.17 + drift * 0.4, tall * 0.3), letters, UiKit.CREAM)
