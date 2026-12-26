class_name HudMap
## What both maps share: turning the mission's map() into flat shapes, with "up" on the map being "up" on
## the screen, the islands as little sewn patches in the colours of their world, and the signs on them.

const PAPER := Color("f6e6bd")
const SEA := Color("cfe3df")
const WAVE := Color("8fbcc0")
const WOOD := Color("c98d55")
const BARRED := Color("e0566a")
const GRASS := {"grass": "8fd65a", "lip": "c4e88a", "path": "eabb7a"}      ## for a map without colours

static func flat(pos: Vector3) -> Vector2:
	return Transform2D(GameCamera.YAW, Vector2.ZERO) * Vector2(pos.x, pos.z)

## {rooms: [{shape, at, kind, name, status, paths, colors}], bridges, chests, goal, sign}, all in flat
## coordinates. `sign` changes when a map has to be drawn again.
static func flatten(map: Dictionary) -> Dictionary:
	var turn := Transform2D(GameCamera.YAW, Vector2.ZERO)
	var out := {"rooms": [], "bridges": [], "chests": [], "goal": null, "sign": ""}
	for room in map.get("rooms", []):
		var at := turn * Vector2(room.center.x, room.center.z)
		var paths: Array = room.get("paths", []).map(func(path): return Transform2D(0.0, at) * (turn * PackedVector2Array(path)))
		out.rooms.append({"shape": turn * PackedVector2Array(room.outline), "at": at, "kind": room.kind, "name": room.name, "status": room.status,
			"paths": paths, "colors": room.get("colors", GRASS)})
	for bridge in map.get("bridges", []):
		out.bridges.append({"from": flat(bridge.from), "to": flat(bridge.to), "open": bridge.open})
	for chest in map.get("chests", []):
		out.chests.append({"at": flat(chest.pos), "opened": chest.opened})
	if map.get("goal") is Vector3:
		out.goal = flat(map.goal)
	out.sign = str(out.rooms.map(func(r): return [r.status, r.name, r.at]), out.bridges.map(func(b): return b.open), out.chests)
	return out

# --- Land -----------------------------------------------------------------------------------

## The colour of an island: its own where you may go, washed out where you may not, paper where nobody was.
static func ground(room: Dictionary) -> Color:
	var grass := Color(room.colors.grass)
	match room.status:
		"unknown": return Color("e4cf9c")
		"locked": return grass.lerp(Color("cdb894"), 0.62)
	return grass.lerp(Color(room.colors.lip), 0.25)

## Everything that stays where it is. `put` turns flat metres into the map's own pixels, `s` is the size of the signs.
static func land(on: CanvasItem, map: Dictionary, put: Transform2D, s: float, all_signs := true) -> void:
	var ci := on.get_canvas_item()
	var zoom := put.get_scale().x
	HudArt.begin(ci)
	for bridge in map.bridges:
		_bridge(ci, put * Vector2(bridge.from), put * Vector2(bridge.to), bridge.open, zoom)
	for room in map.rooms:
		_island(ci, room, put, s)
	for chest in map.chests:
		if all_signs or not chest.opened:
			chest_sign(ci, put * chest.at, s * 0.62, chest.opened)
	for room in map.rooms:
		if all_signs or room.status != "beaten":
			mark(on, room, put * room.at, s)
	HudArt.end()

