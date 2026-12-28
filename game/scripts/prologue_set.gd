class_name PrologueSet
extends StoryShop
## The living shop: the room of the opening with a rug to play on in front of the clock. The rug is a clock face, too, and
## its hands go with the great ones, because nobody sees the dial from above. Also the films of the prologue: every line in
## "prologue" in story.json names what happens meanwhile, a function _act_<name> and a view, as in StoryShop.

const RUG := Vector3(0, 0, 14.4)         ## its middle
const FELT := Color("3f5f9e")
const FRIEND := Vector3(-5.6, 0, -5.4)   ## the toy that runs down, seen from the middle of the rug
const LIT := {"air": 0.95, "moon": 0.35, "front": 0.95, "lamp": 2.6, "over": 2.3}
const DIM := {"air": 0.62, "moon": 0.85, "front": 0.12, "lamp": 0.35, "over": 0.75}
const DARK := {"air": 0.2, "moon": 0.25, "front": 0.0, "lamp": 0.0, "over": 0.0}
const WARM := Color("d9b8e8")
const COLD := Color("7a86e8")

## Seen from the middle of the rug.
const SHOTS := {
	"home": [[Vector3(-1.2, 7.4, 17.8), Vector3(0, 4.4, -13.2), 40.0], [Vector3(0.2, 5.4, 11.8), Vector3(0, 4.7, -15.2), 40.0]],
	"strong": [[Vector3(2.8, 1.4, 6.6), Vector3(0, 1.4, 0.0), 36.0], [Vector3(1.8, 1.6, 5.6), Vector3(0, 1.45, 0.0), 34.0]],
	"rise": [[Vector3(2.6, 1.1, 4.4), Vector3(0, 2.2, -5.2), 44.0], [Vector3(1.6, 0.9, 3.2), Vector3(0, 2.7, -5.2), 46.0]],
	"kneel": [[Vector3(-2.9, 1.0, 7.4), Vector3(0, 2.2, -1.6), 40.0], [Vector3(-2.3, 1.1, 6.6), Vector3(0, 2.2, -1.6), 40.0]],
	"pull": [[Vector3(7.2, 2.3, 0.9), Vector3(0, 2.35, -1.2), 44.0], [Vector3(6.6, 2.2, 0.6), Vector3(0, 2.35, -1.2), 44.0]],
	"fall": [[Vector3(1.8, 1.5, 5.4), Vector3(0, 1.1, -0.6), 38.0], [Vector3(1.4, 1.2, 4.6), Vector3(0, 0.8, -0.6), 38.0]],
	"night": [[Vector3(0.9, 1.0, 3.8), Vector3(0, 0.5, 0.0), 36.0], [Vector3(0.6, 1.3, 4.4), Vector3(0.4, 0.8, 0.0), 38.0]],
	"find": [[Vector3(-1.4, 1.5, 5.2), Vector3(0.7, 1.1, 0.0), 38.0], [Vector3(-1.0, 1.5, 4.4), Vector3(0.7, 1.1, 0.0), 36.0]],
	"bent": [[Vector3(-1.9, 2.2, -4.6), Vector3(0.2, 0.95, -0.2), 36.0], [Vector3(-1.6, 1.8, -3.9), Vector3(0.0, 0.85, -0.3), 34.0]],
	"wake": [[Vector3(-1.8, 1.7, 5.4), Vector3(0.3, 1.2, 0.0), 36.0], [Vector3(-1.2, 1.7, 4.6), Vector3(0.3, 1.2, 0.0), 34.0]],
	"send": [[Vector3(0.4, 2.0, 6.2), Vector3(0.4, 1.7, -0.2), 38.0], [Vector3(0.3, 2.0, 5.6), Vector3(0.4, 1.7, -0.2), 38.0]],
	"away": [[Vector3(0.2, 2.8, 8.0), Vector3(0.2, 3.0, -5.0), 42.0], [Vector3(0.0, 3.8, 12.5), Vector3(0, 4.2, -9.2), 42.0]]}

var figure: CounterLook                  ## he, for the films
var _over := OmniLight3D.new()           ## hangs above the rug
var _rug_long := Node3D.new()
var _rug_short := Node3D.new()
var _rug_hands := Node3D.new()
var _numeral := Label3D.new()
var _actor: CharacterVisual              ## this PC's toy in the films, as it stands on the rug
var _old_key: Node3D
var _stolen: Node3D
var _glow: Tween

## A place seen from the middle of the rug: x to the right, z toward the camera.
static func spot(at: Vector3) -> Vector3: return (RUG + at).rotated(Vector3.UP, GameCamera.YAW)

