class_name EggProp
extends Node3D
## One of the small jokes: how it looks (EggModels) and what it does when somebody finds it.

const ROLL := 1.6              ## how long the die tumbles
const SONG := 33.5
const FACES := 20

var egg: Dictionary
var world: Node
var thing: Node3D              ## what moves when it is touched
var parts := {}                ## what EggModels wants to have moved, by name
var done := false
var _time := randf() * 9.0
var _sings := 0.0
var _busy := 0.0               ## a tween has the box in hand

func _init(the_egg: Dictionary, the_world: Node) -> void:
	egg = the_egg
	world = the_world
	position = egg.pos
	rotation.y = egg.yaw
	thing = Node3D.new()
	add_child(thing)
	parts = EggModels.build(egg.kind, self)
	if egg.size > 0.0:
		_solid(egg.size)

func _solid(radius: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var tub := CylinderShape3D.new()
	tub.radius = radius
	tub.height = 2.0
	shape.shape = tub
	shape.position.y = 1.0
	body.add_child(shape)
	body.name = "Body"
	add_child(body)

func _exit_tree() -> void:
	if _sings > 0.0 and Sound.tune() == "orla":
		Sound.music("")

# --- Always -----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	if egg.kind in EggLibrary.KINDS:
		EggLibrary.animate(self, _time, delta)
	elif egg.kind in EggCircus.KINDS:
		EggCircus.animate(self, _time, delta)
	match egg.kind:
		"tea":
			for i in parts.flames.size():
				parts.flames[i].scale = Vector3(1.0 + 0.06 * sin(_time * 5.0 + i), 1.0 + 0.13 * sin(_time * 7.0 + i * 1.7), 1.0)
				parts.flames[i].rotation.z = sin(_time * 3.0 + i * 2.1) * 0.09
			var sip := smoothstep(0.75, 1.0, sin(_time * 0.8))
			parts.cup.position.y = 1.02 + sip * 0.2
			parts.cup.rotation.z = sip * 0.5
		"biter":
			var lick := smoothstep(0.9, 1.0, sin(_time * 0.9))
			parts.tongue.position.z = 0.36 + lick * 0.34
			parts.lid.rotation.x = -lick * 0.16
		"tv": _dance()
		"stage": _sing(delta)
		"noodles":
			for i in 2:
				parts.steam[i].position.y = 1.72 + 0.12 * sin(_time * 1.6 + i * 2.0)
				parts.steam[i].rotation.y += delta * 0.5
		"fishing": parts.float.position.y = 0.1 + 0.03 * sin(_time * 2.0)
		"box":
			_busy = maxf(_busy - delta, 0.0)
			parts.feet.visible = _busy > 0.0 or done
			parts.eyes.visible = parts.feet.visible or fmod(_time, 9.0) < 0.5
			thing.position.y = absf(sin(_time * 11.0)) * 0.1 + 0.24 if _busy > 0.0 else 0.24 if done else 0.0
			thing.rotation.z = sin(_time * 11.0) * 0.07 if _busy > 0.0 else 0.0

func _dance() -> void:
	var on: bool = done or fmod(_time, 7.0) < 0.35      # now and then it flickers
	parts.light.visible = on
	parts.bones.visible = done
	if done:
		var beat := _time * 6.6
		parts.bones.position = Vector3(sin(beat * 0.5) * 0.12, 1.3 + absf(sin(beat)) * 0.05, 0.47)
		parts.bones.rotation.z = sin(beat * 0.5) * 0.16
		for s: float in [-1.0, 1.0]:
			parts["arm%d" % s].rotation.z = s * (0.6 + 1.1 * maxf(sin(beat * 0.5) * s, 0.0))
			parts["leg%d" % s].rotation.z = s * (0.15 + 0.45 * maxf(-sin(beat * 0.5) * s, 0.0))

# --- Orla -------------------------------------------------------------------------------------

func singing() -> bool: return _sings > 0.0

func sing() -> void:
	_sings = SONG

## Everybody hears her who is close enough, and nobody else.
func _hear() -> void:
	var here: bool = _sings > 0.0 and world.mission.eggs.near(global_position, 30.0 if Sound.tune() == "orla" else 24.0)
	if here == (Sound.tune() == "orla"):
		return
	if here:
		Sound.music("orla")
	else:
		_hush()

func _hush() -> void:
	if Sound.tune() == "orla":
		Sound.music(world.realm.plan.world.music)

func _sing(delta: float) -> void:
	if _sings > 0.0:
		_sings = maxf(_sings - delta, 0.0) if world.mission.eggs.quiet() else 0.0
		_hear()
	var up := 1.0 if _sings > 0.0 else 0.0
	var beat := _time * TAU * EggModels.BEAT
	var doll: Node3D = parts.doll
	parts.up = lerpf(parts.get("up", 0.0), up, 1.0 - exp(-4.0 * delta))
	var on: float = parts.up
	doll.position.y = 0.5 + absf(sin(beat * 0.5)) * 0.06 * on
	doll.rotation = Vector3(0.12 * (1.0 - on), sin(beat * 0.25) * 0.4 * on, sin(beat * 0.5) * 0.09 * on)
	parts.skirt.scale = Vector3(1.0, 1.0 + sin(beat) * 0.08 * on, 1.0)      # the bellows breathe
	parts.mouth.scale.y = 0.25 + on * (0.5 + 0.5 * absf(sin(beat * 0.5)))
	parts.key.rotation.z += delta * 3.0 * on
	for s: float in [-1.0, 1.0]:
		parts["arm%d" % s].rotation.z = s * lerpf(0.25, 1.3 + 0.6 * sin(beat * 0.5 + s), on)
	for i in parts.fans.size():
		parts.fans[i].position.y = absf(sin(beat * 0.5 + i * 0.5)) * 0.14 * on
		parts.sticks[i].rotation.z = sin(beat * 0.5 + i * 0.2) * 0.55 * on

# --- When something happens -------------------------------------------------------------------

func _shake(amount := 0.12) -> void:
	var tw := thing.create_tween()
	for i in 4:
		tw.tween_property(thing, "rotation:z", amount * (1.0 if i % 2 == 0 else -1.0) * (1.0 - i * 0.22), 0.05)
	tw.tween_property(thing, "rotation:z", 0.0, 0.05)

## One hit, one roll or one quiet second closer.
func step(by: int) -> void:
	EggLibrary.step(self, by)
	match egg.kind:
		"spoon": thing.create_tween().tween_property(thing, "position:y", by * 0.07, 0.3).set_trans(Tween.TRANS_BACK)
		"fishing":
			var tw: Tween = parts.float.create_tween()
			tw.tween_property(parts.float, "scale", Vector3(1, 0.4, 1), 0.12)
			tw.tween_property(parts.float, "scale", Vector3.ONE, 0.2)
		"mint":
			EggModels.tape(thing, by)
			_shake(0.05)
			Sound.play("ui_equip", global_position)
		"phone":
			EggModels.crack(self, by)
			_shake(0.05)
			Fx.dust(get_parent(), global_position, Color("e8c98a"), 8, 0.3)
		"bottle", "piece":
			_shake()
			thing.create_tween().tween_property(thing, "position:y", by * 0.1, 0.2)
			Fx.dust(get_parent(), global_position, Color("e8c98a") if egg.kind == "bottle" else Color("fff0d2"), 8, 0.3)
		"tinycar":
			_shake(0.08)
			Sound.play("bubble", global_position)
		"screen", "shortcut":
			_shake(0.12 if egg.kind == "screen" else 0.03)
			Fx.star(get_parent(), world.bent(global_position) + Vector3.UP * 1.5, 1.2, UiKit.CREAM)

## Walks there and sits down again.
func go(to: Vector3, seconds: float) -> void:
	_busy = seconds
	create_tween().tween_property(self, "position", to, seconds)

func roll(number: int) -> void:
	var die: Node3D = parts.die
	die.set_meta("number", number)
	var end := EggModels.face_up(number, global_basis.inverse() * (LevelPlan.toward(GameCamera.YAW) + Vector3.UP * 1.1).normalized())
	var from := die.quaternion
	var tw := die.create_tween()
	tw.tween_method(func(t: float): die.quaternion = Quaternion(Vector3(0.6, 0.3, 0.74).normalized(), (1.0 - t) * TAU * 2.0) * from.slerp(end.get_rotation_quaternion(), t), 0.0, 1.0, ROLL).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var hop := die.create_tween()
	for h: float in [1.3, 0.5]:
		hop.tween_property(die, "position:y", EggModels.DIE + h, ROLL * 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(die, "position:y", EggModels.DIE, ROLL * 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Fx.pop_text(get_parent(), world.bent(global_position) + Vector3.UP * 0.6, str(number), UiKit.GOLD if number >= 14 else UiKit.CREAM, 110)
		Sound.play("item_rare" if number == 20 else "ui_equip", global_position))

## Found. `instant` for somebody who comes later.
func finish(instant: bool) -> void:
	if done:
		return
	done = true
	var at := global_position
	var over := Vector3.UP * 1.2
	if not instant and egg.kind not in ["stage", "die"]:
		Fx.sparkle(get_parent(), at + Vector3.UP * 0.5, UiKit.GOLD)
	EggLibrary.finish(self, instant, world.bent(at) + Vector3.UP * 2.4)
	EggCircus.finish(self, instant)
	match egg.kind:
		"spoon":
			if instant:
				return
			var tw := thing.create_tween()      # it comes out, shines, and goes back to wait for the next one
			tw.tween_property(thing, "position:y", 1.1, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(thing, "rotation:y", TAU, 1.6)
			tw.tween_callback(func(): Fx.star(get_parent(), world.bent(at) + Vector3.UP * 3.0, 2.6, UiKit.GOLD))
			tw.tween_interval(1.4)
			tw.tween_property(thing, "position:y", 0.0, 0.25).set_ease(Tween.EASE_IN)
		"biter":
			thing.visible = false
			get_node("Body").queue_free()
			if not instant:
				Fx.dust(get_parent(), at, Color("a9764a"), 14, 0.5)
		"screen":
			parts.words.mesh = EggModels.letters("1%", 0.34, 1.0, Color("46e8f0")).mesh
			parts.bar.scale.x = 0.05
			if not instant:
				Fx.pop_text(get_parent(), world.bent(at) + over, "100%!", UiKit.GOLD, 84)
				_shake()
		"mint": EggModels.tape(thing, 3)
		"fishing", "piece", "bottle", "shelf":
			var catch_: Node3D = parts.catch
			catch_.visible = true
			if instant:
				catch_.position = parts.rest
				return
			var up := catch_.create_tween()
			up.tween_property(catch_, "position", parts.rest * 0.5 + Vector3.UP * 2.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			up.parallel().tween_property(catch_, "rotation:y", TAU, 0.7)
			up.tween_property(catch_, "position", parts.rest, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"phone":
			for i in 3:
				EggModels.crack(self, i + 1)
			if not instant:
				_shake(0.05)
				Fx.dust(get_parent(), at, Color("e8c98a"), 16, 0.5)
				Fx.star(get_parent(), world.bent(at) + over, 2.4, UiKit.CREAM)
		"pawn":
			if not instant:
				var tw := thing.create_tween()
				for i in 3:
					tw.tween_property(thing, "position:y", 0.5, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					tw.tween_property(thing, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"die":
			if not instant:
				thing.create_tween().tween_property(thing, "scale", Vector3.ONE * 0.02, 0.3).set_delay(1.4).set_ease(Tween.EASE_IN)
				get_tree().create_timer(1.8).timeout.connect(_leave)
			else:
				_leave()

func _leave() -> void:
	thing.visible = false
	if has_node("Body"):
		get_node("Body").queue_free()
