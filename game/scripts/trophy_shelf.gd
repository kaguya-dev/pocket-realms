class_name TrophyShelf
extends Node3D
## The cabinet on the workshop wall: a column for every world, a place for each of its bosses. A beaten
## boss stands there as a small figure, in gold once it fell on the highest difficulty; the others are
## only a chalk outline. Brass studs under a figure count how hard its fight was.

const CELL := Vector2(1.0, 0.98)
const DEEP := 0.62
const OAK := Color("a5623c")
const CHALK := Color("fff4dc")
const FILL_EVERY := 0.12          ## seconds between two figures, so nothing stutters

var places: Array = []            ## [{boss, world, spot, node}], column by column
var chosen := -1                  ## the place that is looked at closely
var _spin := 0.0
var _shown := {}                  # boss -> how it stands there now
var _marks: MeshInstance3D
var _wait := 0.0
var _todo: Array = []

func _init() -> void:
	var columns := _worlds()
	for x in columns.size():
		var bosses := GameData.bosses(columns[x])
		for y in bosses.size():
			places.append({"boss": bosses[y], "world": columns[x], "column": x, "row": y, "spot": Vector3((x - (columns.size() - 1) / 2.0) * CELL.x, (rows() - 1 - y) * CELL.y + 0.13, 0.05), "node": null})

func _ready() -> void:
	_build()
	refresh()

static func _worlds() -> Array: return Array(GameData.WORLDS)

static func rows() -> int: return _worlds().map(func(w): return GameData.bosses(w).size()).max()

static func size() -> Vector2: return Vector2(_worlds().size() * CELL.x + 0.3, rows() * CELL.y + 0.3)

## 0 = still to beat, 1 to 5 = the hardest difficulty it fell on.
static func medal(boss: String) -> int:
	return clampi(maxi(int(Profile.account.medals.get(boss, 0)), _before_the_shelf(boss)), 0, GameData.DIFFICULTIES.size())

## Wins from before there was a shelf, as far as an old save can tell for certain.
static func _before_the_shelf(boss: String) -> int:
	var known: Array = Profile.account.bosses
	if boss in known:
		return 1
	for world in GameData.WORLDS:
		if GameData.world(world).boss == boss and not GameData.bosses(world).any(func(b): return b in known):
			return int(Profile.account.beaten.get(world, 0))      # nobody else was ever beaten there
	return 0

static func is_gold(boss: String) -> bool: return medal(boss) >= GameData.DIFFICULTIES.size()

func beaten() -> int: return places.filter(func(p): return medal(p.boss) > 0).size()

## Puts up what is new since last time, one figure at a time.
func refresh() -> void:
	var changed := false
	for place in places:
		var now := medal(place.boss)
		if _shown.get(place.boss, -1) != now:
			_shown[place.boss] = now
			changed = true
			if now > 0:
				_todo.append(place)
	if changed:
		_mark()

## Puts everything up at once, a figure a frame. For behind a closed iris.
func fill() -> void:
	while is_inside_tree() and not _todo.is_empty():
		_put(_todo.pop_front())
		await get_tree().process_frame

func _process(delta: float) -> void:
	_wait -= delta
	if not _todo.is_empty() and _wait <= 0.0:
		_wait = FILL_EVERY
		_put(_todo.pop_front())
	for i in places.size():
		var node: Node3D = places[i].node
		if node == null:
			continue
		var near := i == chosen
		var goal: Vector3 = places[i].spot + (Vector3(0, 0.05, 0.42) if near else Vector3.ZERO)
		if near or not node.position.is_equal_approx(goal):
			node.position = node.position.lerp(goal, 1.0 - exp(-9.0 * delta))
			node.scale = node.scale.lerp(Vector3.ONE * (1.22 if near else 1.0), 1.0 - exp(-9.0 * delta))
			_spin = _spin + delta * 0.7 if near else _spin
			node.rotation.y = lerp_angle(node.rotation.y, 0.25 + sin(_spin) * 0.7 if near else 0.0, 1.0 - exp(-6.0 * delta))

func _put(place: Dictionary) -> void:
	if place.node:
		place.node.queue_free()
	place.node = TrophyFigure.node(place.boss, is_gold(place.boss))
	place.node.position = place.spot
	add_child(place.node)

## Lets the figure in one place turn, and all others stand still. -1 for none.
func look_at_place(index: int) -> void:
	if index != chosen:
		_spin = 0.0
	chosen = index