func _init() -> void:
	super("opening")
	rotation.y = GameCamera.YAW

func _ready() -> void:
	super()
	var air := WorldEnvironment.new()
	air.environment = _air
	add_child(air)
	_over.position = RUG + Vector3(0, 7.5, 1.0)
	_over.light_color = Color("ffd9a0")
	_over.omni_range = 17.0
	_over.omni_attenuation = 0.7
	add_child(_over)
	_you.visible = false
	_toys[2].position = RUG + FRIEND
	_toys[2].rotation.y = 0.5
	_build_rug()
	_build_border()
	figure = CounterLook.new()
	figure.visible = false
	add_child(figure)
	light(LIT, 0.0)
	for i in _toys.size():
		_dance(_toys[i], 1.5 + i * 0.2)

## Again and again, until the clock stops.
func _dance(toy: CharacterVisual, pace: float) -> void:
	var tw := toy.create_tween().set_loops()
	tw.tween_callback(func(): if not _stopped and toy.key_speed > 0.0: toy.once("Cheer", pace))
	tw.tween_interval(pace + 0.7)

# --- Building ----------------------------------------------------------------------------------------------

func _build_rug() -> void:
	StoryProps.put(self, "rug_floor", func(kit: HauntedKit):
		for i in 13:      # the shop's floor goes on toward the camera
			kit.box(Vector3(62, 0.3, 1.5), Color("8c5a38").lightened(0.05 * (i % 3)), Vector3(0, -0.15, -7.0 + (18 + i) * 1.52)), Vector3.ZERO, 0.0)
	StoryProps.put(self, "rug_walls", func(kit: HauntedKit):
		for side: float in [-1.0, 1.0]:
			for i in 24:
				kit.box(Vector3(0.3, 17, 1.32), Color("5a4386").lightened(0.05) if i % 2 else Color("5a4386").darkened(0.05), Vector3(side * 22.0, 8.4, -7.0 + i * 1.3))
			kit.box(Vector3(0.4, 1.1, 31), Color("8a5a3c"), Vector3(side * 21.8, 0.5, 8.0)), Vector3.ZERO, 0.0)
	StoryProps.put(self, "rug", func(kit: HauntedKit):
		kit.tube(9.3, 9.3, 0.02, Color("c8463f"), Vector3(0, 0.012, 0))
		kit.tube(8.9, 8.9, 0.02, StoryProps.CREAM, Vector3(0, 0.018, 0))
		kit.tube(8.6, 8.6, 0.02, FELT, Vector3(0, 0.024, 0))
		kit.tube(5.4, 5.4, 0.02, FELT.lightened(0.08), Vector3(0, 0.030, 0))
		for i in 12:
			var big := i % 3 == 0
			var way := LevelPlan.toward(i * TAU / 12.0)
			kit.box(Vector3(0.55 if big else 0.3, 0.02, 1.5 if big else 0.8), StoryProps.CREAM, way * 7.4 + Vector3.UP * 0.034, Vector3(0, i * TAU / 12.0, 0)), RUG, 0.0)
	_rug_hands.position = RUG + Vector3.UP * 0.05
	_rug_hands.rotation.x = -PI / 2      # flat, twelve points at the clock
	add_child(_rug_hands)
	for hand in [[_rug_long, 6.3, 0.17, "rug_long"], [_rug_short, 4.0, 0.26, "rug_short"]]:
		_rug_hands.add_child(hand[0])
		StoryProps.put(hand[0], hand[3], func(kit: HauntedKit):
			kit.box(Vector3(hand[2] * 2.0, hand[1], 0.015), StoryProps.BRASS, Vector3(0, hand[1] / 2.0, 0))
			kit.tube(hand[2] * 2.6, hand[2] * 2.6, 0.015, StoryProps.BRASS, Vector3(0, hand[1] * 0.8, 0), Vector3(PI / 2, 0, 0))
			kit.tube(0.6, 0.6, 0.02, StoryProps.BRASS, Vector3.ZERO, Vector3(PI / 2, 0, 0)), Vector3.ZERO, 0.0)
	_numeral.font = UiKit.title_font()
	_numeral.font_size = 256
	_numeral.pixel_size = 0.034
	_numeral.outline_size = 40
	_numeral.outline_modulate = StoryProps.INK
	_numeral.modulate = Color("dfe6ff", 0.0)
	_numeral.position = RUG + Vector3(0, 0.12, 0)
	_numeral.rotation.x = -PI / 2
	_numeral.visible = false
	add_child(_numeral)
	_set_hands()

