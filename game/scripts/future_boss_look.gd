extends FutureToy
## Rebootron: an arcade machine on two big boots, with a face on its screen, floating fists and
## three hearts on its sign, one for each phase that is left.

const BODY := Color("f0415a")
const SIDE := Color("3d58c9")
const LIGHTS := [Color("46e8f0"), Color("ffc53d"), Color("ff4fd0")]     ## its lights
const FIST_HOME := Vector3(2.35, 2.1, 0.75)

var phases := LIGHTS
var fists: Array[Node3D] = []        ## right, left
var hanging := false                 ## overheated: everything droops
var _sign: FutureScreen
var _boots: Array[Node3D] = []
var _stick: Node3D
var _busy := [0.0, 0.0]              ## how long each fist is away
var _raise := 0.0
var _bow := 0.0
var _load := 0.0
var _steam := 0.0
var _phase := 0

static var _steam_ball := Fx.ball(1.0, null)

func _build() -> void:
	_build_box()
	_build_screens()
	for side: float in [1.0, -1.0]:
		_boots.append(piece("boot", root, Vector3(side * 0.78, 0, 0.1), _boot))
		var fist := Node3D.new()
		fist.position = FIST_HOME * Vector3(side, 1, 1)
		root.add_child(fist)
		fists.append(fist)
		piece("fist%d" % side, fist, Vector3.ZERO, _fist.bind(side))
	visual.key.get_parent().remove_child(visual.key)
	root.add_child(visual.key)
	visual.key.position = Vector3(0, 2.8, -1.7)
	visual.key.scale = Vector3.ONE * 3.2
	set_phase(0)

## The machine itself, without its screens, hands and feet.
func _build_box() -> void:
	# Seen from the side it is a real arcade machine: a base, a sloping panel, a screen, a sign.
	var shape := [Vector2(-1.0, 0.7), Vector2(0.95, 0.7), Vector2(0.95, 1.75), Vector2(1.45, 2.0), Vector2(1.4, 2.25), Vector2(0.75, 2.45), Vector2(0.5, 4.0), Vector2(1.1, 4.2), Vector2(1.1, 4.95), Vector2(-0.7, 4.95), Vector2(-1.0, 4.4)]
	piece("cabinet", root, Vector3.ZERO, func(plastic: LevelKit, light: LevelKit):
		var inner := shape.map(func(p): return Vector2(clampf(p.x * 0.93, -0.92, 9.0), lerpf(p.y, 2.8, 0.03)))
		slab(plastic, inner, -1.35, 1.35, BODY, BODY)
		for side: float in [-1.0, 1.0]:
			slab(plastic, shape, side * 1.3, side * 1.56, SIDE, SIDE)
			# A glowing edge runs around both sides.
			for i in shape.size():
				var a: Vector2 = shape[i]
				var b: Vector2 = shape[(i + 1) % shape.size()]
				var mid := (a + b) / 2.0
				light.at(Vector3(side * 1.43, mid.y, mid.x), Basis(Vector3.RIGHT, -atan2(b.y - a.y, b.x - a.x))).box(Vector3(0.15, 0.13, a.distance_to(b) + 0.1), Vector3.ZERO, Color.WHITE, 0.03)
			light.at(Vector3.ZERO)
			# A flash painted on each side.
			slab(plastic, [Vector2(-0.5, 3.9), Vector2(0.15, 3.9), Vector2(-0.12, 3.0), Vector2(0.4, 3.0), Vector2(-0.5, 1.2), Vector2(-0.15, 2.6), Vector2(-0.65, 2.6)], side * 1.555, side * 1.59, YELLOW, YELLOW)
		# Coin door.
		plastic.box(Vector3(1.5, 0.75, 0.12), Vector3(0, 1.2, 0.93), DARK, 0.05)
		for x: float in [-0.3, 0.3]:
			plastic.box(Vector3(0.34, 0.44, 0.1), Vector3(x, 1.2, 1.0), CREAM, 0.04)
			light.box(Vector3(0.07, 0.26, 0.06), Vector3(x, 1.2, 1.06), Color.WHITE, 0.02)
		# Frame around the screen.
		plastic.at(Vector3(0, 3.2, 0.66), Basis(Vector3.RIGHT, -0.16)).box(Vector3(2.5, 1.5, 0.12), Vector3.ZERO, DARK, 0.05)
		plastic.at(Vector3.ZERO))
	piece("buttons", root, Vector3(0, 2.3, 1.1), func(plastic: LevelKit, _light: LevelKit):
		plastic.at(Vector3.ZERO, Basis(Vector3.RIGHT, 0.3))
		plastic.box(Vector3(2.5, 0.12, 0.62), Vector3.ZERO, DARK, 0.04)
		for i in 4:
			plastic.post(0.13, 0.17, Vector3(0.1 + i % 2 * 0.42 + (0.18 if i > 1 else 0.0), 0.03, -0.14 if i < 2 else 0.16), [YELLOW, CYAN, HOT, Color("62d96b")][i], 10))
	_stick = piece("stick", root, Vector3(-0.68, 2.34, 1.1), func(plastic: LevelKit, _light: LevelKit):
		plastic.post(0.07, 0.42, Vector3.ZERO, CREAM, 8)
		plastic.ball(0.2, Vector3(0, 0.52, 0), HOT, 12))

