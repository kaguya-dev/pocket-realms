class_name EggEmotes
## Three emotes that are jokes, too: Full Wind, Ribbons and Late Again. See Emotes, which calls these.

const OURS := ["power", "ribbons", "toast"]
const LATE := 2.2              ## seconds you have to run with the toast
const PEBBLES := 9
const MINT := Color("8ff0d8")
const RIBBONS := [Color("ff7eb0"), Color("6fc3ff")]

static func runs(id: String) -> bool: return id == "toast"

## Moves the toy and what comes with it. `extras` leaves together with the emote.
static func move(e: Emotes, visual: CharacterVisual, delta: float) -> void:
	if not e.id in OURS:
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
	var t := e._time
	match e.id:
		"power":
			var build := smoothstep(0.3, 2.8, t)
			e.updraft = build * 0.55 + sin(t * 17.0) * 0.05 * build
			e.turn.z = sin(t * 47.0) * 0.012 * build
			for i in e.extras.get_child_count():
				var pebble: Node3D = e.extras.get_child(i)
				var a := i * TAU / PEBBLES + t * 0.35
				var high := smoothstep(0.4 + i * 0.16, 2.6 + i * 0.2, t) * (0.5 + (i * 7 % 5) * 0.28)
				pebble.position = LevelPlan.toward(a) * (0.95 + (i % 3) * 0.22) + Vector3.UP * (0.06 + high + sin(t * 2.2 + i) * 0.05 * high)
				pebble.rotation = Vector3(t * 0.7 + i, t * 0.9, i)
				pebble.scale = Vector3.ONE * maxf(e._weight, 0.02)
			if e._count % 4 == 0 and visual.life.seen() and t > 0.8 and not e.ending():
				var a := e._count * 2.4
				EmoteBit.add(visual, "ray", visual.global_position + LevelPlan.toward(a) * 0.85 + Vector3.UP * 0.2, Vector3(0, 2.6, 0), MINT, 0.34, 0.6, 0.0)
		"ribbons":
			e.turn.y = TAU * 3.0 * smoothstep(0.2, 3.7, t)
			e.lift = 0.22 * smoothstep(0.2, 1.0, t) * (1.0 - smoothstep(3.4, 3.8, t))
			for i in 2:
				var band: Node3D = e.extras.get_child(i)
				band.rotation.y = -t * 3.4 + i * PI
				band.scale = Vector3(1.0, smoothstep(0.1, 1.5, t), 1.0) * maxf(1.0 - smoothstep(3.5, 3.9, t) if not e.ending() else 0.0, 0.01)
			if t > 3.7 and t - delta <= 3.7 and not e.ending():      # there it is: exactly the same as before
				visual.flash(Color.WHITE, 0.4)
				visual.squash(-0.7)
	if e.id == "toast":
		e.ran += delta if visual.waddle > 0.5 else 0.0
		if e.ran >= LATE:
			_found(visual, "r_toast")
	elif not e.ending() and t > Emotes.KINDS[e.id][1] - 0.4:
		_found(visual, "r_power" if e.id == "power" else "r_ribbon")

static func strike(e: Emotes, life: LookLife, w: float) -> void:
	var t := e._time
	match e.id:
		"power":
			for s: float in [-1.0, 1.0]:
				var shake := sin(t * 41.0 + s) * 0.05
				e._arm(life, s, Vector3(0.75, -0.62, -0.05 + shake), Vector3(0.25, -0.35 + shake, 0.80), w)
				life.bend("upperleg." + Emotes._lr(s), Vector3.BACK, 0.26 * s * w)
			life.bend("chest", Vector3.RIGHT, (0.16 - 0.30 * smoothstep(1.2, 3.0, t)) * w)
			life.bend("head", Vector3.RIGHT, (0.10 - 0.34 * smoothstep(1.2, 3.0, t)) * w)
		"ribbons":
			var end := smoothstep(3.5, 3.8, t)
			e._arm(life, 1.0, Vector3(0.80, 0.45, 0.1).lerp(Vector3(0.45, 0.95, 0.1), end), Vector3(0.75, 0.60, 0.1).lerp(Vector3(0.15, 1.0, 0.1), end), w)
			e._arm(life, -1.0, Vector3(0.80, 0.45, 0.1).lerp(Vector3(0.80, -0.50, 0.1), end), Vector3(0.75, 0.60, 0.1).lerp(Vector3(-0.75, -0.20, 0.35), end), w)
			life.bend("lowerleg.l", Vector3.RIGHT, 0.9 * (1.0 - end) * w)
			life.bend("head", Vector3.BACK, 0.14 * end * w)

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
	slice.position = Vector3(0.10, 0.10, 0.62) * visual.head_size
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
