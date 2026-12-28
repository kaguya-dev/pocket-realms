class_name Rival
extends Node3D
## Snatchet, the masked thief, between the scenes. In about one mission in three he turns up once after
## a fight: runs off with the chest of the next island, cuts the bridge there, or only has something to say.
## Nothing he does can hurt, and nothing that was earned is ever lost. In act one he also wants a duel.
## The host decides; `mission.state.rival` is enough for somebody who comes back.
##   {"kind": "", "chest": index or -1, "left": where he dropped it or null, "opened": bool,
##    "gate": index or -1, "crank": place, "duel": the enemy's id or -1}

const CHANCE := 0.33
const NEAR := 2.6              ## how close to the crank you turn it
const WIND := 3.6              ## seconds for one player
const PATIENCE := 40.0         ## the bridge comes back by itself after this
const DROP := 1.25             ## how far a cut bridge swings down, in radians

var mission: Mission
var world: Node
var trick := ""                ## host: what he will do, "" = nothing
var island := 2                ## host: after which fight
var foe: Enemy                 ## host: the one who runs or fights
var busy := false              ## host: the duel holds the room shut

var _wound := 0.0              ## host: how far the bridge is up, 0..1
var _waited := 0.0
var _told := 0.0
var _actor: CharacterVisual
var _note: Node3D
var _chest: LevelChest
var _crank: Node3D
var _bridge: Node3D
var _bridge_home := Transform3D.IDENTITY
var _hang := 0.0               ## how far the bridge hangs down right now
var _swing: Tween

static func blank() -> Dictionary:
	return {"kind": "", "chest": -1, "left": null, "opened": false, "gate": -1, "crank": Vector3.ZERO, "duel": -1}

func _state() -> Dictionary: return mission.state.rival

# --- Host: what he is up to ------------------------------------------------------------------------------

func host_pick() -> void:
	trick = Mission.wanted.get("rival", "")
	if trick == "" and Story.is_told():
		trick = "duel" if Story.duel_due() else ["chest", "bridge", "taunt"].pick_random() if randf() < float(Rungs.now().get("rival", CHANCE)) else ""
	# Not on the island where something else already happens.
	var free := range(1, mission.plan.fights).filter(func(i): return mission.surprises.kind == "" or i != mission.surprises.island)
	island = Mission.wanted.get("rival_at", free.pick_random())

func host_island_cleared(done: int) -> void:
	if trick in ["", "duel"] or done < island:
		return
	var what := trick
	trick = ""
	mission._in(1.5, func(): _begin(what, done))

func _begin(what: String, at: int) -> void:
	if world.over or mission.state.fight != -1 or mission.state.next != at + 1:
		return
	if what == "chest" and _steal_chest(at + 1):
		return
	if what == "bridge" and _cut_bridge(at):
		return
	var angle := LevelPlan.UP + randf_range(-0.7, 0.7)
	var info: Dictionary = mission.plan.islands[at]
	Net.world_event.rpc("mission_rival", ["taunt", info.center + LevelPlan.rim(info, angle, 0.86), Story.rival_line("taunt")])

func _say(kind: String) -> void: Net.world_event.rpc("mission_rival", ["say", Story.rival_line(kind)])

## The boss comes, or a fight begins: he is gone.
func host_stop() -> void:
	if is_instance_valid(foe) and foe.kind == "snatchet":
		foe.host_leave()

func host_enemy_died(enemy: Enemy) -> void:
	if enemy != foe:
		return
	if enemy.kind == "snatchet":
		_caught(enemy.global_position)
	else:
		_beaten()

# --- Host: the chest ---

func _steal_chest(next: int) -> bool:
	for i in mission.plan.chests.size():
		var info: Dictionary = mission.plan.chests[i]
		if info.island == next and not info.grand and not i in mission.state.opened and not i in mission.state.locked:
			_state().chest = i
			_state().kind = "chest"
			mission._send()
			mission._show_state(false)
			foe = mission.waves.spawn(["snatchet", Champion.NONE], next - 1)
			_say("chest")
			return true
	return false

func _caught(pos: Vector3) -> void:
	_say("caught")
	world.tally.add(mission._nearest(pos), "chests")
	mission._in(0.4, func(): world.host_give_loot(pos + Vector3.UP * 0.5, func(stats): return Loot.from_chest(world.level, stats)))

## He got away with it. The chest waits at the rest stop, and only the coins are left in it.
func host_escaped() -> void:
	_say("away")
	var info: Dictionary = mission.plan.islands[mission.plan.rest]
	var spot := CoinSpots.free_spot(info, 1.0)
	_state().left = info.center + (spot if spot != Vector3.INF else info.shrine + Vector3(2.6, 0, 0))
	mission._send()
	mission._show_state(false)

func _open_left() -> void:
	var spot: Vector3 = _state().left
	_state().opened = true
	mission._send()
	mission._show_state(false)
	Net.world_event.rpc("mission_rival", ["found"])
	mission._in(0.4, func(): world.host_give_loot(spot + Vector3.UP * 0.5, func(stats): return {"gold": Loot.from_chest(world.level, stats).gold, "xp": 0, "items": [], "consumables": []}))

