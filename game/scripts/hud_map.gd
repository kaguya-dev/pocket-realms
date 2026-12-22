class_name HudMap
## What both maps share: turning the mission's map() into flat shapes, with "up" on the map
## being "up" on the screen, and the little symbols drawn on them.

const PAPER := Color("f3dfb0")
const COLORS := {"here": Color("8fd65a"), "beaten": Color("c4d98a"), "open": Color("ffd766"), "locked": Color("c9a98f"), "unknown": Color("dcc69a")}

static func flat(pos: Vector3) -> Vector2:
	var turned := pos.rotated(Vector3.UP, -GameCamera.YAW)
	return Vector2(turned.x, turned.z)

## {rooms: [{shape, at, kind, name, status}], bridges, chests, goal}, all in flat coordinates.
static func flatten(map: Dictionary) -> Dictionary:
	var out := {"rooms": [], "bridges": [], "chests": [], "goal": null}
	for room in map.get("rooms", []):
		var shape := PackedVector2Array()
		for p: Vector2 in room.outline:
			shape.append(flat(Vector3(p.x, 0, p.y)))
		out.rooms.append({"shape": shape, "at": flat(room.center), "kind": room.kind, "name": room.name, "status": room.status})
	for bridge in map.get("bridges", []):
		out.bridges.append({"from": flat(bridge.from), "to": flat(bridge.to), "open": bridge.open})
	for chest in map.get("chests", []):
		out.chests.append({"at": flat(chest.pos), "opened": chest.opened})
	if map.get("goal") is Vector3:
		out.goal = flat(map.goal)
	return out

# --- Symbols. `s` is roughly half their size --------------------------------------------

## What stands on a room: how it is going, or what kind of place it is.
static func mark(on: CanvasItem, room: Dictionary, at: Vector2, s: float) -> void:
	var ci := on.get_canvas_item()
	match room.status:
		"unknown": HudArt.text(on, "?", at, int(s * 2.4), UiKit.CREAM)
		"locked": padlock(ci, at, s)
		"beaten": tick(ci, at, s)
		_:
			if room.kind == "arena":
				crown(ci, at, s)

static func padlock(ci: RID, at: Vector2, s: float) -> void:
	var arch := HudArt.ellipse(at - Vector2(0, s * 0.3), s * 0.5, s * 0.6, 20)
	HudArt.fill(ci, HudArt.grown(arch, 2.5), UiKit.INK)
	HudArt.fill(ci, arch, Color("c9d6e2"))
	HudArt.fill(ci, HudArt.ellipse(at - Vector2(0, s * 0.3), s * 0.24, s * 0.34, 16), UiKit.INK)
	var body := HudArt.rounded(Rect2(at + Vector2(-0.75, -0.25) * s, Vector2(1.5, 1.15) * s), s * 0.25)
	HudArt.fill(ci, HudArt.grown(body, 2.5), UiKit.INK)
	HudArt.fill(ci, body, UiKit.GOLD)
	HudArt.disc(ci, at + Vector2(0, s * 0.3), s * 0.2, UiKit.INK)

static func tick(ci: RID, at: Vector2, s: float) -> void:
	for part in Geometry2D.offset_polyline(PackedVector2Array([at + Vector2(-0.65, 0.05) * s, at + Vector2(-0.15, 0.55) * s, at + Vector2(0.75, -0.6) * s]), s * 0.2, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		HudArt.fill(ci, HudArt.grown(part, 2.5), UiKit.INK)
		HudArt.fill(ci, part, Color("e8ffd0"))

static func crown(ci: RID, at: Vector2, s: float) -> void:
	var shape := HudArt.moved(PackedVector2Array([Vector2(-0.8, 0.6), Vector2(-0.95, -0.5), Vector2(-0.45, -0.05), Vector2(0, -0.8), Vector2(0.45, -0.05), Vector2(0.95, -0.5), Vector2(0.8, 0.6)]), at, s)
	HudArt.fill(ci, HudArt.grown(shape, 2.5), UiKit.INK)
	HudArt.fill(ci, shape, UiKit.CORAL)

static func chest(ci: RID, at: Vector2, s: float, opened: bool) -> void:
	var box := Rect2(at - Vector2(1.0, 0.7) * s, Vector2(2.0, 1.4) * s)
	HudArt.fill(ci, HudArt.rounded(box.grow(2), s * 0.4), UiKit.INK)
	HudArt.fill(ci, HudArt.rounded(box, s * 0.35), Color("8a6a5a") if opened else Color("c4743f"))
	HudArt.fill(ci, HudArt.rounded(Rect2(at - Vector2(0.28, 0.35) * s, Vector2(0.56, 0.7) * s), 1), UiKit.INK if opened else UiKit.GOLD)

## The red cross every treasure map needs.
static func cross(ci: RID, at: Vector2, s: float) -> void:
	for grow: float in [2.5, 0.0]:
		for turn: float in [0.7, 0.7 + PI / 2.0]:
			var bar := HudArt.moved(HudArt.rounded(Rect2(-s, -s * 0.26, s * 2.0, s * 0.52), s * 0.2), at, 1.0, turn)
			HudArt.fill(ci, HudArt.grown(bar, grow) if grow > 0.0 else bar, UiKit.INK if grow > 0.0 else HudArt.RED)

## A player: a dot in their colour. Yours points where you look; a fallen friend's blinks.
static func pawn(ci: RID, player: Player, at: Vector2, s: float) -> void:
	var color := GameData.SLOT_COLORS[player.slot]
	if player.is_local:
		var look := flat(Vector3(sin(player.visual.rotation.y), 0, cos(player.visual.rotation.y))).angle()
		var arrow := HudArt.moved(PackedVector2Array([Vector2(1.5, 0), Vector2(-1.0, -1.05), Vector2(-0.5, 0), Vector2(-1.0, 1.05)]), at, s, look)
		HudArt.fill(ci, HudArt.grown(arrow, 3.0), UiKit.INK)
		HudArt.fill(ci, arrow, color)
		return
	if player.is_down():
		HudArt.disc(ci, at, s * (1.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)), Color(HudArt.RED, 0.6))
	HudArt.disc(ci, at, s + 4.0, UiKit.INK)
	HudArt.disc(ci, at, s + 1.8, UiKit.CREAM)      # keeps a green friend visible on a green room
	HudArt.disc(ci, at, s, Color("8a7a9a") if player.is_down() else color)
