class_name HudPointers
extends Control
## Arrows and rings that follow things in the 3D world: the goal, friends who need help, what somebody points at, and
## a small crown over your own toy when its ultimate has been waiting for a while.

const NEAR_ENEMY := 13.0
const FAR_GOAL := 9.0
const CLOSE := 7.0            ## from here on it is said what to do about a fallen friend
var world: Node
var _drawn := false
var _goal_seen := 0.0      # fades the arrow in once things calm down
var _unused := 0.0         # seconds of fighting with a full ultimate
var _crown := 0.0          # fades the crown in

func _init(the_world: Node) -> void:
	world = the_world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

# --- Pointing at something: one press marks a foe or a place for everybody, in your colour ---

const MARK_STAYS := 5.0
const MARK_REACH := 1.9        ## this close to a foe means the foe

var _marks := {}               ## player id -> {pos, foe, left}

## One press: what is under the pointer, or a little ahead of the toy without a mouse.
func point() -> void:
	var me: Player = world.local_player()
	if me == null or world.over:
		return
	_send(me, me._pointed_at("mark"), MARK_REACH if InputMode.is_mouse() else 6.0)

## A finger let go here, somewhere in the picture.
func point_at(spot: Vector2) -> void:
	var me: Player = world.local_player()
	if me == null or world.over:
		return
	spot = get_global_transform_with_canvas() * spot
	var hit: Variant = Plane(Vector3.UP, me.global_position.y + 0.6).intersects_ray(world.camera.project_ray_origin(spot), world.camera.project_ray_normal(spot))
	if hit != null:
		_send(me, hit - me.global_position, MARK_REACH * 1.5)

func _send(me: Player, way: Vector3, best: float) -> void:
	var at := me.global_position + (way * Vector3(1, 0, 1)).limit_length(24.0)
	var foe := 0
	for id in world.enemies:
		var enemy: Enemy = world.enemies[id]
		var far: float = Vector2(enemy.global_position.x - at.x, enemy.global_position.z - at.z).length() - enemy.body_radius
		if not enemy.is_dead() and far < best:
			best = far
			foe = id
	Net.submit_mark.rpc_id(1, at, foe)

func mark(id: int, pos: Vector3, foe: int) -> void:
	_marks[id] = {"pos": pos, "foe": foe, "left": MARK_STAYS}
	Sound.play("ui_click", null, 0.5)

## The mark may be quicker than the foe on the way to a friend, so one that was never here isn't gone yet.
func _foe_gone(m: Dictionary) -> bool:
	if world.enemies.has(m.foe):
		m.met = true
		return world.enemies[m.foe].is_dead()
	return m.get("met", false)

func _draw_mark(id: int) -> void:
	var m: Dictionary = _marks[id]
	var foe: Enemy = world.enemies.get(m.foe)
	var pos: Vector3 = foe.global_position + Vector3.UP * (2.0 + foe.body_radius) if foe else m.pos + Vector3.UP * 0.4
	var at := _spot(pos)
	var fresh := clampf((m.left - MARK_STAYS + 0.35) / 0.35, 0.0, 1.0)      # it drops in
	var s := clampf(m.left / 0.4, 0.0, 1.0) * (0.8 + 0.5 * fresh)
	var color: Color = GameData.SLOT_COLORS[int(Net.players.get(id, {}).get("slot", 0))]
	if _on_screen(at):
		_arrow(at - Vector2(0, 34 + 60 * fresh + absf(sin(Time.get_ticks_msec() * 0.005)) * 6.0), PI / 2.0, color, 0.62 * s)
	else:
		var dir := (at - size / 2.0).normalized()
		_arrow(_edge(dir), dir.angle(), color, 0.7 * s)

func _process(delta: float) -> void:
	var me: Player = world.local_player()
	var goal: Variant = world.mission.state.get("goal")
	var wanted: bool = me != null and goal is Vector3 and not me.is_down() and not world.over and calm(world, me) and (me.global_position.distance_to(goal) > FAR_GOAL or not _on_screen(_spot(goal)))
	_goal_seen = move_toward(_goal_seen, 1.0 if wanted else 0.0, delta * (1.5 if wanted else 5.0))
	for id in _marks.keys():
		_marks[id].left -= delta
		if _marks[id].left <= 0.0 or not Net.players.has(id) or _foe_gone(_marks[id]):
			_marks.erase(id)
	_watch_ultimate(me, delta)
	var busy: bool = not _marks.is_empty() or _goal_seen > 0.0 or _crown > 0.0 or world.players.values().any(func(p): return _calls(p))
	if busy or _drawn:
		queue_redraw()
	_drawn = busy

# --- The ultimate is ready and nobody uses it ---

const READY_AFTER := 4.0       ## seconds of fighting before the crown comes

## Only in a fight: there is nothing to use it on in between.
func _watch_ultimate(me: Player, delta: float) -> void:
	var ready: bool = me != null and me.ult >= 1.0 and not me.is_down() and not world.over and not Cinema.is_on()
	var fights := ready and not calm(world, me)
	_unused = 0.0 if not ready else _unused + delta if fights else _unused
	_crown = move_toward(_crown, 1.0 if fights and _unused > READY_AFTER else 0.0, delta * 2.5)

