class_name EggEmotes
## Three emotes that are jokes, too: Full Wind, Ribbons and Late Again. See Emotes, which calls these.

const OURS := ["power", "ribbons", "toast"]
const LATE := 2.2              ## seconds you have to run with the toast
const PEBBLES := 9
const MINT := Color("8ff0d8")
const RIBBONS := [Color("ff7eb0"), Color("6fc3ff")]

static func runs(id: String) -> bool: return id == "toast"

## The poses. Hands go to places of this very toy, like in Emotes.
static func act(e: Emotes, visual: CharacterVisual) -> void:
	match e.id:
		"power": _gather(e)
		"ribbons": _twirl(e, visual)

## Fists beside the hips, trembling more and more; then the head goes back and lets it out.
static func _gather(e: Emotes) -> void:
	var t := e._time
	var build := smoothstep(0.3, 2.8, t)
	var out := smoothstep(1.4, 3.0, t)
	e.updraft = build * 0.55 + sin(t * 17.0) * 0.05 * build
	e.turn.z = sin(t * 47.0) * 0.012 * build
	for s: float in [-1.0, 1.0]:
		var shake := sin(t * 31.0 + s) * 0.012 * build
		e._to(s, e._spot[Emotes._n("hip", s)] + Vector3(s * (0.05 + 0.05 * out), 0.04 + shake, 0.10 - 0.06 * out), Vector3(1.0, 0.0, -0.6))
	e._bend("spread", 0.26)
	e._bend("bow", lerpf(0.16, -0.12, out))
	e._bend("nod", lerpf(0.12, -0.20, out))
	e._bend("shrug", 0.03 * build)

## Three turns on one foot with the arms held out, and a finish: one hand up, one on the hip.
static func _twirl(e: Emotes, visual: CharacterVisual) -> void:
	var t := e._time
	var done := t > 3.7
	e.turn.y = TAU * 3.0 * smoothstep(0.2, 3.7, t)
	e.lift = 0.22 * smoothstep(0.2, 1.0, t) * (1.0 - smoothstep(3.4, 3.8, t))
	for s: float in [-1.0, 1.0]:
		var top: Vector2 = e._spot[Emotes._n("top", s)]
		e._to(s, e._arc(s, minf(top.x, 0.30 + 0.12 * sin(t * 3.0)), top.y, 0.95), Vector3(0.5, -0.8, -0.3))
	if done:
		e._to(1.0, e._up(1.0))
		e._to(-1.0, e._spot.hipr, Vector3(1.0, 0.1, -0.35))
		if e._new(1):      # there it is: exactly the same as before
			visual.flash(Color.WHITE, 0.4)
			visual.squash(-0.7)
	e._bend("footl", 0.0 if done else 0.7)
	e._bend("nod_side", -0.16 if done else 0.0)
	e._bend("nod", -0.08)
	e._bend("hips", 0.3 if done else 0.0)

## What comes with it. `extras` leaves together with the emote.
static func move(e: Emotes, visual: CharacterVisual, delta: float) -> void:
	if not e.id in OURS or not e._set:
		return
	if e.extras == null:
		e.extras = Node3D.new()
		if e.id == "toast":
			_toast(visual, e)
		else:
			visual.add_child(e.extras)
			if e.id == "power":
				_power(e.extras)
			else:
				_ribbons(e.extras)
				e.extras.scale = Vector3(1, 0, 1) * _room(e._space) + Vector3.UP
	var t := e._time
	match e.id:
		"power":
			for i in e.extras.get_child_count():
				var pebble: Node3D = e.extras.get_child(i)
				var a := i * TAU / PEBBLES + t * 0.35
				var high := smoothstep(0.4 + i * 0.16, 2.6 + i * 0.2, t) * (0.5 + (i * 7 % 5) * 0.28)
				pebble.position = LevelPlan.toward(a) * (0.98 + (i % 3) * 0.20) + Vector3.UP * (0.06 + high + sin(t * 2.2 + i) * 0.05 * high)
				pebble.rotation = Vector3(t * 0.7 + i, t * 0.9, i)
				pebble.scale = Vector3.ONE * maxf(e._weight, 0.02)
			var ray := int(t * 11.0)
			if visual.life.seen() and t > 0.8 and not e.ending() and e._new(ray):
				EmoteBit.add(visual, "ray", visual.global_position + LevelPlan.toward(ray * 2.4) * 0.85 + Vector3.UP * 0.2, Vector3(0, 2.6, 0), MINT, 0.34, 0.6, 0.0)
		"ribbons":
			for i in 2:
				var band: Node3D = e.extras.get_child(i)
				band.rotation.y = -t * 3.4 + i * PI
				band.scale = Vector3(1.0, smoothstep(0.1, 1.5, t), 1.0) * maxf(1.0 - smoothstep(3.5, 3.9, t) if not e.ending() else 0.0, 0.01)
		"toast": e.ran += delta if visual.waddle > 0.5 else 0.0
	if e.id == "toast":
		if e.ran >= LATE:
			_found(visual, "r_toast")
	elif not e.ending() and t > Emotes.KINDS[e.id][1] - 0.4:
		_found(visual, "r_power" if e.id == "power" else "r_ribbon")

## Whoever is close enough to see it has found it.
static func _found(visual: CharacterVisual, sticker: String) -> void:
	if Net.active and (Net.world == null or Net.world.mission.eggs.near(visual.global_position)):
		Stickers.find(sticker)

