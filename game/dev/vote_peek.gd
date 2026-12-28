extends Node
## Development only: what voting to skip looks like, with pretended friends.
##   [SIZE=2400x1080] LIMIT=100 tools/peek res://dev/vote_peek.tscn -- --autopilot=none --port=44300 --dir=/abs/dir --tag=pc [--phone --touch --safe=90,0,30,40] [--locale=pt_BR]

var folder := ""
var tag := "pc"

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [folder, tag, called])
	print("saved ", called)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): folder = arg.get_slice("=", 1)
		elif arg.begins_with("--tag="): tag = arg.get_slice("=", 1)
		elif arg.begins_with("--locale="): TranslationServer.set_locale(arg.get_slice("=", 1))
	Story.forced = true
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(0.6)
	Autopilot.boss_id = "boss"
	Net.start_mission(0, "forest")
	while Net.world == null or not Net.world.local_player():
		await get_tree().process_frame
	await wait(4.0)
	_party(4)
	await wait(0.6)
	for id in Net.world.sheets:
		Net.world.sheets[id].safe_until = 1e9
	var m: Mission = Net.world.mission
	var vote := m.vote
	await _film()
	_yes(2)
	await wait(0.6)
	await shot("1of4")
	vote.press()
	await wait(0.6)
	await shot("2of4")
	m.scenes._host_end()
	_party(6)
	await wait(0.5)
	await _film()
	for id in [2, 3, 4]:
		_yes(id)
	await wait(0.6)
	await shot("3of6")
	m.scenes._host_end()
	_party(2)
	await wait(0.5)
	await _film()
	_yes(2)
	await wait(2.4)
	await shot("asked")
	m.scenes._host_end()
	await wait(0.3)
	await _film()
	vote.press()
	await wait(1.5)
	await shot("clock")
	Cinema.running.finish(true)      # as somebody with films off sees it
	m.scenes.on = "before_forest"
	await wait(1.0)
	await shot("films_off")
	m.scenes._host_end()
	_party(4)
	m.state.waiting = {"here": 2, "need": 4}
	m._running = false
	m._write_text()
	await wait(4.6)
	_yes(3)
	await wait(0.6)
	await shot("door")
	m._running = true
	m.state.waiting = null
	Net.finish_mission(true)
	await wait(7.0)
	await shot("results")
	_yes(3)
	vote.press()
	await wait(0.8)
	await shot("results_votes")
	vote.press()
	_party(2)
	await wait(0.2)
	_yes(2)
	await wait(0.8)
	await shot("results_two")
	get_tree().quit()

func _yes(id: int) -> void:
	var vote: SkipVote = Net.world.mission.vote
	vote._look()
	vote.host_heard(id, vote._count, SkipVote.Say.YES)

func _film() -> void:
	Profile.account.scenes = []
	Net.world.mission.scenes.host_play("before_forest", func(): pass)
	await wait(3.6)

func _party(many: int) -> void:
	for i in 5:
		if i + 1 >= many:
			Net.players.erase(i + 2)
		elif not Net.players.has(i + 2):
			var info: Dictionary = Net.players[1].duplicate(true)
			info.name = ["Bia", "Rui", "Max", "Leo", "Ivy"][i]
			info.slot = i + 1
			info.loadout["class"] = ["brawler", "tinker", "puppet", "engineer", "guard"][i]
			info.loadout.look.top = ["barbarian", "mage", "rogue", "knight", "mage"][i]
			info.loadout.look.hat = ["barbarian", "mage", "none", "knight", "none"][i]
			Net.players[i + 2] = info
	Net.players_changed.emit()