## Books, blocks and pencils around the rug, low toward the camera, so everybody sees where the way ends.
func _build_border() -> void:
	StoryProps.put(self, "rug_border", func(kit: HauntedKit):
		var paints := [StoryProps.RED, StoryProps.TEAL, StoryProps.BRASS, Color("8f7be8"), StoryProps.CREAM, Color("ff8bb8")]
		for i in 30:
			var angle := TAU * i / 30.0
			var way := LevelPlan.toward(angle)
			var at: Vector3 = way * (PrologueRoom.RADIUS + 1.35)
			var back := way.z < 0.25
			var paint: Color = paints[(i * 7) % 6]
			if i % 3 == 0:
				kit.box(Vector3.ONE * (1.15 if back else 0.7), paint, at + Vector3.UP * (0.57 if back else 0.35), Vector3(0, angle + 0.3, 0))
				if back and i % 2 == 0:
					kit.box(Vector3.ONE * 0.95, paints[(i + 2) % 6], at + Vector3.UP * 1.62, Vector3(0, angle - 0.4, 0))
			elif i % 3 == 1:      # a book lying down
				kit.box(Vector3(1.9, 0.36, 1.2), paint, at + Vector3.UP * 0.18, Vector3(0, angle, 0))
				kit.box(Vector3(1.8, 0.24, 1.22), StoryProps.CREAM, at + Vector3.UP * 0.18, Vector3(0, angle, 0))
			else:      # a pencil
				kit.tube(0.17, 0.17, 2.0, paint, at + Vector3.UP * 0.17, Vector3(PI / 2, angle + PI / 2, 0))
				kit.tube(0.17, 0.02, 0.4, StoryProps.CREAM, at + Vector3.UP * 0.17 + way.cross(Vector3.UP) * -1.2, Vector3(PI / 2, angle - PI / 2, 0)), RUG)

# --- The clock and the light ---------------------------------------------------------------------------------

func _set_hands() -> void:
	super()
	if not is_inside_tree():
		return
	var minute := floorf(_gone)
	var tw := create_tween().set_parallel()
	tw.tween_property(_rug_long, "rotation:z", -minute / 60.0 * TAU, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_rug_short, "rotation:z", -minute / 720.0 * TAU, 0.18)

func light(how: Dictionary, seconds: float) -> void:
	if _glow:
		_glow.kill()
	_glow = create_tween().set_parallel()
	for one in [[_air, "ambient_light_energy", how.air], [_moon, "light_energy", how.moon], [_front, "light_energy", how.front], [_lamp, "light_energy", how.lamp], [_over, "light_energy", how.over],
			[_air, "ambient_light_color", WARM if how == LIT else COLD], [_over, "light_color", Color("ffd9a0") if how == LIT else Color("a9b8ff")]]:
		_glow.tween_property(one[0], one[1], one[2], maxf(seconds, 0.01))

## It misses a beat: everything jumps, the light flickers.
func stutter() -> void:
	_beat = 0.0
	var tw := create_tween()
	for angle: float in [0.09, -0.07, 0.05, 0.0]:
		tw.tween_property(_rug_hands, "rotation:y", angle, 0.09)
	tw.tween_interval(1.4)
	tw.tween_callback(func(): if not _stopped: _beat = 1.0)
	light(DIM, 0.05)
	await _wait(0.9)
	if is_inside_tree() and not _stopped:
		light(LIT, 1.2)

var _stopped := false
var _turned := 0.0                       ## how far the old key was turned

## For good. Whoever comes in later finds it like that at once.
func stand_still(seconds := 1.2) -> void:
	_stopped = true
	_beat = 0.0
	_swing = 0.0 if seconds <= 0.0 else _swing
	light(DIM, seconds)
	for i in _toys.size():
		_run_down(_toys[i], seconds * i * 0.4)

func _run_down(toy: CharacterVisual, after := 0.0) -> void:
	var tw := create_tween()
	tw.tween_interval(maxf(after, 0.01))
	tw.tween_callback(func():
		toy.loop("Idle")
		toy.life._feeling_left = 0.0      # nothing to laugh about
		toy.life.keep_face("sleepy"))
	tw.tween_interval(0.12)
	tw.tween_property(toy.anim, "speed_scale", 0.0, 0.6)
	tw.parallel().tween_property(toy, "key_speed", 0.0, 0.6)
	tw.parallel().tween_property(toy, "rotation:x", 0.34, 0.8).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## The little one by the rug runs down, or is wound up again.