# --- Host: the bridge ---

func _onward(from: int) -> int:
	for i in mission.plan.gates.size():
		if mission.plan.gates[i].island == from and mission.plan.gates[i].onward:
			return i
	return -1

## Only while nobody is on it or beyond, and only where the crank has room.
func _cut_bridge(at: int) -> bool:
	var i := _onward(at)
	var spot := crank_spot(mission.plan, i) if i >= 0 else Vector3.INF
	if spot == Vector3.INF or i in mission.state.closed:
		return false
	var info: Dictionary = mission.plan.gates[i]
	var out := LevelPlan.toward(info.angle)
	if world.foe_targets().any(func(t): return (t.pos - info.pos).dot(out) > -1.6 and absf((t.pos - info.pos).dot(out.cross(Vector3.UP))) < 4.0):
		return false
	mission.state.closed.append(i)
	_state().gate = i
	_state().kind = "bridge"
	_state().crank = spot
	mission._say("Snatchet cut the bridge! Wind it up again at the crank.")
	mission.state.goal = spot
	_wound = 0.0
	_waited = 0.0
	mission._send()
	mission._show_state(false)
	Net.world_event.rpc("mission_rival", ["cut", Story.rival_line("bridge")])
	return true

## A free place beside a gate, on the side people come from, or Vector3.INF.
static func crank_spot(plan: LevelPlan, gate: int) -> Vector3:
	var info: Dictionary = plan.islands[plan.gates[gate].island]
	var out := LevelPlan.toward(plan.gates[gate].angle)
	for far: float in [3.4, 4.2, 5.0, 5.8, 6.6]:
		for turn: float in [1.2, -1.2, 0.95, -0.95, 0.7, -0.7, 0.4, -0.4]:      # 0 is straight back from the gate
			var p: Vector3 = plan.gates[gate].pos - out.rotated(Vector3.UP, turn) * far - info.center
			if LevelPlan.depth(info, p) > 1.3 and LevelPlan.is_clear(info, p, 0.85):
				return info.center + p
	return Vector3.INF

func _wind_bridge(delta: float) -> void:
	_waited += delta
	var hands: int = world.foe_targets().filter(func(t): return ((t.pos - _state().crank) * Vector3(1, 0, 1)).length() < NEAR).size()
	_wound += delta / WIND * (0.55 + 0.45 * hands) if hands > 0 else 0.0
	if _waited > PATIENCE:
		_wound = 1.0
	if absf(_wound - _told) > 0.05 or _wound >= 1.0:
		_told = _wound
		Net.world_event.rpc("mission_rival", ["wind", minf(_wound, 1.0)])
	if _wound >= 1.0:
		_mend(true)

func _mend(thanks: bool) -> void:
	if _state().gate < 0:
		return
	mission.state.closed.erase(_state().gate)
	_state().gate = -1
	mission.state.goal = mission._goal(mission.state.next)
	mission._say("Take a breather at %s" if mission.state.next == mission.plan.rest else "On to %s", [mission.plan.islands[mission.state.next].name])
	mission._send()
	mission._show_state(false)
	if thanks:
		Net.world_event.rpc("mission_rival", ["mended", Story.rival_line("mended")])

## The spring threw everybody over the gap.
func host_moved_on() -> void:
	_mend(false)

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over or mission.scenes.on != "":
		return
	if _state().gate >= 0:
		_wind_bridge(delta)
	if _state().left != null and not _state().opened and world.host_targets().any(func(t): return t.pos.distance_to(_state().left) < 2.0):
		_open_left()

# --- Host: the duel -------------------------------------------------------------------------------------------

## The last fight before the rest stop is over. True: wait, there is one more.
func host_wants_duel(at: int) -> bool:
	if busy:
		return true
	if trick != "duel" or at != mission.plan.fights:
		return false
	trick = ""
	busy = true
	mission._say("Beat Snatchet! Watch his scissors.")
	mission.scenes.host_play("duel", _fight)
	return true

func _fight() -> void:
	if world.over:
		return
	var info: Dictionary = mission.plan.islands[mission.state.fight]
	var spot := StoryScenes.stage_of(info)
	foe = world.spawn_enemy("snatchet_duel", spot + Vector3.UP * 0.1)
	_state().duel = foe.id
	mission._send()

func _beaten() -> void:
	_state().duel = -1
	mission._send()
	for id in world.sheets:
		if world.sheets[id].down:
			world._host_revive(id, 0.5)
	mission._in(1.5, func(): mission.scenes.host_play("duel_after", func():
		busy = false
		if not world.over and mission.state.fight != -1:
			mission._clear_island()))

func host_struck(pos: Vector3, reach: float) -> void:
	if is_instance_valid(foe) and foe.kind == "snatchet_duel" and not foe.is_dead():
		foe.host_struck(pos, reach)

# --- Everyone ---------------------------------------------------------------------------------------------------

func has_taken(chest: int) -> bool: return _state().chest == chest

