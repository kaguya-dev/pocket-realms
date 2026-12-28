extends Node
## Development only: photographs a mark, the crown of a waiting ultimate, a find, the finger that points, and going on after
## the results. Menus are in cut_check.
##   SIZE=1280x720 LIMIT=90 tools/peek res://dev/comfort_peek.tscn -- --autopilot= --port=55100 --dir=/abs/dir [--locale=pt_BR] [--touch]

var _dir := "/tmp"
var _name := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--locale="): TranslationServer.set_locale(arg.get_slice("=", 1))
	_name = "%d_%s_" % [get_window().size.x, TranslationServer.get_locale()]
	await get_tree().process_frame
	get_tree().current_scene = null
	Settings._data.scenes = "off"
	BuildPeek.dress("guard", 12)
	Net.host()
	await wait(1.5)
	Bots.add({"class": "archer", "level": 1})
	get_tree().current_scene.start()
	while Net.world == null or Net.world.local_player() == null or not Net.world.mission._running: await get_tree().process_frame
	await wait(2.0)
	var w := Net.world
	var me: Player = w.local_player()
	for id in w.sheets: w.sheets[id].safe_until = 1e9
	var m: Mission = w.mission
	while m.state.fight == -1:
		if m.state.goal is Vector3: me.global_position = m.state.goal + Vector3(0.5, 0.3, 0)
		await wait(0.3)
	await wait(2.5)
	for f: Enemy in w.enemies.values():
		f.max_hp = 1e6
		f.hp = 1e6
	w.sheets[1].ult = 1.0
	var foe: Enemy = w.enemies.values().filter(func(e): return not e.is_dead()).front()
	for i in 30:
		me.global_position = foe.global_position + Vector3(1.8, 0.2, 1.2)
		await wait(0.25)
	Net.submit_mark(foe.global_position, foe.id)
	await wait(0.8)
	await shot("crown_and_mark")
	if InputMode.is_touch():
		var touch: TouchControls = w.hud._touch
		touch._fingers[0] = {"what": "emote", "start": touch._buttons.emote.at, "now": Vector2(520, 330), "dragged": true}
		touch.over.queue_redraw()
		await wait(0.2)
		await shot("finger")
		touch._fingers.clear()
	m._running = false
	for i in 6:
		for f in w.enemies.values(): w.host_strike(f, 1e9, 1, Vector3.RIGHT)
		await wait(1.0)
	for rarity in [3, 0]:
		var item := Loot.make("felt_vest", rarity, 12)
		Profile.data.bag.append(item)
		w.hud.news._queue.clear()
		w.hud.news._now = {}
		w.hud._show_card(item)
		await wait(2.6)
		await shot("found_%d" % rarity)
		await wait(4.0)
	m._running = true
	Net.finish_mission(true)
	while w.hud._results == null: await get_tree().process_frame
	await wait(6.5)
	await shot("results")
	w.hud._results._buttons_row.get_child(-1).pressed.emit()
	while get_tree().current_scene == null or get_tree().current_scene.name != "Lobby" or get_tree().current_scene._popup == null: await get_tree().process_frame
	await wait(2.0)
	await shot("on_we_go")
	print("DONE")
	get_tree().quit()

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_dir.path_join(_name + what + ".jpg"), 0.85)
