class_name EggCircus
## The small finds of the Wind-Up Circus. Everything faces +Z, the camera, as in EggModels.

const KINDS := ["frontrow", "vanisher", "tinycar"]
const K = preload("res://scripts/circus_kit.gd")

static func build(kind: String, prop: EggProp) -> Dictionary: return Callable(EggCircus, "_" + kind).call(prop.thing, prop)

## Row one, seat one. Somebody sat here on the night it went quiet, and nobody has dared to take the rope away.
static func _frontrow(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_frontrow", func(kit: LevelKit):
		for side: float in [-1.0, 1.0]:
			kit.lathe([[0.16, 0.0, K.GOLD], [0.14, 0.06, K.GOLD], [0.04, 0.1, K.GOLD], [0.04, 0.78, K.GOLD], [0.09, 0.84, K.GOLD], [0.0, 0.94, K.GOLD]], 10, Vector3(side * 1.05, 0, 0.55))
			for i in 7:
				var t := (i + 0.5) / 14.0
				kit.ball(0.06, Vector3(side * (1.05 - t * 2.1), 0.78 - sin(t * PI) * 0.3, 0.55), K.RED, 7)
			kit.box(Vector3(0.16, 0.5, 0.8), Vector3(side * 0.5, 0.52, -0.2), K.DARK, 0.05)
		kit.box(Vector3(1.0, 0.24, 0.8), Vector3(0, 0.36, -0.2), K.WINE, 0.08).box(Vector3(1.0, 1.0, 0.22), Vector3(0, 0.86, -0.52), K.WINE, 0.1)
		K.star(kit, 0.22, Vector3(0, 1.08, -0.39), Basis.IDENTITY, K.GOLD)
		# A dent in the cushion, a glove, and a programme that nobody has opened.
		kit.ball(0.3, Vector3(0, 0.485, -0.16), K.WINE.darkened(0.25), 12, Vector3(1.1, 0.06, 0.8)))
	var sign := Node3D.new()
	sign.position = Vector3(0, 0.62, 0.62)
	on.add_child(sign)
	Inked.put(sign, "egg_frontrow_sign", func(kit: LevelKit): kit.box(Vector3(0.86, 0.34, 0.05), Vector3.ZERO, K.CREAM, 0.02).box(Vector3(0.62, 0.11, 0.02), Vector3(0, -0.075, 0.03), K.INK, 0.01), Vector3.ZERO, 0.02)
	EggModels._write(sign, "Reserved for", 0.15, 0.74, Vector3(0, 0.075, 0.04))
	return {"sign": sign}

## A hat, a cloth, and an assistant who has been gone since the second act.
static func _vanisher(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_vanisher", func(kit: LevelKit):
		kit.lathe([[0.5, 0.0, K.NAVY], [0.4, 0.62, K.NAVY], [0.52, 0.64, K.GOLD], [0.52, 0.7, K.GOLD], [0.0, 0.7, K.NAVY.lightened(0.1)]], 16)
		for i in 5: K.star(kit, 0.1, LevelPlan.toward(i * TAU / 5.0) * 0.47 + Vector3.UP * 0.32, Basis(Vector3.UP, i * TAU / 5.0), K.GOLD)
		kit.lathe([[0.24, 0.7, K.INK.lightened(0.16)], [0.22, 1.06, K.RED], [0.22, 1.12, K.INK.lightened(0.16)], [0.4, 1.14, K.INK.lightened(0.22)], [0.4, 1.17, K.INK.lightened(0.22)], [0.19, 1.15, K.INK], [0.0, 0.95, K.INK]], 14))
	var dove := EggModels._part(on, "egg_vanisher_dove", Vector3(0, 0.92, 0), func(kit: LevelKit):
		kit.ball(0.15, Vector3.ZERO, Color.WHITE, 12, Vector3(0.9, 0.9, 1.25)).ball(0.1, Vector3(0, 0.13, 0.12), Color.WHITE, 10).lathe([[0.03, 0.0, K.GOLD], [0.0, 0.08, K.GOLD]], 6, Vector3(0, 0.12, 0.2))
		for side: float in [-1.0, 1.0]: kit.ball(0.13, Vector3(side * 0.18, 0.05, -0.02), Color.WHITE, 9, Vector3(1.3, 0.3, 0.8)).ball(0.016, Vector3(side * 0.05, 0.16, 0.2), K.INK, 5))
	dove.visible = false
	return {"dove": dove}