func on_event(d: Array) -> void:
	match d[0]:
		"say": _speak(d[1])
		"taunt": _come_and_go(d[1], "Taunt", d[2])
		"cut":
			var info: Dictionary = mission.plan.gates[_state().gate]
			var span := _span(info)
			_come_and_go(span[1] - LevelPlan.toward(info.angle) * 0.4, "snip", d[1])
		"wind":
			_raise(d[1])
		"mended":
			_speak(d[1])
			world.hud.toast(tr("The bridge holds again!"))
			Sound.play("gate_open", mission.plan.gates[0].pos)
		"found": world.hud.toast(tr("The stolen chest is back. It's a bit lighter."))

func _speak(line: String) -> void:
	world.hud.show_last_words(tr(line), tr(Story.RIVAL))

## He lands somewhere, does his thing and hops out of the globe.
func _come_and_go(at: Vector3, what: String, line: String) -> void:
	if is_instance_valid(_actor):
		_actor.queue_free()
	_actor = RivalLook.toy()
	add_child(_actor)
	_actor.global_position = at + Vector3.UP * 12.0
	var me: Player = world.local_player()
	var to: Vector3 = (me.global_position - at) if me else LevelPlan.toward(GameCamera.YAW)
	_actor.rotation.y = atan2(to.x, to.z)
	_actor.loop("Jump_Idle")
	var toy := _actor
	var tw := toy.create_tween()
	tw.tween_property(toy, "global_position:y", at.y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		toy.squash(1.5)
		toy.loop("Idle")
		toy.once("Taunt" if what == "Taunt" else "Cheer", 1.5)
		if what == "snip":
			toy.get_meta("look").snip(4)
		Fx.dust(world, at, UiKit.CREAM, 12, 0.4)
		_speak(line))
	tw.tween_interval(3.0)
	tw.tween_callback(func(): toy.loop("Jump_Idle"))
	tw.tween_property(toy, "global_position:y", at.y + 14.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(toy.queue_free)

func show_state(instant: bool) -> void:
	var s := _state()
	if s.chest >= 0:
		mission._chests[s.chest].visible = false
		if _note == null:
			_note = StoryProps.note(self, mission.plan.chests[s.chest].pos)
	if s.left != null and _chest == null:
		_chest = LevelChest.new({"pos": s.left, "yaw": GameCamera.YAW, "grand": false}, mission.plan.world.chest)
		add_child(_chest)
	if s.opened:
		_chest.open(instant)
	if s.gate >= 0 and _crank == null:
		_show_cut(mission.plan.gates[s.gate], instant)
	elif s.gate < 0 and _crank:
		_raise(1.0)
		var tw := _crank.create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(_crank, "scale", Vector3.ONE * 0.05, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(_crank.queue_free)
		_crank = null

## [near end, far end, number] of the bridge behind a gate.
func _span(gate: Dictionary) -> Array:
	for i in mission.plan.bridges.size():
		var b: Dictionary = mission.plan.bridges[i]
		if b.a == gate.island and b.b == gate.to:
			return [b.from, b.to, i]
		if b.b == gate.island and b.a == gate.to:
			return [b.to, b.from, i]
	return []

func _show_cut(gate: Dictionary, instant: bool) -> void:
	_crank = StoryProps.crank(self, _state().crank, gate.angle + PI)
	var ring := MeshInstance3D.new()      # where to stand
	ring.mesh = Fx._once(["crank_ring"], func():
		var torus := TorusMesh.new()
		torus.inner_radius = NEAR - 0.16
		torus.outer_radius = NEAR
		torus.ring_segments = 6
		return torus)
	ring.material_override = Toy.shared_flat(StoryProps.TEAL)
	ring.scale.y = 0.2
	ring.position.y = 0.06
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crank.add_child(ring)
	_bridge = world.realm.bridge_nodes[_span(gate)[2]]
	_bridge_home = _bridge.transform
	if instant:
		_tilt(DROP)
		return
	_crank.scale = Vector3.ONE * 0.05
	_crank.create_tween().tween_property(_crank, "scale", Vector3.ONE, 0.4).set_delay(1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_swing = create_tween()
	_swing.tween_interval(1.1)      # snip, snip
	_swing.tween_callback(func(): Sound.play("gate_close", gate.pos))
	_swing.tween_method(_tilt, 0.0, DROP, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## Hangs from the near end, by this angle.
func _tilt(angle: float) -> void:
	_hang = angle
	var gate: Dictionary = mission.plan.gates[_state().gate] if _state().gate >= 0 else {}
	if gate:
		_bridge.set_meta("hinge", [_span(gate)[0], LevelPlan.toward(gate.angle).cross(Vector3.UP).normalized()])
	var hinge: Array = _bridge.get_meta("hinge")
	var turn := Basis(hinge[1], -angle)
	_bridge.transform = Transform3D(turn, hinge[0] - turn * hinge[0]) * _bridge_home

func _raise(part: float) -> void:
	if _bridge == null:
		return
	if _swing:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(_tilt, _hang, DROP * (1.0 - part), 0.25)
	if _crank:
		_crank.create_tween().tween_property(_crank.get_node("Wheel"), "rotation:x", part * TAU * 3.0, 0.25)