func _build_screens() -> void:
	_add_screens(Vector2(2.25, 1.3), Vector3(0, 3.21, 0.735), -0.16, Vector2(2.5, 0.66), Vector3(0, 4.7, 1.2), -0.6)

## Its face, and the sign with the hearts. That one leans back, so you can read it from above.
func _add_screens(size: Vector2, at: Vector3, lean: float, sign_size: Vector2, sign_at: Vector3, sign_lean: float) -> void:
	screen = FutureScreen.new(size, phases[0], visual)
	screen.position = at
	screen.rotation.x = lean
	root.add_child(screen)
	_sign = FutureScreen.new(sign_size, HOT, visual)
	_sign.position = sign_at
	_sign.rotation.x = sign_lean
	root.add_child(_sign)

func _boot(plastic: LevelKit, light: LevelKit) -> void:
	plastic.box(Vector3(1.15, 0.62, 1.75), Vector3(0, 0.33, 0.12), CREAM, 0.16)
	plastic.box(Vector3(1.22, 0.2, 1.85), Vector3(0, 0.12, 0.12), DARK, 0.06)
	plastic.box(Vector3(0.6, 0.6, 0.6), Vector3(0, 0.72, -0.1), DARK, 0.1)
	light.box(Vector3(0.7, 0.12, 0.1), Vector3(0, 0.4, 0.99), Color.WHITE, 0.03)

func _fist(plastic: LevelKit, light: LevelKit, side: float) -> void:
	plastic.box(Vector3(1.25, 1.05, 1.1), Vector3.ZERO, CREAM, 0.26)
	for i in 4:
		plastic.box(Vector3(0.29, 0.62, 0.36), Vector3(-0.45 + i * 0.3, 0.08, 0.6), CREAM, 0.12)
	plastic.box(Vector3(0.36, 0.34, 0.8), Vector3(-side * 0.6, -0.1, 0.35), CREAM, 0.13)
	_cuff(plastic, light, BODY)

## The end of the glove, with a ring of light.
func _cuff(plastic: LevelKit, light: LevelKit, color: Color) -> void:
	plastic.at(Vector3(0, 0, -0.55), Basis(Vector3.RIGHT, -PI / 2)).lathe([[0.0, 0.0, color], [0.42, 0.0, color], [0.6, 0.3, color], [0.5, 0.34, DARK], [0.0, 0.2, DARK]], 16)
	light.at(Vector3(0, 0, -0.6), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.45, -0.06, Color.WHITE], [0.52, 0.0, Color.WHITE], [0.45, 0.06, Color.WHITE]], 16)
	light.at(Vector3.ZERO)

func set_phase(phase: int) -> void:
	_phase = phase
	_light(phases[phase])
	screen.color = phases[phase].lightened(0.25)
	screen._face = ""
	screen.show_face("angry" if phase else "happy")
	_hearts(3 - phase)

## All its lamps in one colour. A handmade one keeps a little of what they were painted in, but not when they are out.
func _light(color: Color, out := false) -> void:
	neon.set_shader_parameter("tint", color)
	CraftThings.lamps(paint, Color(color.darkened(0.55), 1.0) if out else Color(color, 0.85))

func _hearts(left: int) -> void:
	var rows := []
	for part: String in [".......", ".oo.oo.", ".ooooo.", "..ooo..", "...o...", "......."]:
		var row := "."
		for i in 3:
			row += part if i < left else part.replace("o", ".") if part != "...o..." else "...#..."
		rows.append(row + ".")
	_sign.color = Color("6a5a9c")
	_sign.draw_rows(rows)

func mood(state: int) -> void:
	if state == Enemy.State.DEAD:
		screen.show_face("dead")
		_hearts(0)