# --- The furniture ------------------------------------------------------------------------------

func _build() -> void:
	var all := size()
	var kit := LevelKit.new()
	var middle := all.y / 2.0
	for place in _worlds().size():      # every world has a back wall in its own colour
		var color := Color(LobbyMirror.COLORS.get(_worlds()[place], "9fc4c0"))
		kit.box(Vector3(CELL.x, all.y - 0.2, 0.06), Vector3((place - (_worlds().size() - 1) / 2.0) * CELL.x, middle, -DEEP / 2.0), color.darkened(0.42), 0.01)
	for x in _worlds().size() + 1:
		var side := x == 0 or x == _worlds().size()
		kit.box(Vector3(0.15 if side else 0.05, all.y, DEEP + (0.08 if side else -0.08)), Vector3((x - _worlds().size() / 2.0) * CELL.x + (signf(x - 0.5) * 0.05 if side else 0.0), middle, 0), OAK.darkened(0.08) if side else OAK.darkened(0.2), 0.03 if side else 0.012)
	for y in rows() + 1:
		var edge := y == 0 or y == rows()
		kit.box(Vector3(all.x + (0.16 if edge else -0.2), 0.15 if edge else 0.09, DEEP + (0.18 if edge else 0.02)), Vector3(0, y * CELL.y + (0.05 if y < rows() else 0.12), 0.03), OAK.lightened(0.08) if edge else OAK, 0.03)
	kit.node(self)
	var line := MeshInstance3D.new()      # an ink line around the whole thing
	line.mesh = LevelKit.new().box(Vector3(all.x + 0.02, all.y - 0.12, DEEP - 0.06), Vector3(0, middle - 0.02, -0.04), OAK, 0.03).mesh()
	line.material_override = FutureToy._ink(0.05)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)

## Stands, studs, and an outline where somebody is still missing: all in one mesh.
func _mark() -> void:
	if _marks:
		_marks.queue_free()
	var kit := LevelKit.new()
	for place in places:
		var step := medal(place.boss)
		var at: Vector3 = place.spot
		kit.lathe([[0.0, -0.035, Color("5b3a4e")], [0.36, -0.035, Color("5b3a4e")], [0.36, -0.005, Color("8a5a6a") if step == 0 else UiKit.GOLD if is_gold(place.boss) else Color("d9c3a0")], [0.0, 0.0, Color("6d4a5c") if step == 0 else Color("f2e2c0")]], 20, at, Vector3(1, 1, 0.72))
		if step == 0:
			_outline(kit, at + Vector3(0, 0.02, -0.12))
		for i in step:
			kit.at(at + Vector3((i - (step - 1) / 2.0) * 0.10, -0.085, DEEP / 2.0 + 0.03), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, 0.0, UiKit.GOLD], [0.034, 0.0, UiKit.GOLD], [0.024, 0.025, Color("fff0b4")], [0.0, 0.03, Color("fff0b4")]], 9).at(Vector3.ZERO)
	_marks = kit.node(self)
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Dashes of chalk around a toy nobody has seen yet: a round body, a head, and the key on its back.
static func _outline(kit: LevelKit, at: Vector3) -> void:
	var round_ := []
	for i in 15:
		var a := lerpf(-0.75, PI + 0.75, i / 14.0)
		round_.append(Vector2(cos(a) * 0.17, 0.50 + sin(a) * 0.17))
	for i in 11:
		var a := lerpf(PI - 0.9, TAU + 0.9, i / 10.0)
		round_.append(Vector2(cos(a) * 0.235, 0.19 + sin(a) * 0.19))
	for i in round_.size():
		if i % 2 == 0:
			_dash(kit, at, round_[i], round_[(i + 1) % round_.size()])
	for i in 8:
		if i % 2 == 0:
			_dash(kit, at, Vector2(0.33, 0.30) + Vector2.from_angle(i * TAU / 8.0) * 0.065, Vector2(0.33, 0.30) + Vector2.from_angle((i + 1) * TAU / 8.0) * 0.065)

static func _dash(kit: LevelKit, at: Vector3, a: Vector2, b: Vector2) -> void:
	var middle := (a + b) / 2.0
	kit.at(at + Vector3(middle.x, middle.y, 0), Basis(Vector3.BACK, (b - a).angle())).box(Vector3(a.distance_to(b) + 0.012, 0.022, 0.012), Vector3.ZERO, CHALK, 0.004).at(Vector3.ZERO)