## Eleven of them went in. The twelfth is still looking for the handle.
static func _tinycar(on: Node3D, _prop: EggProp) -> Dictionary:
	Inked.put(on, "egg_tinycar", func(kit: LevelKit):
		kit.box(Vector3(1.2, 0.42, 0.8), Vector3(0, 0.42, 0), K.RED, 0.14).box(Vector3(0.7, 0.4, 0.7), Vector3(-0.06, 0.78, 0), K.CREAM, 0.12).box(Vector3(0.54, 0.24, 0.72), Vector3(-0.06, 0.8, 0), K.INK, 0.05)
		for x: float in [-0.4, 0.4]:
			for z: float in [-0.4, 0.4]: kit.at(Vector3(x, 0.2, z), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -0.06, K.INK], [0.2, -0.05, K.INK], [0.2, 0.05, K.INK], [0.1, 0.07, K.GOLD], [0.0, 0.07, K.GOLD]], 12)
		kit.at(Vector3.ZERO)
		for z: float in [-0.24, 0.24]: kit.ball(0.09, Vector3(0.6, 0.48, z), K.BULB, 9)
		# Far too many eyes for one window, and a shoe in the door.
		for i in 4: kit.ball(0.05, Vector3(-0.24 + i * 0.12, 0.8 + 0.04 * (i % 2), 0.36), Color.WHITE, 7).ball(0.024, Vector3(-0.24 + i * 0.12, 0.8 + 0.04 * (i % 2), 0.405), K.INK, 5)
		kit.ball(0.13, Vector3(0.12, 0.3, 0.5), K.GOLD, 9, Vector3(1.6, 0.7, 1.0)))
	var out: Array = []
	for i in 3:
		var clown := HauntedKit.put(on, CircusClownLook.little(), DesertKit.clay(0.03), Vector3(-0.06, 0.4, 0))
		clown.scale = Vector3.ONE * 0.3
		clown.visible = false
		out.append(clown)
	return {"clowns": out}

static func animate(prop: EggProp, time: float, _delta: float) -> void:
	match prop.egg.kind:
		"frontrow": prop.parts.sign.rotation.z = 0.05 * sin(time * 1.3)
		"tinycar": prop.thing.position.y = 0.02 * absf(sin(time * 6.0))

static func finish(prop: EggProp, instant: bool) -> void:
	match prop.egg.kind:
		"vanisher":
			var dove: Node3D = prop.parts.dove
			dove.visible = not instant
			if instant: return
			var tw := dove.create_tween()
			tw.tween_property(dove, "position", Vector3(0, 2.0, 0.2), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(dove, "position", Vector3(4.0, 7.0, -3.0), 1.6).set_ease(Tween.EASE_IN)
			tw.tween_callback(dove.hide)
		"tinycar":
			for i in 3:
				var clown: Node3D = prop.parts.clowns[i]
				var to := Vector3(-0.8 + i * 0.8, 0, 1.0 + 0.2 * (i % 2))
				clown.visible = true
				if instant:
					clown.position = to
					continue
				var tw := clown.create_tween()
				tw.tween_interval(0.3 * i)
				tw.tween_method(func(t: float): clown.position = Vector3(-0.06, 0.4, 0).lerp(to, t) + Vector3.UP * sin(t * PI) * 1.2, 0.0, 1.0, 0.45)
