class_name EmoteArt
## The pictures of the emotes: small paper shapes, and a toy's face for the wheel.

const SKIN := Color("ffd2a1")

## A flat shape about 1 wide around the middle, y down, as a few outlines.
static func shape(what: String) -> Array[PackedVector2Array]:
	match what:
		"note":
			return [PackedVector2Array([Vector2(-0.02, -0.5), Vector2(0.40, -0.34), Vector2(0.42, -0.08), Vector2(0.10, -0.22), Vector2(0.10, 0.32), Vector2(-0.02, 0.32)]), HudArt.ellipse(Vector2(-0.12, 0.33), 0.24, 0.17, 16)]
		"tear":
			var drop := PackedVector2Array([Vector2(0, -0.52)])
			for i in 13:
				drop.append(Vector2(0, 0.14) + Vector2.from_angle(-0.35 + (PI + 0.7) * i / 12.0) * 0.34)
			return [drop]
		"zzz": return [PackedVector2Array([Vector2(-0.38, -0.42), Vector2(0.38, -0.42), Vector2(0.38, -0.22), Vector2(-0.06, 0.20), Vector2(0.38, 0.20), Vector2(0.38, 0.42), Vector2(-0.40, 0.42), Vector2(-0.40, 0.22), Vector2(0.04, -0.20), Vector2(-0.38, -0.20)])]
		"confetti": return [PackedVector2Array([Vector2(-0.45, -0.28), Vector2(0.45, -0.28), Vector2(0.45, 0.28), Vector2(-0.45, 0.28)])]
		"ray": return [PackedVector2Array([Vector2(-0.10, -0.5), Vector2(0.10, -0.5), Vector2(0.16, 0.4), Vector2(-0.16, 0.4)])]
		"swish":       # two bent lines beside something that moves
			var out: Array[PackedVector2Array] = []
			for row in 2:
				var line := PackedVector2Array()
				for i in 9:
					line.append(Vector2(0, 0.75) + Vector2.from_angle(-PI / 2 + lerpf(-0.42, 0.42, i / 8.0)) * (1.12 - row * 0.32))
				for i in 9:
					line.append(Vector2(0, 0.75) + Vector2.from_angle(-PI / 2 + lerpf(0.36, -0.36, i / 8.0)) * (1.0 - row * 0.32))
				out.append(line)
			return out
		"star": return [HudArt.wavy(Vector2.ZERO, 0.5, 4, 0.36, true)]
		"puff": return [HudArt.wavy(Vector2.ZERO, 0.5, 6, 0.84, false)]
	return []

## A shape on a control, with its ink edge.
static func stamp(ci: RID, what: String, at: Vector2, size: float, color: Color, turn := 0.0) -> void:
	for ink in [true, false]:
		for part in shape(what):
			var points := HudArt.moved(part, at, size, turn)
			HudArt.fill(ci, HudArt.grown(points, size * 0.09) if ink else points, UiKit.INK if ink else color)

## The face that goes with an emote, r = half its height.
static func face(on: CanvasItem, id: String, at: Vector2, r: float) -> void:
	var ci := on.get_canvas_item()
	var head := Color("ff8f78") if id == "angry" else SKIN
	at += {"laugh": Vector2(0, r * 0.06), "sleep": Vector2(-r * 0.10, r * 0.10), "flex": Vector2(0, -r * 0.12)}.get(id, Vector2.ZERO)
	var k: float = r * {"flex": 0.70, "power": 0.74, "ribbons": 0.78, "toast": 0.86, "clap": 0.86, "wave": 0.86, "dance": 0.84, "sleep": 0.86}.get(id, 0.94)
	if id == "flex":
		_arms(ci, at, k)
	HudArt.disc(ci, at, k + r * 0.09, UiKit.INK)
	HudArt.disc(ci, at, k, head)
	for s: float in [-1.0, 1.0]:
		HudArt.fill(ci, HudArt.ellipse(at + Vector2(s * 0.62, 0.22) * k, k * 0.17, k * 0.11, 14), Color("ff8f8a", 0.75))
		_eye(on, id, at + Vector2(s * 0.36, -0.12) * k, k, s)
	_mouth(on, id, at, k)
	match id:
		"dance":
			stamp(ci, "note", at + Vector2(0.98, -0.72) * k, k * 0.80, Color("6fc3ff"), 0.15)
			stamp(ci, "note", at + Vector2(-1.02, -0.55) * k, k * 0.62, Color("ff7eb0"), -0.2)
		"cheer":
			for i in 5:
				stamp(ci, "confetti", at + Vector2.from_angle(-PI * (0.12 + 0.19 * i)) * k * 1.16, k * 0.30, Emotes.PAINTS[i % 4], i * 1.1)
		"cry":
			for s: float in [-1.0, 1.0]:
				stamp(ci, "tear", at + Vector2(s * 0.44, 0.30) * k, k * 0.46, Color("6fc3ff"))
		"laugh":
			for s: float in [-1.0, 1.0]:
				stamp(ci, "tear", at + Vector2(s * 0.86, -0.12) * k, k * 0.34, Color("8fd6ff"), s * -0.9)
		"angry":
			for s: float in [-1.0, 1.0]:
				stamp(ci, "puff", at + Vector2(s * 1.02, -0.50) * k, k * 0.52, UiKit.CREAM)
		"sleep":
			stamp(ci, "zzz", at + Vector2(0.72, -0.72) * k, k * 0.48, Color("cfe4ff"), 0.1)
			stamp(ci, "zzz", at + Vector2(1.18, -1.12) * k, k * 0.34, Color("cfe4ff"), 0.1)
		"wave": _hand(ci, at + Vector2(0.88, 0.52) * k, k * 0.50, 0.35)
		"clap":
			_hand(ci, at + Vector2(-0.24, 0.92) * k, k * 0.44, 0.30)
			_hand(ci, at + Vector2(0.24, 0.92) * k, k * 0.44, -0.30)
		"power", "ribbons", "toast": EggEmotes.face(on, id, at, k)
		"flex": stamp(ci, "star", at + Vector2(1.14, -0.98) * k, k * 0.62, UiKit.GOLD)

