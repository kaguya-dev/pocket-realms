class_name Surprises
extends Node3D
## Now and then one unexpected thing per mission: a runaway piggy bank, a golden toy among the enemies,
## or a sudden toy rain. Never during the boss, and nothing ever waits for it.

const CHANCE := 0.5
const RAIN := 14
const CATCH := 1.4
const LIES := 14.0             ## seconds a present stays

var mission: Mission
var world: Node
var kind := ""                 ## host: what will happen, "" = nothing
var island := 2                ## host: where
var _presents := {}            ## number -> [spot, when it is gone, when it can be caught] on the host, node elsewhere
var _nodes := {}
var _piggy: Enemy

func host_pick() -> void:
	if Mission.wanted.get("surprise", "") != "" or randf() < float(Rungs.now().get("surprise", CHANCE)):
		kind = Mission.wanted.get("surprise", ["piggy", "golden", "rain"].pick_random())
		island = Mission.wanted.get("surprise_at", randi_range(2, mission.plan.fights) if kind == "golden" else randi_range(1, mission.plan.fights - 1))

## Which of these new enemies is the golden one: its place in the list, or -1.
func host_golden(kinds: Array) -> int:
	if kind != "golden" or mission.state.fight < island or kinds.is_empty():
		return -1
	kind = ""
	return randi() % kinds.size()

func host_island_cleared(done: int) -> void:
	if done < island or kind not in ["piggy", "rain"]:
		return
	var what := kind
	kind = ""
	mission._in(1.6, func(): _begin(what, done))

func _begin(what: String, at: int) -> void:
	if world.over or mission.state.fight != -1:
		return
	if what == "piggy":
		_piggy = mission.waves.spawn(["piggy", 0], at)
		Net.world_event.rpc("mission_piggy", [])
		return
	var info: Dictionary = mission.plan.islands[at]
	var spots := []
	for i in RAIN * 4:
		var p := CoinSpots.free_spot(info, 0.6)
		if p != Vector3.INF and spots.size() < RAIN and spots.all(func(q): return q.distance_to(info.center + p) > 1.6):
			spots.append(info.center + p)
	for i in spots.size():
		_presents[i] = [spots[i], world.now() + i * 0.45 + LIES, world.now() + i * 0.45 + 1.0]
	Net.world_event.rpc("mission_rain", [spots])

## The boss comes: whatever still goes on is over.
func host_stop() -> void:
	kind = ""
	if is_instance_valid(_piggy):
		_piggy.host_leave()

func host_enemy_died(enemy: Enemy) -> void:
	if enemy.mark == Champion.GOLDEN and randf() < 0.2:
		Net.world_event.rpc("mission_gems", [randi_range(1, 2)])

func _physics_process(_delta: float) -> void:
	if _presents.is_empty() or not Net.is_host() or world.over:
		return
	for i in _presents.keys():
		var one: Array = _presents[i]
		if world.now() > one[1]:
			_presents.erase(i)
			continue
		if world.now() < one[2]:
			continue
		for t in world.host_targets():
			if ((t.pos - one[0]) * Vector3(1, 0, 1)).length() < CATCH:
				_presents.erase(i)
				Net.world_event.rpc("mission_present", [i])
				world.host_give_loot(one[0], _inside)
				break

func _inside(stats: Dictionary) -> Dictionary:
	var roll := randf()
	return {"gold": roundi(randi_range(3, 7) * (1.0 + stats.gold_find) * (1.0 + 0.2 * (world.level - 1)) * Modifiers.value("gold")), "xp": 0,
		"items": [Loot.item(world.level, "foe", stats)] if roll < 0.06 * Modifiers.value("items") else [], "consumables": [Loot.consumable()] if roll > 0.8 else []}

# --- Everyone ---

func on_event(what: String, d: Array) -> void:
	match what:
		"mission_piggy":
			world.hud.toast(tr("A runaway piggy bank! Catch it!"))
			Sound.play("room_wait")
		"mission_rain":
			world.hud.toast(tr("It's raining toys! Catch them!"))
			Sound.play("item_rare")
			for i in d[0].size():
				_drop(i, d[0][i], i * 0.45)
		"mission_present":
			if _nodes.has(d[0]) and is_instance_valid(_nodes[d[0]]):
				var node: Node3D = _nodes[d[0]]
				Fx.star(world, world.bent(node.global_position) + Vector3.UP * 0.6, 2.2, UiKit.GOLD)
				Fx.dust(world, node.global_position, Color("ff7eb0"), 9, 0.3)
				node.queue_free()
		"mission_gems": world.show_gems(d[0])

## A wrapped present falls, bounces, and waits.
func _drop(index: int, spot: Vector3, delay: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = spot
	_nodes[index] = root
	var shade := MeshInstance3D.new()
	shade.mesh = Fx._once(["present_shade"], FoeMark.disc_mesh.bind(0.75, Color("3b2140", 0.35)))
	shade.material_override = Toy.shared_flat(Color.WHITE)
	shade.position.y = 0.06
	root.add_child(shade)
	var box := Node3D.new()
	root.add_child(box)
	box.rotation.y = index * 1.3
	present(box, index)
	box.position.y = 22.0
	box.visible = false
	shade.scale = Vector3.ONE * 0.1
	var tw := root.create_tween()
	tw.tween_interval(delay + 0.01)
	tw.tween_callback(box.show)
	tw.tween_property(box, "position:y", 0.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(shade, "scale", Vector3.ONE, 0.8)
	tw.tween_property(box, "position:y", 0.9, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(LIES - 1.6)
	tw.tween_property(root, "scale", Vector3.ONE * 0.05, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)

static func present(on: Node3D, index: int) -> void:
	var color: Color = [Color("ff6b52"), Color("46b8f0"), Color("8be36a"), Color("b98ae0")][index % 4]
	var sculpted := CraftThings.dyed("toy_present", color)
	if sculpted:
		LevelKit.place(on, sculpted)
		return
	Inked.put(on, "present_%d" % (index % 4), func(kit: LevelKit):
		kit.box(Vector3(0.8, 0.62, 0.8), Vector3(0, 0.31, 0), color, 0.06).box(Vector3(0.9, 0.18, 0.9), Vector3(0, 0.68, 0), color.lightened(0.12), 0.05)
		for turn: float in [0.0, PI / 2]:
			kit.at(Vector3.ZERO, Basis(Vector3.UP, turn)).box(Vector3(0.18, 0.8, 0.93), Vector3(0, 0.4, 0), Color("fff0d2"), 0.03)
		kit.at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			kit.ball(0.2, Vector3(side * 0.2, 0.92, 0), Color("ffc53d"), 10, Vector3(1.1, 0.7, 0.55))
		kit.ball(0.1, Vector3(0, 0.88, 0), Color("f08a2c"), 8), Vector3.ZERO, 0.03, 0.12)