## Small waves wherever there is no land, always in the same places.
static func sea(on: CanvasItem, map: Dictionary, zoom: float) -> void:
	var ci := on.get_canvas_item()
	var box := Rect2(map.rooms[0].at, Vector2.ZERO)
	for room in map.rooms: box = box.expand(room.at)
	box = box.grow(48.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	HudArt.begin(ci)
	for i in int(box.get_area() / 190.0):
		var at := box.position + Vector2(rng.randf(), rng.randf()) * box.size
		if map.rooms.any(func(r): return at.distance_to(r.at) < 21.0): continue
		for side: float in [-1.0, 1.0]:
			HudArt.fill(ci, HudArt.arc(at * zoom + Vector2(side * 4.0, 0), 4.0, 1.7, PI * 1.12, PI * 1.88), WAVE)
	HudArt.end()

static func _island(ci: RID, room: Dictionary, put: Transform2D, s: float) -> void:
	var shape: PackedVector2Array = put * room.shape
	var color := ground(room)
	if room.status == "unknown":
		HudArt.fill(ci, shape, color)
		HudArt.stitches(ci, HudArt.closed(shape), s * 0.55, s * 0.5, 2.0, Color("8a5a3c"))
		return
	var known: bool = room.status != "locked"
	var edge := HudArt.grown(shape, 2.4)
	HudArt.fill(ci, HudArt.moved(edge, Vector2(0, s * 0.34)), UiKit.INK)
	HudArt.fill(ci, edge, UiKit.INK)
	HudArt.fill(ci, shape, color)
	var path := Color(room.colors.path).lerp(color, 0.0 if known else 0.55)
	for line in room.paths:
		for part in Geometry2D.offset_polyline(HudArt.moved(put * line, Vector2.ZERO, 100.0), s * 30.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
			for inside in Geometry2D.intersect_polygons(HudArt.moved(part, Vector2.ZERO, 0.01), shape):
				HudArt.fill(ci, inside, path)
	# The seam that holds the patch on the paper.
	HudArt.stitches(ci, HudArt.closed(HudArt.grown(shape, -s * 0.36)), s * 0.42, s * 0.36, 1.6, Color(color.lightened(0.55), 0.95 if known else 0.5))

static func _bridge(ci: RID, from: Vector2, to: Vector2, open: bool, zoom: float) -> void:
	var way := (to - from).normalized()
	var wide := maxf(3.4 * zoom, 7.0)
	var a := from - way * zoom * 1.2
	var b := to + way * zoom * 1.2
	HudArt.bar(ci, a, b, wide + 4.5, UiKit.INK)
	HudArt.bar(ci, a, b, wide, WOOD if open else Color("b8a58c"))
	var planks := maxi(2, int(a.distance_to(b) / 5.0))
	for i in range(1, planks):
		var at := a.lerp(b, i / float(planks))
		HudArt.bar(ci, at - way * 0.6, at + way * 0.6, wide, Color(UiKit.INK, 0.45))
	if not open:
		var side := way.orthogonal() * (wide * 0.5 + 5.0)
		var mid := a.lerp(b, 0.5)
		HudArt.bar(ci, mid - side * 1.25, mid + side * 1.25, 8.0, UiKit.INK)
		HudArt.bar(ci, mid - side, mid + side, 4.0, BARRED)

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

static func chest_sign(ci: RID, at: Vector2, s: float, opened: bool) -> void:
	var box := Rect2(at - Vector2(1.0, 0.7) * s, Vector2(2.0, 1.4) * s)
	HudArt.fill(ci, HudArt.rounded(box.grow(2), s * 0.4), UiKit.INK)
	HudArt.fill(ci, HudArt.rounded(box, s * 0.35), Color("8a6a5a") if opened else Color("c4743f"))
	HudArt.fill(ci, HudArt.rounded(Rect2(at - Vector2(0.28, 0.35) * s, Vector2(0.56, 0.7) * s), 1), UiKit.INK if opened else UiKit.GOLD)

## Where to go: a golden pennant, planted on the spot. Gold is the way everywhere, like the big arrow.
static func flag(ci: RID, at: Vector2, s: float) -> void:
	var pole := HudArt.rounded(Rect2(at + Vector2(-0.16, -1.9) * s, Vector2(0.32, 2.1) * s), s * 0.15)
	var cloth := HudArt.moved(PackedVector2Array([Vector2(0.1, -1.9), Vector2(1.7, -1.3), Vector2(0.1, -0.65)]), at, s)
	HudArt.fill(ci, HudArt.ellipse(at + Vector2(0, s * 0.15), s * 0.75, s * 0.36, 14), UiKit.INK)
	for shape in [pole, cloth]:
		HudArt.fill(ci, HudArt.grown(shape, 2.6), UiKit.INK)
	HudArt.fill(ci, pole, UiKit.CREAM)
	HudArt.fill(ci, cloth, UiKit.GOLD)

## Something lies further out this way: a small tongue on the outer side of a sign.
static func tongue(ci: RID, at: Vector2, way: Vector2, s: float, color: Color) -> void:
	var tip := HudArt.moved(PackedVector2Array([Vector2(1.0, 0), Vector2(0.0, -0.75), Vector2(0.0, 0.75)]), at, s, way.angle())
	HudArt.fill(ci, HudArt.grown(tip, 2.2), UiKit.INK)
	HudArt.fill(ci, tip, color)

## A player: a dot in their colour. Yours points where you look; a fallen friend's blinks.
static func pawn(ci: RID, player: Player, at: Vector2, s: float) -> void:
	var color := GameData.SLOT_COLORS[player.slot]
	if player.is_local:
		var look := flat(Vector3(sin(player.visual.rotation.y), 0, cos(player.visual.rotation.y))).angle()
		var arrow := HudArt.moved(PackedVector2Array([Vector2(1.5, 0), Vector2(-1.0, -1.05), Vector2(-0.5, 0), Vector2(-1.0, 1.05)]), at, s, look)
		HudArt.fill(ci, HudArt.grown(arrow, 4.6), UiKit.INK)
		HudArt.fill(ci, HudArt.grown(arrow, 2.2), Color.WHITE)
		HudArt.fill(ci, arrow, color.darkened(0.08))
		return
	if player.is_down():
		HudArt.disc(ci, at, s * (1.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)), Color(HudArt.RED, 0.6))
	HudArt.disc(ci, at, s + 3.6, UiKit.INK)
	HudArt.disc(ci, at, s + 1.6, UiKit.CREAM)      # keeps a green friend visible on a green room
	HudArt.disc(ci, at, s, Color("8a7a9a") if player.is_down() else color)