static func _eye(on: CanvasItem, id: String, at: Vector2, k: float, s: float) -> void:
	var thick := maxf(k * 0.11, 1.5)
	match id:
		"laugh", "cheer", "dance", "clap", "ribbons": on.draw_arc(at + Vector2(0, k * 0.10), k * 0.17, -PI * 0.93, -PI * 0.07, 10, UiKit.INK, thick, true)
		"cry", "sleep": on.draw_arc(at - Vector2(0, k * 0.04), k * 0.17, PI * 0.08, PI * 0.92, 10, UiKit.INK, thick, true)
		_: HudArt.fill(on.get_canvas_item(), HudArt.ellipse(at, k * 0.105, k * 0.15, 14), UiKit.INK)
	if id == "angry":
		on.draw_line(at + Vector2(-s * 0.22, -0.12) * k, at + Vector2(s * 0.24, -0.36) * k, UiKit.INK, thick * 1.2, true)
	elif id == "cry":
		on.draw_line(at + Vector2(-s * 0.18, -0.36) * k, at + Vector2(s * 0.20, -0.22) * k, UiKit.INK, thick, true)
	elif id == "flex":
		on.draw_line(at + Vector2(-0.20, -0.30 - 0.08 * s) * k, at + Vector2(0.20, -0.30 - 0.08 * s) * k, UiKit.INK, thick, true)

static func _mouth(on: CanvasItem, id: String, at: Vector2, k: float) -> void:
	var thick := maxf(k * 0.11, 1.5)
	var ci := on.get_canvas_item()
	match id:
		"laugh", "cheer", "dance", "clap", "wave", "ribbons":
			var big := {"laugh": 0.42, "cheer": 0.34}.get(id, 0.28) as float
			var open := PackedVector2Array()
			for i in 13:
				open.append(at + Vector2(0, k * 0.24) + Vector2.from_angle(PI * i / 12.0) * Vector2(big, big * 0.95) * k)
			HudArt.fill(ci, open, UiKit.INK)
			HudArt.fill_inside(ci, HudArt.ellipse(at + Vector2(0, 0.30 + big * 0.85) * k, big * 0.62 * k, big * 0.42 * k, 14), open, Color("ff6f7d"))
		"cry": HudArt.fill(ci, HudArt.ellipse(at + Vector2(0, 0.50) * k, k * 0.20, k * 0.16, 16), UiKit.INK)
		"sleep": HudArt.fill(ci, HudArt.ellipse(at + Vector2(0, 0.42) * k, k * 0.10, k * 0.09, 12), UiKit.INK)
		"angry": on.draw_arc(at + Vector2(0, 0.66) * k, k * 0.26, -PI * 0.88, -PI * 0.12, 12, UiKit.INK, thick, true)
		_: on.draw_arc(at + Vector2(0.04, 0.20) * k, k * 0.27, PI * 0.12, PI * 0.80, 12, UiKit.INK, thick, true)

static func _hand(ci: RID, at: Vector2, size: float, turn: float) -> void:
	for ink in [true, false]:
		var more := size * 0.16 if ink else 0.0
		var color := UiKit.INK if ink else SKIN.lightened(0.12)
		for i in 4:      # fingers and a thumb
			var a: float = turn + [-0.95, -0.36, 0.05, 0.44][i]
			var tip: Vector2 = at + Vector2(sin(a), -cos(a)) * size * [0.62, 0.92, 0.96, 0.86][i]
			for part in 4:
				HudArt.disc(ci, at.lerp(tip, 0.4 + 0.2 * part), size * 0.19 + more, color)
		HudArt.disc(ci, at, size * 0.44 + more, color)

## Two strong arms behind a small head.
static func _arms(ci: RID, at: Vector2, k: float) -> void:
	for ink in [true, false]:
		var more := k * 0.13 if ink else 0.0
		for s: float in [-1.0, 1.0]:
			var elbow := at + Vector2(s * 1.38, 0.95) * k
			for i in 7:
				HudArt.disc(ci, (at + Vector2(0, 1.05) * k).lerp(elbow, i / 6.0), k * 0.27 + more, UiKit.INK if ink else SKIN)
				HudArt.disc(ci, elbow.lerp(at + Vector2(s * 1.16, -0.05) * k, i / 6.0), k * 0.22 + more, UiKit.INK if ink else SKIN)
			HudArt.disc(ci, at + Vector2(s * 0.86, 0.72) * k, k * 0.32 + more, UiKit.INK if ink else SKIN)      # the muscle
			HudArt.disc(ci, at + Vector2(s * 1.14, -0.12) * k, k * 0.27 + more, UiKit.INK if ink else SKIN)