func friend_down(on: bool) -> void:
	var toy := _toys[2]
	if on:
		_run_down(toy)
		return
	toy.anim.speed_scale = 1.0
	toy.key_speed = 1.0
	toy.life.keep_face("calm")
	toy.once("Cheer", 1.4)
	toy.squash(1.4)
	create_tween().tween_property(toy, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.star(self, toy.global_position + Vector3.UP, 2.4, StoryProps.BRASS)

func friend_key(fast: float) -> void: _toys[2].key_speed = fast

## His number, over the whole rug, and the hands run backwards.
func count(n: int) -> void:
	_numeral.text = str(n)
	_numeral.visible = true
	_numeral.modulate.a = 0.0
	_numeral.scale = Vector3.ONE * 0.4
	var tw := create_tween()
	tw.tween_property(_numeral, "modulate:a", 0.95, 0.12)
	tw.parallel().tween_property(_numeral, "outline_modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(_numeral, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.0)
	tw.tween_property(_numeral, "modulate:a", 0.0, 0.7)
	tw.parallel().tween_property(_numeral, "outline_modulate:a", 0.0, 0.7)
	tw.tween_callback(_numeral.hide)
	_gone -= 60.0
	var back := create_tween().set_parallel()
	back.tween_property(_rug_long, "rotation:z", _rug_long.rotation.z + TAU, 0.9).set_trans(Tween.TRANS_SINE)
	back.tween_property(_rug_short, "rotation:z", _rug_short.rotation.z + TAU / 12.0, 0.9).set_trans(Tween.TRANS_SINE)
	back.tween_property(_long, "rotation:z", _long.rotation.z + TAU, 0.9).set_trans(Tween.TRANS_SINE)

# --- Films ----------------------------------------------------------------------------------------------------

static func pages() -> Dictionary: return Story.data().prologue.films

static func lines(page: String, how: String) -> Array: return pages()[page].filter(func(line): return how == "full" or line[2].begins_with("*"))

static func view_of(act: String) -> Array:
	return SHOTS[act].map(func(v): return [v[0] + RUG, v[1] + RUG, v[2]]) if SHOTS.has(act) else VIEWS[act]

func film(page: String, how: String, on: Node) -> Cinema:
	if _actor == null and page != "end":
		_actor = _toy(RUG, 0.15, Net.players.get(Net.my_id(), {}).get("loadout", {}))
		_actor.visible = false
	var shots := []
	for line in lines(page, how):
		var act: String = line[2].trim_prefix("*")
		var view := view_of(act)
		var shot := {"time": Story.seconds(line[1]) if line[1] != "" else 2.6, "from": _view(view[0]), "to": _view(view[1]), "do": Callable(self, "_act_" + act)}
		if line[1] != "":
			shot.say = [line[0], line[1]]
		if act == "away":
			shot.card = Story.data().cards.title
			shot.time = 4.6
		shots.append(shot)
	return Cinema.play(on, shots)

## What the films leave behind is put away.
func film_over() -> void:
	figure.visible = false
	if _actor:
		_actor.visible = false
	if _stolen:
		_stolen.queue_free()
		_stolen = null

func _act_home() -> void: pass

func _act_strong() -> void:
	_actor.visible = true
	_actor.once("Cheer", 1.6)
	_actor.feel("joy", 3.0)
	Fx.sparkle(self, _actor.global_position + Vector3.UP, StoryProps.BRASS)

func _act_shadow() -> void:
	Sound.music("")
	super()

func _act_stop() -> void:
	_stopped = true
	super()

func _act_slump() -> void: stand_still(1.2)

## He has left the clock, and now one sees how tall he is.
func _act_rise() -> void:
	stand_still(0.0)
	_actor.visible = true
	_actor.position = RUG + Vector3(-0.35, 0, -0.2)
	_actor.rotation.y = PI
	_actor.loop("Idle")
	figure.visible = true
	figure.position = RUG + Vector3(0, -4.6, -5.6)
	figure.rotation.y = 0.0
	Sound.play("boss_phase")
	_tween().tween_property(figure, "position:y", 0.0, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _act_kneel() -> void:
	stand_still(0.0)
	_actor.visible = true
	_actor.position = RUG
	_actor.rotation.y = 0.35
	_actor.hold({})
	_actor.loop("Sit_Floor_Idle")
	_actor.life.keep_face("worried")
	figure.visible = true
	figure.position = RUG + Vector3(0.1, 0, -5.0)
	figure.rotation.y = 0.0
	_tween().tween_property(figure, "position:z", RUG.z - 2.3, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Out it comes, and he hangs it with the others.
func _act_pull() -> void:
	figure.reach(2.4)
	await _wait(0.9)
	if not is_inside_tree():
		return
	Sound.play("boss_slam")
	var key := _actor.key
	if key:
		key.reparent(self)
		_stolen = key
		var tw := create_tween()
		tw.tween_property(key, "position", figure.position + Vector3(0.9, 3.0, 1.0), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(key, "rotation", Vector3(0.4, 2.6, 0.6), 0.7)
		tw.tween_property(key, "position", figure.position + Vector3(0.75, 1.3, 0.95), 0.6)
		_actor.key = null
	_actor.squash(1.8)

func _act_fall() -> void:
	_actor.key_speed = 0.0
	_actor.loop("Lie_Idle")
	_actor.life.keep_face("sleepy")
	Sound.play("down")
	_tween().tween_property(figure, "position:z", RUG.z - 9.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	light(DARK, 2.2)

## The Great Key, too. Who did it is not to be seen: only that it is in pieces.
func _act_break() -> void:
	_actor.visible = false
	figure.visible = false
	super()
	light(DIM, 0.3)

func _act_globes() -> void:
	light(DIM, 0.1)
	super()
	_tween().tween_property(_lamp, "light_energy", 2.2, 0.2)
	_thief.visible = false      # he has a scene of his own

func _act_night() -> void:
	light(DARK, 0.6)
	_you.visible = true
	_you.position = RUG
	_you.rotation.y = 0.35
	_you.loop("Lie_Idle")
	_you.life.keep_face("sleepy")
	_you.key_speed = 0.0
	if _you.key:
		_you.key.visible = false

## A little light, and behind it an owl.
func _act_find() -> void:
	tic.reparent(self)
	tic.position = RUG + Vector3(5.2, 0, 0.7)
	tic.rotation = Vector3(0, -1.3, 0)
	_lamp.position = RUG + Vector3(4.6, 2.4, 2.4)
	_lamp.omni_range = 11.0
	_tween().tween_property(_lamp, "light_energy", 2.4, 0.9)
	_tween().tween_property(_lamp, "position:x", 1.6, 1.6)
	var tw := create_tween()
	for i in 4:      # she hops
		tw.tween_property(tic, "position", RUG + Vector3(5.2 - (i + 0.5) * 0.9, 0.35, 0.7), 0.16).set_ease(Tween.EASE_OUT)
		tw.tween_property(tic, "position", RUG + Vector3(5.2 - (i + 1) * 0.9, 0.0, 0.7), 0.16).set_ease(Tween.EASE_IN)

## Not a pretty one. It goes in, and it turns.
func _act_bent() -> void:
	tic.act("fix")
	_you.loop("Sit_Floor_Idle")
	_old_key = Toy.wind_up_key(Color("9a7a4a"))
	add_child(_old_key)
	_old_key.scale = Vector3.ONE * 1.1
	_old_key.position = RUG + Vector3(1.2, 1.7, -0.9)
	var from := _old_key.global_transform
	var there := func() -> Transform3D:      # a little askew, it was bent long ago
		return _you.key.global_transform * Transform3D(Basis.from_euler(Vector3(0.32, 0.2, _turned)), Vector3.ZERO) if _you.key else from
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_method(func(k: float): _old_key.global_transform = from.interpolate_with(there.call(), k), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): Sound.play("ui_equip"))
	for i in 3:
		tw.tween_method(func(angle: float):
			_turned = angle
			_old_key.global_transform = there.call(), i * 1.6, (i + 1) * 1.6, 0.3).set_trans(Tween.TRANS_BACK)
		tw.tween_callback(func(): Sound.play("room_wait"))

func _act_wake() -> void:
	if _old_key:
		_old_key.visible = false
	if _you.key:
		_you.key.visible = true
	_you.key_speed = 1.0
	_you.life.keep_face("calm")
	_you.loop("Idle")
	_you.squash(1.8)
	_you.feel("surprised", 1.4)
	Sound.play("revive")
	Fx.star(self, _you.global_position + Vector3.UP, 3.0, StoryProps.BRASS)
	_tween().tween_property(_lamp, "light_energy", 3.4, 0.4)
	_tween().tween_property(_over, "light_energy", 1.0, 1.6)

func _act_send() -> void:
	light(DIM, 1.2)
	tic.act("look")
	_you.once("Cheer", 1.4)
	_you.feel("joy", 3.0)
	Sound.music("menu")

func _act_away() -> void: pass
