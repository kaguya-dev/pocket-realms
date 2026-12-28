extends Node
## Development only: does the music follow the mission? Records what the game really plays (silently, on the
## dummy sound driver) to build/music_check.wav. "-- --long" stays longer in each part: that one is for ears.
##   tools/run --headless res://dev/music_check.tscn -- --autopilot= --port=25610 [--world=circus]

var failures := 0
var _long := "--long" in OS.get_cmdline_user_args()
var _tape := AudioEffectRecord.new()
var _from := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(short: float, long := 0.0) -> void:
	await get_tree().create_timer(long if _long and long > 0.0 else short).timeout

func note(what: String) -> void: print("%5.1f s  %s" % [(Time.get_ticks_msec() - _from) / 1000.0, what])

func near(a: float, b: float) -> bool: return absf(a - b) < 0.02

func layer() -> float:
	var both: AudioStreamSynchronized = Sound._decks[Sound._deck].stream
	return db_to_linear(both.get_sync_stream_volume(1))

## Every world finds its tunes, with layers, and all of them together stay small enough to download.
func _files() -> void:
	for id: String in GameData.WORLDS:
		var world: Dictionary = GameData.world(id)
		ok(world.music in Sound.LAYERS and world.boss_music in Sound.TRACKS, "%s: a tune with a layer for its fights, and one for its boss" % id)
	for track: String in Sound.LAYERS:
		ok(track in Sound.TRACKS, "%s is a known tune" % track)
	var bytes := 0
	for file in DirAccess.get_files_at(Sound.FOLDER):
		if file.begins_with("music_") and file.ends_with(".ogg"):
			bytes += FileAccess.get_file_as_bytes(Sound.FOLDER + file).size()
	ok(bytes > 0 and bytes <= 27_000_000, "all the music: %.1f MB, at most 27" % (bytes / 1e6))

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(1.0)
	Net.start_mission(0, Autopilot.world_id if Autopilot.world_id else "forest")
	while Net.world == null or not Net.world.local_player():
		await get_tree().process_frame
	var w := Net.world
	var m: Mission = w.mission
	w.sheets[Net.my_id()].safe_until = INF
	var tune: String = m.plan.world.music
	m.set_physics_process(false)      # nothing happens by itself
	Settings.set_value("music", 1.0)
	Sound._apply_volume("music")
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _tape)
	_tape.set_recording_active(true)
	_from = Time.get_ticks_msec()
	note("walk")
	await wait(3.0, 16.0)
	ok(Sound.tune() == tune and Sound.heat_now() == 0.0 and layer() < 0.01, "a walk is calm")
	for track: String in Sound.LAYERS:
		var parts: AudioStreamSynchronized = Sound._tune_stream(track)
		ok(near(parts.get_sync_stream(0).get_length(), parts.get_sync_stream(1).get_length()), "%s: both recordings are equally long" % track)
		ok(parts.get_sync_stream(0).loop and parts.get_sync_stream(1).loop, "%s: both go round" % track)
	for track: String in Sound.TRACKS:
		if track != "orla" and not Sound.LAYERS.has(track):      # she sings it once
			ok(Sound._tune_stream(track).loop, "%s goes round" % track)
	_files()
	var song := Sound._tune_stream("orla")
	ok(not song.loop and song.get_length() > EggProp.SONG and near(song.get_length() * EggModels.BEAT, 48.0), "Orla's song goes once, as long and as fast as she moves (%.2f s)" % song.get_length())
	note("fight")
	m._arrive(1)
	await wait(1.6, 11.0)
	var first := Sound.heat_now()
	ok(first >= 0.65 and first < 1.0 and near(layer(), first), "the first wave turns the layer up (%.2f)" % first)
	note("last wave")
	m.state.wave = m.state.waves
	await wait(1.0, 11.0)
	ok(near(Sound.heat_now(), 1.0), "the last wave is the loudest")
	note("room cleared")
	m._clear_island()
	await wait(2.0)
	ok(Sound.heat_now() > 0.3 and Sound.heat_now() < 0.9, "it lets go slowly (%.2f after 2 s)" % Sound.heat_now())
	await wait(3.5, 10.0)
	ok(Sound.heat_now() == 0.0 and Sound.tune() == tune, "and is calm again, in the same tune")
	note("boss")
	m.state.fight = m.plan.arena
	ok(m.heat() == 0.0, "quiet before the boss")
	m._call_boss()
	await wait(2.5, 18.0)
	ok(Sound.tune() == m.plan.world.boss_music and Sound.heat_now() == 0.0, "the boss brings his own tune")
	var boss: Enemy = w.enemies[m.state.boss]
	boss.set_physics_process(false)
	note("boss at 60 %")
	boss.hp = boss.max_hp * 0.6
	await wait(1.6, 15.0)
	ok(near(Sound.heat_now(), BossFinale.heat(boss)) and Sound.heat_now() > 0.5, "wilder in his second phase")
	note("boss at 20 %")
	boss.hp = boss.max_hp * 0.2
	await wait(1.6, 18.0)
	ok(near(Sound.heat_now(), 1.0) and near(layer(), 1.0), "wildest in his last")
	note("boss beaten")
	boss.hp = 0.0
	boss.state = Enemy.State.DEAD
	await wait(5.5, 6.0)
	ok(Sound.heat_now() == 0.0, "calm when he is beaten")
	m.set_process(false)              # the mission no longer says how wild it is
	Sound.music("frozen")             # its fights keep time with the tune, so it is put on the beat like this
	Sound.heat(1.0)
	await wait(1.5)
	Sound.tune_from(20.0)
	await wait(1.0)
	ok(absf(Sound.tune_time() - 21.0) < 0.15 and near(layer(), 1.0), "a tune with a layer can be moved to the beat (%.2f s)" % Sound.tune_time())
	Sound.music("menu")
	await wait(2.2)
	ok(Sound.heat_now() == 0.0 and Sound._decks[Sound._deck].stream is AudioStreamOggVorbis, "a tune without a layer still plays")
	note("results")
	w._on_mission_over(true)
	await wait(8.0, 14.0)
	ok(Sound.tune() == "results", "a calm tune under the results")
	note("lobby")
	Net.return_to_lobby()
	await wait(3.0)
	var lobby: Node = get_tree().current_scene
	ok(lobby != null and lobby.has_method("open_page") and Sound.tune() == "menu", "the lobby has the tune of the menu")
	lobby.open_page("shop")
	await wait(2.5, 12.0)
	ok(Sound.tune() == "shop", "the shop has its own")
	lobby.open_page("play")
	await wait(2.5)
	ok(Sound.tune() == "menu", "and leaving it brings the other one back")
	_tape.set_recording_active(false)
	var tape := _tape.get_recording()
	ok(tape != null and tape.save_to_wav(ProjectSettings.globalize_path("res://").path_join("../build/music_check.wav")) == OK, "recorded %.0f s" % (tape.get_length() if tape else 0.0))
	print("music_check: %d failures" % failures)
	get_tree().quit(failures)
