extends Node
## Development only: pictures of long missions. Both maps at the start, halfway and at the end, and islands from above.
##   SIZE=1280x720 LIMIT=100 tools/peek res://dev/road_peek.tscn -- --autopilot=none --port=N --dir=/abs --hard=4 [--world=table] [--seed=5] [--only=maps,fight,names: counts names on the map that touch anything] [--pt] [--touch]

func _arg(called: String, normal: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called): return arg.get_slice("=", 1)
	return normal

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--pt" in OS.get_cmdline_user_args(): TranslationServer.set_locale("pt_BR")
	Net.host()
	await wait(1.0)
	var tag := "%s/%s_%s_" % [_arg("dir", "/tmp"), _arg("world", "forest"), _arg("tag", "a")]
	Net.mission = Profile.progress.plan_mission(int(_arg("hard", "4")), _arg("world", "forest"), "", 1.0)
	Net.mission.seed = int(_arg("seed", "5"))
	Net.phase = "mission"
	Net._enter_phase()
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	var w: Node = Net.world
	var m: Mission = w.mission
	await wait(6.0)
	w.sheets[1].safe_until = 1e9
	var only := _arg("only", "maps,fight")
	if "maps" in only:
		for one in [["start", 1], ["half", m.plan.fights / 2 + 1], ["end", m.plan.arena]]:
			m.state.next = one[1]
			m.state.stage = one[1] - 1
			m.state.visited = range(0, one[1]) + ([m.plan.side] if one[0] == "end" else [])
			m.state.closed = m.state.closed.filter(func(g): return m.plan.gates[g].island >= one[1])
			m.state.goal = m._goal(one[1])
			m._running = false
			_put(m.plan.islands[one[1] - 1].center)
			await wait(1.5)
			await shot(tag + one[0] + "_mini")
			w.hud.big.open()
			await wait(0.8)
			await shot(tag + one[0] + "_big")
			w.hud.big.close()
			await wait(0.5)
		m._running = true
	if "names" in only:
		await _names(w)
	if "fight" in only:
		var at: int = int(_arg("at", str(m.plan.fights)))
		m.state.next = at
		m.state.closed = m.state.closed.filter(func(g): return m.plan.gates[g].island >= at)
		_put(m._goal(at))
		while m.state.fight != at: await get_tree().process_frame
		_put(m.plan.islands[at].center)
		await wait(2.2)
		await shot(tag + "fight")
		await wait(3.0)
		await shot(tag + "fight2")
	get_tree().quit()

## Every room of many missions in every world, all of them known.
func _names(w: Node) -> void:
	var big: HudBigMap = w.hud.big
	w.hud.set_process(false)
	big.open()
	await wait(0.6)
	var maps := 0
	var bad := 0
	for world_id in GameData.WORLDS:
		for i in 25:
			var hard := i % 5
			var plan := LevelPlan.new(i * 37 + 3, false, world_id, Progress.fights_for(hard), Balance.WIDE[hard])
			var rooms := plan.islands.map(func(o):
				return {"center": o.center, "outline": PackedVector2Array(range(48).map(func(k): var p: Vector3 = o.center + LevelPlan.rim(o, TAU * k / 48.0); return Vector2(p.x, p.z))),
					"kind": o.kind, "name": tr(o.name if o.name else "Start"), "status": "beaten", "paths": o.paths, "colors": o.colors})
			big.map = HudMap.flatten({"rooms": rooms, "bridges": plan.bridges.map(func(b): return {"from": b.from, "to": b.to, "open": true}), "goal": plan.boss_spot})
			big.queue_redraw()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			maps += 1
			var paper := Rect2(8, 8, big.size.x - HudBigMap.LEGEND - 12, big.size.y - 16)
			for a in big._names.size():
				var one: Rect2 = big._names[a].grow_individual(-4, -1, -4, -1)
				var hits: bool = not paper.encloses(one) or range(a).any(func(b): return big._names[b].intersects(one)) or big.map.rooms.any(func(r): return big._box_of(r).intersects(one))
				if hits:
					bad += 1
					print("TOUCHES %s seed %d, %d fights: %s" % [world_id, i * 37 + 3, plan.fights, rooms[a].name])
					if bad == 1: await shot(_arg("dir", "/tmp") + "/touches")
	print("NAMES %s: %d maps, %d names touch something" % ["PASS" if bad == 0 else "FAIL", maps, bad])

func _put(pos: Vector3) -> void:
	var me: Player = Net.world.local_player()
	me.global_position = pos + Vector3.UP * 0.1
	me.velocity = Vector3.ZERO
	Net.world.camera.snap()

func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + ".png")

func wait(t: float) -> void: await get_tree().create_timer(t).timeout