static func _power(on: Node3D) -> void:
	for i in PEBBLES:
		var pebble := Node3D.new()
		on.add_child(pebble)
		var size: float = [0.10, 0.07, 0.13][i % 3]
		Inked.put(pebble, "emote_pebble_%d" % (i % 3), func(kit: LevelKit): kit.ball(size, Vector3.ZERO, [Color("b8a9c9"), Color("cbbfd6"), Color("a79ab8")][i % 3], 6, Vector3(1.2, 0.8, 1.0)), Vector3.ZERO, 0.02)

## Around the widest hat, too.
static func _room(space: LookSpace) -> float:
	var wide := 0.85
	for y: float in [1.4, 1.6, 1.8, 2.0]:
		for s: float in [-1.0, 1.0]:
			while wide < 1.0 and space.head.at(Vector3(s * wide, y, 0.0)) < 0.05:
				wide += 0.03
	return wide / 0.85

static func _ribbons(on: Node3D) -> void:
	for i in 2:
		var kit := LevelKit.new()
		for k in 40:
			var points := []
			for step: int in [k, k + 1]:
				var a := step * 0.26
				var foot := LevelPlan.toward(a) * (0.92 + 0.12 * sin(step * 0.5)) + Vector3.UP * (0.12 + step * 0.052)
				points.append_array([foot, foot + Vector3.UP * 0.17])
			for side: float in [1.0, -1.0]:
				kit.quad(points[0], points[1], points[3], points[2], RIBBONS[i] if side > 0.0 else RIBBONS[i].lightened(0.35), points[0] * Vector3(1, 0, 1) * side)
		kit.node(on, Vector3.ZERO, LevelKit.tinted(false, 0.0, 0.35))

## A slice in the corner of the mouth.
static func _toast(visual: CharacterVisual, e: Emotes) -> void:
	visual._ride("head").add_child(e.extras)
	var slice := Node3D.new()
	e.extras.add_child(slice)
	var bite := Vector3(0.10, LookSpace.NECK + 0.10 * visual.head_size, 1.05)      # before the lips, or before a beard
	while bite.z > 0.2 and e._space.head.at(bite) > 0.05:
		bite.z -= 0.02
	slice.position = bite - Vector3(0, LookSpace.NECK, 0)
	slice.rotation = Vector3(0.35, 0.35, 0.25)
	Inked.put(slice, "emote_toast", func(kit: LevelKit):
		var crust := Color("b9773c")
		kit.box(Vector3(0.36, 0.36, 0.08), Vector3(0, -0.12, 0), crust, 0.05).box(Vector3(0.42, 0.14, 0.08), Vector3(0, 0.04, 0), crust, 0.05)
		kit.box(Vector3(0.28, 0.30, 0.02), Vector3(0, -0.11, 0.04), Color("ffdf9c"), 0.01).box(Vector3(0.34, 0.08, 0.02), Vector3(0, 0.03, 0.04), Color("ffdf9c"), 0.01)
		kit.box(Vector3(0.12, 0.10, 0.03), Vector3(0.02, -0.08, 0.055), Color("fff3b0"), 0.02), Vector3.ZERO, 0.018)

# --- The faces on the wheel ---

static func face(on: CanvasItem, id: String, at: Vector2, k: float) -> void:
	var ci := on.get_canvas_item()
	match id:
		"power":
			for i in 5:
				EmoteArt.stamp(ci, "ray", at + Vector2((i - 2) * 0.44, -0.98 - (0.22 if i % 2 == 0 else 0.0)) * k, k * 0.52, MINT, (i - 2) * 0.14)
			for s: float in [-1.0, 1.0]:
				on.draw_line(at + Vector2(s * 0.14, -0.30) * k, at + Vector2(s * 0.56, -0.48) * k, UiKit.INK, maxf(k * 0.12, 1.5), true)
				EmoteArt.stamp(ci, "puff", at + Vector2(s * 1.02, 0.72) * k, k * 0.34, Color("cbbfd6"))
		"ribbons":
			for s: float in [-1.0, 1.0]:
				for ink in [true, false]:
					var band := PackedVector2Array()
					for i in 11:
						band.append(at + Vector2(s * (0.86 + 0.24 * sin(i * 0.75)), -0.95 + i * 0.19) * k)
					on.draw_polyline(band, UiKit.INK if ink else RIBBONS[0 if s < 0.0 else 1], k * (0.36 if ink else 0.20), true)
			EmoteArt.stamp(ci, "star", at + Vector2(0, -1.02) * k, k * 0.56, UiKit.GOLD)
		"toast":
			for ink in [true, false]:
				var by := k * 0.09 if ink else 0.0
				var slice := HudArt.moved(HudArt.rounded(Rect2(-0.36, -0.32, 0.72, 0.68), 0.14), at + Vector2(0.52, 0.62) * k, k, 0.25)
				HudArt.fill(ci, HudArt.grown(slice, by), UiKit.INK if ink else Color("b9773c"))
			HudArt.fill(ci, HudArt.moved(HudArt.rounded(Rect2(-0.26, -0.22, 0.52, 0.48), 0.08), at + Vector2(0.52, 0.62) * k, k, 0.25), Color("ffdf9c"))
			for y: float in [-0.35, 0.05, 0.45]:
				on.draw_line(at + Vector2(-1.32, y) * k, at + Vector2(-1.04, y) * k, UiKit.INK, maxf(k * 0.10, 1.5), true)