## The crown of its button, over the head of the toy, where the eyes are. It breathes, and it has the key on it.
func _draw_crown(me: Player) -> void:
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0035)
	var at := _spot(me.global_position + Vector3.UP * (me.visual.top() + 0.45)) - Vector2(0, 14.0 + 3.0 * breath)
	var ci := get_canvas_item()
	var shape := HudArt.moved(PackedVector2Array([Vector2(-0.85, 0.75), Vector2(-1.05, -0.5), Vector2(-0.45, 0.0), Vector2(0, -0.95), Vector2(0.45, 0.0), Vector2(1.05, -0.5), Vector2(0.85, 0.75)]), at, 17.0 * _crown * (1.0 + 0.05 * breath))
	if _crown > 0.1:
		HudArt.fill(ci, HudArt.grown(shape, 3.5), UiKit.INK)
		HudArt.fill(ci, shape, UiKit.GOLD.lerp(Color("fff0b0"), breath * 0.6))
	var key := "" if InputMode.is_touch() else KeyMap.label("ultimate", KeyMap.side())
	if _crown >= 1.0 and key.length() in [1, 2]:
		HudArt.flush()      # or the crown would lie over its letter
		var font := UiKit.title_font()
		var wide := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, at + Vector2(-wide / 2.0, 11.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.INK)

## A friend who can still be wound up.
static func _calls(player: Player) -> bool: return player.is_down() and not player.is_local and player.revive >= 0.0 and not Hardcore.on()

## Nobody to fight is near this player.
static func calm(in_world: Node, me: Player) -> bool:
	for enemy: Enemy in in_world.enemies.values():
		if not enemy.is_dead() and enemy.global_position.distance_to(me.global_position) < NEAR_ENEMY:
			return false
	return true

func _on_screen(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(-60).has_point(at)

## Where a point of the curved world is on the screen. Points behind the camera land far away
## on the correct side.
func _spot(pos: Vector3) -> Vector2:
	var cam: Camera3D = world.camera
	var bent: Vector3 = world.bent(pos)
	var at := cam.unproject_position(bent)
	if cam.is_position_behind(bent):
		at = size / 2.0 - (at - size / 2.0).normalized() * size.length() * 2.0
	return at

func _draw() -> void:
	if world.over or not world.local_player():
		return
	var taken: Array[Vector2] = []
	HudArt.begin(get_canvas_item())
	for player: Player in world.players.values():
		if _calls(player):
			_draw_fallen(player, taken)
	var goal: Variant = world.mission.state.get("goal")
	if goal is Vector3 and _goal_seen > 0.0 and taken.is_empty():      # friends come first
		_draw_goal(goal)
	for id in _marks:
		_draw_mark(id)
	if _crown > 0.0:
		_draw_crown(world.local_player())
	HudArt.end()

func _draw_goal(goal: Vector3) -> void:
	var at := _spot(goal)
	var hop := absf(sin(Time.get_ticks_msec() * 0.005)) * 12.0
	if _on_screen(at):
		_arrow(at - Vector2(0, 64 + hop), PI / 2.0, UiKit.GOLD, _goal_seen * 0.9)
	else:
		var dir := (at - size / 2.0).normalized()
		_arrow(_edge(dir) + dir * hop, dir.angle(), UiKit.GOLD, _goal_seen * 1.15)

## A point on an oval around the middle, clear of every panel.
func _edge(dir: Vector2) -> Vector2:
	return size * Vector2(0.5, 0.46) + dir * Vector2(size.y * 0.44, size.y * (0.22 if dir.y > 0.0 else 0.26))      # further down stands the shelf

func _arrow(at: Vector2, angle: float, color: Color, scale_by: float) -> void:
	var ci := get_canvas_item()
	var shape := HudArt.moved(PackedVector2Array([Vector2(36, 0), Vector2(2, -34), Vector2(2, -15), Vector2(-30, -15), Vector2(-24, 0), Vector2(-30, 15), Vector2(2, 15), Vector2(2, 34)]), at, scale_by, angle)
	if scale_by > 0.1:
		HudArt.enamel(ci, HudArt.grown(shape, 2.0), color, 5, 4)

func _draw_fallen(player: Player, taken: Array[Vector2]) -> void:
	var at := _spot(player.global_position + Vector3.UP * 1.9)
	if _on_screen(at):
		_revive_ring(at, player.revive, "")
		if player.revive <= 0.02 and player.global_position.distance_to(world.local_player().global_position) < CLOSE:
			HudArt.text(self, tr("Stand here!"), at + Vector2(0, -48), 18, UiKit.GOLD)
		return
	var dir := (at - size / 2.0).normalized()
	var spot := _edge(dir)
	while taken.any(func(p): return p.distance_to(spot) < 95.0):
		dir = dir.rotated(0.3)
		spot = _edge(dir)
	taken.append(spot)
	var beat := absf(sin(Time.get_ticks_msec() * 0.006)) * 8.0
	_arrow(spot + dir * (50 + beat), dir.angle(), HudArt.RED, 0.6)
	_revive_ring(spot, player.revive, Net.players.get(player.id, {}).get("name", ""), 0.75)

func _revive_ring(at: Vector2, part: float, words: String, s := 1.0) -> void:
	var ci := get_canvas_item()
	HudArt.disc(ci, at + Vector2(0, 4), 33 * s, UiKit.INK)
	HudArt.disc(ci, at, 32 * s, UiKit.INK)
	HudArt.disc(ci, at, 28 * s, Color("8a5a78"))
	if part > 0.01:
		HudArt.fill(ci, HudArt.moved(HudArt.pie(Vector2.ZERO, 28 * s, part), at), UiKit.GOLD)
	HudArt.disc(ci, at, 21 * s, UiKit.INK)
	HudArt.disc(ci, at, 18.5 * s, UiKit.CREAM)
	# Its key turns while somebody winds.
	var turn := part * TAU * 2.0 if part > 0.0 else sin(Time.get_ticks_msec() * 0.006) * 0.25
	for piece in HudIconArt.parts("spare_key"):
		HudArt.fill(ci, HudArt.moved(piece[0], at, 14.0 * s, turn), piece[1])
	if words != "":
		HudArt.text(self, words, at + Vector2(0, 48 * s), 18, UiKit.GOLD)
