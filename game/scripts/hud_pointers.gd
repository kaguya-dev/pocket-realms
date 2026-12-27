class_name HudPointers
extends Control
## Arrows and rings that follow things in the 3D world: the goal, and friends who need help.

const NEAR_ENEMY := 13.0
const FAR_GOAL := 9.0
const CLOSE := 7.0            ## from here on it is said what to do about a fallen friend
var world: Node
var _drawn := false
var _goal_seen := 0.0      # fades the arrow in once things calm down

func _init(the_world: Node) -> void:
	world = the_world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	var me: Player = world.local_player()
	var goal: Variant = world.mission.state.get("goal")
	var wanted: bool = me != null and goal is Vector3 and not me.is_down() and not world.over and calm(world, me) and (me.global_position.distance_to(goal) > FAR_GOAL or not _on_screen(_spot(goal)))
	_goal_seen = move_toward(_goal_seen, 1.0 if wanted else 0.0, delta * (1.5 if wanted else 5.0))
	var busy: bool = _goal_seen > 0.0 or world.players.values().any(func(p): return _calls(p))
	if busy or _drawn:
		queue_redraw()
	_drawn = busy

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
