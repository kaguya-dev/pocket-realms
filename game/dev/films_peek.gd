extends Node
## Development only: the entrance and the defeat of every boss of a world, as one sheet of small pictures each.
##   LIMIT=110 tools/peek res://dev/films_peek.tscn -- --autopilot=none --port=42500 --world=forest --dir=/abs/folder [--boss=b_chef] [--party=6] [--short]

var folder := ""
var party := 4
var bosses := []
var pictures: Array[Image] = []

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func _ready() -> void:
	var where := "forest"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): folder = arg.get_slice("=", 1)
		elif arg.begins_with("--world="): where = arg.get_slice("=", 1)
		elif arg.begins_with("--boss="): bosses = [arg.get_slice("=", 1)]
		elif arg.begins_with("--party="): party = int(arg.get_slice("=", 1))
	if bosses.is_empty():
		bosses = GameData.bosses(where)
	if "--short" in OS.get_cmdline_user_args():
		Settings._data.scenes = "short"
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(0.6)
	for boss in bosses:
		await _one(where, boss)
	get_tree().quit()

func _one(where: String, boss: String) -> void:
	Autopilot.boss_id = boss
	Net.start_mission(1, where)
	while Net.world == null or not Net.world.local_player():
		await get_tree().process_frame
	await wait(4.2)
	var world := Net.world
	var m: Mission = world.mission
	for i in party - 1:
		if not Net.players.has(i + 2):
			var info: Dictionary = Net.players[1].duplicate(true)
			info.name = ["Bia", "Rui", "Max", "Leo", "Ivy"][i]
			info.slot = i + 1
			info.loadout["class"] = ["brawler", "tinker", "puppet", "maker", "guard"][i]
			info.loadout.look.top = ["barbarian", "mage", "rogue", "knight", "mage"][i]
			info.loadout.look.hat = ["barbarian", "mage", "none", "knight", "none"][i]
			Net.players[i + 2] = info
	Net.players_changed.emit()
	m.state.next = m.plan.arena
	for id in world.sheets:
		_put(world, id, m.spawn_point(Net.players[id].slot))
	var gate: Vector3 = m.films._gate_way()
	for id in world.sheets:
		_put(world, id, m.plan.boss_spot + gate * 7.0 + Vector3(Net.players[id].slot * 1.4 - 2.0, 0.1, 0))
	while not m.films.holding():
		await get_tree().process_frame
	var full := Cinema.wanted() == "full"
	await _roll(world, [0.3, 1.7, 3.1, 3.55, 4.2, 5.2, 5.45] if full else [0.3, 1.3, 1.6, 2.2, 3.3])
	_save(boss + "_in")
	while m.state.boss == -1 or world.enemies[m.state.boss]._safe:
		await get_tree().process_frame
	await wait(2.0)
	var foe: Enemy = world.enemies[m.state.boss]
	foe.phase = 2
	foe._host_die()
	await _roll(world, [0.2, 1.1, 1.9, 2.6, 3.4, 4.3, 5.0, 5.6, 6.2, 8.2] if full else [0.2, 0.9, 1.6, 2.3, 3.0])
	_save(boss + "_out")
	while not world.over:
		await get_tree().process_frame
	await wait(0.3)
	Net.return_to_lobby()
	await wait(1.0)

func _put(world: Node, id: int, pos: Vector3) -> void:
	world.players[id].position = pos
	world.sheets[id].pos = pos
	world.sheets[id].safe_until = 1e9

## Friends are only pretended, so they are put where their own PCs would put them.
func _line_up(world: Node) -> void:
	var me: Player = world.local_player()
	var slots: int = Net.players.size()
	var ahead := me.visual.global_basis.z
	var side := ahead.cross(Vector3.UP)
	var mine := -(slots - 1) / 2.0
	for id in world.sheets:
		if id != 1:
			var place: float = Net.players[id].slot - (slots - 1) / 2.0
			_put(world, id, me.global_position + side * (place - mine) * 1.55 + ahead * (absf(place) - absf(mine)) * 0.35)
			world.sheets[id].yaw = me.visual.rotation.y

func _roll(world: Node, at: Array) -> void:
	pictures.clear()
	var began := Time.get_ticks_msec()
	for t in at:
		while Time.get_ticks_msec() - began < t * 1000:
			_line_up(world)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.resize(640, 360)
		pictures.append(image)

func _save(called: String) -> void:
	var rows := ceili(pictures.size() / 3.0)
	var sheet := Image.create(1920, 360 * rows, false, pictures[0].get_format())
	for i in pictures.size():
		sheet.blit_rect(pictures[i], Rect2i(0, 0, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
	sheet.save_png(folder.path_join(called + ".png"))
	print("saved ", called)