func move(delta: float, speed: float) -> void:
	_time += delta
	# Stomps from one boot to the other while it walks.
	var going := clampf(speed / 2.0, 0.0, 1.0)
	var beat := sin(_time * 7.0)
	for i in 2:
		_boots[i].position.y = maxf(beat * (1.0 - 2.0 * i), 0.0) * 0.4 * going
	root.rotation.z = beat * 0.05 * going
	root.rotation.x = lerpf(root.rotation.x, _bow, 1.0 - exp(-7.0 * delta))
	_stick.rotation = Vector3(sin(_time * 3.7) * 0.3, 0, sin(_time * 5.1) * 0.35) * (0.0 if hanging else 1.0)
	_raise = maxf(_raise - delta, 0.0)
	for i in 2:
		_busy[i] = maxf(_busy[i] - delta, 0.0)
		if _busy[i] > 0.0:
			continue
		if fists[i].top_level:
			fists[i].top_level = false
			fists[i].scale = Vector3.ONE
		var side := 1.0 - 2.0 * i
		var want := FIST_HOME * Vector3(side, 1, 1) + Vector3(0, sin(_time * 2.4 + i * 1.7) * 0.16, beat * side * 0.5 * going)
		var turn := Vector3.ZERO
		if hanging:
			want = Vector3(side * 2.2, 0.55, 1.0)
		elif _raise > 0.0:
			want = Vector3(side * 1.9, 4.6 + sin(_time * 14.0) * 0.12, 0.6)
			turn = Vector3(-PI / 2, 0, 0)
		var go := 1.0 - exp(-9.0 * delta)
		fists[i].position = fists[i].position.lerp(want, go)
		fists[i].rotation = Vector3(lerp_angle(fists[i].rotation.x, turn.x, go), lerp_angle(fists[i].rotation.y, 0.0, go), 0)
	if _load > 0.0:
		_load -= delta
		screen.show_face("load1" if _load > 0.9 else "load2" if _load > 0.45 else "load3")
	if hanging:
		if _load <= 0.0:
			screen.show_face("hot" if fmod(_time, 1.4) < 0.8 else "dizzy")
		_steam -= delta
		if _steam <= 0.0 and Net.world:
			_steam = 0.14
			var side := 1.0 if randf() < 0.5 else -1.0
			_puff_steam(root.to_global(Vector3(side * 1.7, randf_range(2.6, 4.2), randf_range(-0.3, 0.5))), root.global_basis.x.normalized() * side)

## A cloud from the vents in its sides.
func _puff_steam(from: Vector3, out: Vector3) -> void:
	var cloud := MeshInstance3D.new()
	cloud.mesh = _steam_ball
	cloud.material_override = Toy.shared_flat(Color("fff6ea", 0.8))
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.scale = Vector3.ONE * 0.25
	Net.world.add_child(cloud)
	cloud.global_position = from
	var tw := cloud.create_tween().set_parallel()
	tw.tween_property(cloud, "global_position", from + out * randf_range(0.7, 1.4) + Vector3.UP * randf_range(0.8, 1.6), 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(cloud, "scale", Vector3.ONE * randf_range(0.45, 0.75), 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(cloud, "scale", Vector3.ONE * 0.02, 0.35).set_delay(0.45)
	tw.chain().tween_callback(cloud.queue_free)

func pose(what: String, seconds: float) -> void:
	match what:
		"raise":
			_raise = seconds
			screen.show_face("grin")
		"face_happy", "face_angry", "face_aim", "face_grin", "face_shock": screen.show_face(what.trim_prefix("face_"))
		"hot":
			hanging = true
			_light(Color("6a6488"), true)      # the lights go out
			_bow = 0.2
			screen.show_face("hot")
		"load":
			_load = seconds
			_light(phases[_phase])
			_bow = -0.08
		"cool":
			hanging = false
			_load = 0.0
			_bow = 0.0
			screen.show_face("angry")

## One fist flies out and comes down on `spot` after `seconds`. It stays there for `stuck`.
func punch(i: int, spot: Vector3, seconds: float, stuck: float) -> void:
	var fist := fists[i]
	_busy[i] = seconds + stuck
	fist.top_level = true
	screen.show_face("aim")
	var tw := fist.create_tween()
	tw.tween_property(fist, "global_position", spot + Vector3.UP * 6.0, seconds * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(fist, "global_rotation", Vector3(PI / 2, visual.rotation.y, 0), seconds * 0.4)
	tw.parallel().tween_property(fist, "scale", Vector3.ONE * 1.45, seconds * 0.5)
	tw.tween_interval(seconds * 0.45 - 0.14)
	tw.tween_property(fist, "global_position", spot + Vector3.UP * 0.75, 0.14).set_ease(Tween.EASE_IN)

## While it stands between you and the camera it turns into a see-through toy.
func set_ghost(on: bool) -> void:
	for mat in visual._materials:
		mat.set_shader_parameter("see_through", on)
	for line in lines:
		line.visible = not on

func fall() -> void:
	hanging = false
