extends Node
## All sound. The files come from tools/make_audio.py (synthesised) and tools/music (recorded instruments).
##   Sound.play("hit", position)   somewhere in the world, louder near the local player
##   Sound.play("coin")            in the interface
##   Sound.music("forest")         crossfades; "" fades out
##   Sound.heat(1.0)               turns up the layer of the tune that is playing, if it has one; 0 = calm
## Every button clicks by itself. Give it the meta "sfx" to use another sound, or "" for silence.

const FOLDER := "res://assets/audio/"
const TRACKS := ["menu", "forest", "haunted", "future", "desert", "boss", "frozen", "frozen_boss", "table", "table_boss", "orla", "library", "library_boss", "circus", "circus_boss"]
## tune: a second recording of the same length and chords. Both always run in step; a fight turns this one up.
## Fully up, the two together are exactly the wild mix; halfway they are a crossfade (see for_game in tools/music/render.py).
## "boss" is for every world without a boss tune of its own.
const LAYERS := {"forest": "forest_fight", "desert": "desert_fight", "frozen": "frozen_fight", "haunted": "haunted_fight",
	"boss": "boss_fury", "frozen_boss": "frozen_boss_fury", "circus": "circus_fight", "circus_boss": "circus_boss_fury"}
## Who plays for a tune that isn't recorded yet.
const STAND_INS := {"circus": "table", "circus_boss": "boss"}
const HEAT_UP := 1.2          ## seconds from calm to full: a fight is there at once
const HEAT_DOWN := 5.0        ## and lets go slowly
## name: [seconds before it may start again, how many may overlap, random pitch, versions]
const SOUNDS := {
	"hit": [0.09, 2, 0.05, 4], "hit_heavy": [0.12, 1, 0.04, 2], "crit": [0.15, 1, 0.0, 1], "foe_die": [0.12, 2, 0.05, 3],
	"hurt": [0.25, 1, 0.04, 2], "down": [0.3, 1, 0.0, 1], "revive": [0.3, 1, 0.0, 1],
	"explode": [0.2, 1, 0.05, 2], "bubble": [0.2, 1, 0.05, 2],
	"coin": [0.09, 2, 0.0, 1], "item": [0.2, 1, 0.0, 1], "item_rare": [0.4, 1, 0.0, 1], "level_up": [0.5, 1, 0.0, 1],
	"victory": [1.0, 1, 0.0, 1], "defeat": [1.0, 1, 0.0, 1],
	"boss_roar": [0.5, 1, 0.03, 1], "boss_slam": [0.3, 1, 0.04, 1], "boss_phase": [0.5, 1, 0.0, 1], "boss_die": [1.0, 1, 0.0, 1],
	"sand_spout": [0.6, 1, 0.04, 1], "sand_fall": [0.8, 1, 0.0, 1],
	"die_roll": [0.8, 1, 0.03, 1], "tile_flip": [0.8, 1, 0.03, 1],
	"gate_open": [0.3, 1, 0.0, 1], "gate_close": [0.3, 1, 0.0, 1], "chest_open": [0.3, 1, 0.0, 1],
	"wave_start": [0.5, 1, 0.0, 1], "checkpoint": [0.5, 1, 0.0, 1],
	"ability_whirl": [0.2, 1, 0.03, 1], "ability_leap": [0.2, 1, 0.03, 1], "ability_bomb": [0.2, 1, 0.03, 1],
	"ability_music_box": [5.0, 1, 0.0, 1], "ability_overwind": [0.2, 1, 0.0, 1], "ability_bubble": [0.2, 1, 0.0, 1],
	"use_oil_can": [0.2, 1, 0.0, 1], "use_firecracker": [0.2, 1, 0.0, 1], "use_candy": [0.2, 1, 0.0, 1], "use_spare_key": [0.2, 1, 0.0, 1],
	"ult_ready": [0.5, 1, 0.0, 1], "ult_guard": [0.3, 1, 0.0, 1], "ult_brawler": [0.3, 1, 0.0, 1],
	"ult_tinker": [0.3, 1, 0.0, 1], "ult_puppet": [0.3, 1, 0.0, 1], "ult_music": [0.3, 1, 0.0, 1],
	"ult_guard_parade": [0.3, 1, 0.0, 1], "ult_guard_magnet": [0.3, 1, 0.0, 1], "ult_brawler_top": [0.3, 1, 0.0, 1], "ult_brawler_punch": [0.3, 1, 0.0, 1], "ult_tinker_train": [0.3, 1, 0.0, 1], "ult_tinker_coil": [0.3, 1, 0.0, 1],
	"ult_puppet_curtain": [0.3, 1, 0.0, 1], "ult_puppet_strings": [0.3, 1, 0.0, 1], "ult_maker_march": [0.3, 1, 0.0, 1], "ult_maker_lullaby": [0.3, 1, 0.0, 1], "ult_together": [0.3, 1, 0.0, 1],
	"ult_archer": [0.3, 1, 0.0, 1], "ult_archer_target": [0.3, 1, 0.0, 1], "ult_archer_pegs": [0.3, 1, 0.0, 1],
	"ui_click": [0.06, 1, 0.0, 1], "ui_back": [0.06, 1, 0.0, 1], "ui_equip": [0.08, 1, 0.0, 1],
	"ui_buy": [0.08, 1, 0.0, 1], "ui_sell": [0.08, 1, 0.0, 1], "ui_ready": [0.1, 1, 0.0, 1], "ui_error": [0.15, 1, 0.0, 1], "ui_start": [0.3, 1, 0.0, 1],
	"room_wait": [0.3, 1, 0.0, 1], "room_start": [0.5, 1, 0.0, 1], "map_open": [0.1, 1, 0.0, 1], "map_close": [0.1, 1, 0.0, 1],
	"tic_hoot": [20.0, 1, 0.02, 1],
	"perk": [0.2, 1, 0.0, 1], "class_pick": [0.15, 1, 0.0, 1],
	"frost_note_1": [0.2, 1, 0.0, 1], "frost_note_2": [0.2, 1, 0.0, 1], "frost_note_3": [0.2, 1, 0.0, 1], "frost_note_4": [0.2, 1, 0.0, 1],
	"frost_note_5": [0.2, 1, 0.0, 1], "frost_all": [1.0, 1, 0.0, 1], "frost_pipe": [1.2, 1, 0.03, 1],
}
## Things that happen all the time are silent on purpose; what you see is enough.
const SILENT := ["swing", "swing_heavy", "step", "dodge", "land", "bolt", "bomb_tick", "foe_spawn", "foe_windup", "foe_shoot", "ui_hover"]
## What the menus say, and what the world does by itself: each with a volume of its own.
const MENU := ["ui_click", "ui_back", "ui_equip", "ui_buy", "ui_sell", "ui_ready", "ui_error", "ui_start", "map_open", "map_close", "tic_hoot", "perk", "class_pick"]
const SURROUNDINGS := ["sand_spout", "sand_fall", "gate_open", "gate_close", "frost_pipe", "room_wait"]
const BUSES := {"music": "Music", "sfx": "SFX", "menu_sounds": "Menu", "surroundings": "Surroundings"}      ## setting -> bus
## These always come through; everything else in the world gets softer, then drops out, as a fight gets busy.
const CLEAR := ["hurt", "down", "revive", "boss_roar", "boss_slam", "boss_phase", "boss_die"]
const BUSY_LIMIT := 5.0
const BUSY_CALM_PER_SECOND := 3.0
## Big moments push the music down for this many seconds.
const DUCKS := {"victory": 3.0, "defeat": 3.5, "boss_phase": 2.2}
const COIN_STEPS := [0, 2, 4, 7]      ## semitones: a shower of coins is a few rising plucks, then quiet
const FULL_VOLUME_RANGE := 5.0
const HEARING_RANGE := 28.0

var _streams := {}          ## name -> Array of AudioStream
var _last := {}             ## name -> when it last played, in seconds
var _spots: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _started := {}          ## player node -> name of its last sound
var _ear := AudioListener3D.new()
var _track := ""
var _decks: Array[AudioStreamPlayer] = []      ## two music players, so one can fade out under the other
var _deck_tweens: Array[Tween] = [null, null]
var _deck := 0
var _layered := {}          ## tune -> both recordings in one stream
var _heat := 0.0            ## how loud the layer is right now, 0 to 1
var _heat_wanted := 0.0
var _duck := 0.0            ## dB taken off the music right now
var _duck_tween: Tween
var _coins := 0
var _last_coin := -100.0
var _busy := 0.0            ## how much is going on in the fight right now
var _unknown := {}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_make_buses()
	for sound in SOUNDS:
		_streams[sound] = _load_versions(sound, SOUNDS[sound][3])
	for i in 8:
		var spot := AudioStreamPlayer3D.new()
		spot.bus = "SFX"
		spot.unit_size = FULL_VOLUME_RANGE
		spot.max_db = 0.0
		spot.max_distance = HEARING_RANGE
		spot.panning_strength = 0.6
		spot.attenuation_filter_db = -8.0
		_spots.append(spot)
		add_child(spot)
	for i in 6:
		_flat.append(_flat_player("SFX"))
	for i in 2:
		_decks.append(_flat_player("Music"))
	add_child(_ear)
	_ear.make_current()
	get_tree().node_added.connect(_on_node_added)

func _flat_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

func _load_versions(sound: String, count: int) -> Array:
	var list := []
	for i in count:
		var file := sound if count == 1 else "%s_%d" % [sound, i + 1]
		for ending in [".wav", ".ogg"]:
			if ResourceLoader.exists(FOLDER + file + ending):
				list.append(load(FOLDER + file + ending))
				break
	return list

# --- Volume --------------------------------------------------------------------------

func _make_buses() -> void:
	for setting: String in BUSES:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUSES[setting])
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
		_apply_volume(setting)
	# Overlapping effects get squeezed together instead of piling up; the limiters are the safety net.
	var squeeze := AudioEffectCompressor.new()
	squeeze.threshold = -28.0
	squeeze.ratio = 3.0
	squeeze.attack_us = 1000.0
	squeeze.release_ms = 200.0
	for bus in ["SFX", "Menu", "Surroundings"]:
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), squeeze)
		_add_limiter(bus, -14.0)
	_add_limiter("Master", -8.0)

func _add_limiter(bus: String, ceiling: float) -> void:
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = ceiling
	AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), limiter)

func set_volume(bus: String, value: float) -> void:
	Settings.set_value(bus, value)
	_apply_volume(bus)

func _apply_volume(bus: String) -> void:
	var value := float(Settings.get_value(bus))
	var index := AudioServer.get_bus_index(BUSES[bus])
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)) + (_duck if bus == "music" else 0.0))
	AudioServer.set_bus_mute(index, value <= 0.0)

func _set_duck(db: float) -> void:
	_duck = db
	_apply_volume("music")

func _duck_music(seconds: float) -> void:
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck, _duck, -6.0, 0.3)
	_duck_tween.tween_interval(seconds)
	_duck_tween.tween_method(_set_duck, -6.0, 0.0, 1.5)

# --- Effects -------------------------------------------------------------------------

func play(sound: String, at: Variant = null, volume := 1.0) -> void:
	if sound in SILENT:
		return
	if _streams.get(sound, []).is_empty():
		if not _unknown.has(sound):
			_unknown[sound] = true
			push_warning("No sound called '%s'" % sound)
		return
	var rules: Array = SOUNDS[sound]
	var now := Time.get_ticks_msec() / 1000.0
	var since: float = now - _last.get(sound, -100.0)
	if sound == "coin":
		_coins = 0 if now - _last_coin > 0.5 else _coins
		_last_coin = now
		if _coins >= COIN_STEPS.size():
			return
	if volume <= 0.0 or since < rules[0]:
		return
	var in_crowd: bool = at is Vector3 and not sound in CLEAR
	if in_crowd and _busy >= BUSY_LIMIT:
		return
	var player: Node
	if at is Vector3:
		_place_ear()
		if _ear.global_position.distance_to(at) > HEARING_RANGE:
			return
		player = _free_player(_spots, sound, rules[1])
	else:
		player = _free_player(_flat, sound, rules[1])
	if player == null:
		return
	_last[sound] = now
	_started[player] = sound
	if at is Vector3:
		player.global_position = at
	player.bus = "Menu" if sound in MENU else "Surroundings" if sound in SURROUNDINGS else "SFX"
	player.stream = _streams[sound].pick_random()
	player.volume_db = linear_to_db(volume)
	if in_crowd:
		player.volume_db -= 1.5 * _busy
		_busy += 1.0
	player.pitch_scale = 1.0 + randf_range(-rules[2], rules[2])
	if sound == "coin":
		player.pitch_scale = 2.0 ** (COIN_STEPS[_coins] / 12.0)
		_coins += 1
	player.play()
	if DUCKS.has(sound):
		_duck_music(DUCKS[sound])

## Null when this sound already has all its voices, or everything is in use: then it is simply left out.
func _free_player(pool: Array, sound: String, voices: int) -> Node:
	var free: Node = null
	for player in pool:
		if not player.playing:
			free = player
		elif _started[player] == sound:
			voices -= 1
	return free if voices > 0 else null

## We hear from just behind the local player, facing the way the camera looks. From the camera itself
## everything would be equally far away; from the player's exact spot, sounds would flip between ears.
func _place_ear() -> void:
	var facing := Basis(Vector3.UP, GameCamera.YAW)
	var focus := _ear.global_position
	var camera := get_viewport().get_camera_3d()
	var player: Player = Net.world.local_player() if Net.world else null
	if player:
		focus = player.global_position
	elif camera:
		focus = camera.global_position - camera.global_basis.z * GameCamera.DISTANCE
		facing = Basis(Vector3.UP, camera.global_rotation.y)
	_ear.global_transform = Transform3D(facing, focus + facing.z * 4.0 + Vector3.UP * 2.0)

func _process(delta: float) -> void:
	_busy = maxf(0.0, _busy - BUSY_CALM_PER_SECOND * delta)
	if _heat != _heat_wanted:
		_show_heat(move_toward(_heat, _heat_wanted, delta / Engine.time_scale / (HEAT_UP if _heat < _heat_wanted else HEAT_DOWN)))
	if Net.world:
		_place_ear()
		if not _ear.is_current():
			_ear.make_current()

# --- Music ---------------------------------------------------------------------------

func music(track: String) -> void:
	track = there(track)
	if track == _track:
		return
	if track != "" and not track in TRACKS:
		push_warning("No music called '%s'" % track)
		return
	_track = track
	_fade(_deck, -60.0, 1.5)
	if track == "":
		return
	_deck = 1 - _deck
	_heat_wanted = 0.0
	_decks[_deck].stream = _tune_stream(track)
	_show_heat(0.0)
	_decks[_deck].volume_db = -36.0
	_decks[_deck].play()
	_fade(_deck, 0.0, 2.0)

## The tune itself, or its stand-in while the game has no recording of it.
static func there(track: String) -> String:
	return STAND_INS[track] if STAND_INS.has(track) and not ResourceLoader.exists(FOLDER + "music_%s.ogg" % track) else track

## Reads a tune while the level loads, so that it can start in the middle of a fight.
func prepare_music(track: String) -> void:
	track = there(track)
	if track in TRACKS:
		_tune_stream(track)

func _tune_stream(track: String) -> AudioStream:
	var tune_: AudioStream = Toy.kept(FOLDER + "music_" + track + ".ogg")
	if not LAYERS.has(track):
		return tune_
	if not _layered.has(track):
		var both := AudioStreamSynchronized.new()
		both.stream_count = 2
		both.set_sync_stream(0, tune_)
		both.set_sync_stream(1, Toy.kept(FOLDER + "music_" + LAYERS[track] + ".ogg"))
		_layered[track] = both
	return _layered[track]

## How wild it is around the player, 0 to 1. Starts at 0 with every new tune.
func heat(wanted: float) -> void:
	_heat_wanted = clampf(wanted, 0.0, 1.0)

func heat_now() -> float: return _heat

func _show_heat(value: float) -> void:
	_heat = value
	if _layered.has(_track):
		_layered[_track].set_sync_stream_volume(1, linear_to_db(maxf(value, 0.001)))

## Which tune plays, and how far into it we are (-1 = none). Frozen Music Box keeps time with it.
func tune() -> String: return _track

func tune_time() -> float:
	return _decks[_deck].get_playback_position() + AudioServer.get_time_since_last_mix() if _track != "" and _decks[_deck].playing else -1.0

func tune_from(seconds: float) -> void:
	_decks[_deck].seek(seconds)

func _fade(deck: int, db: float, seconds: float) -> void:
	if _deck_tweens[deck]:
		_deck_tweens[deck].kill()
	var tween := create_tween()
	_deck_tweens[deck] = tween
	tween.tween_property(_decks[deck], "volume_db", db, seconds)
	if db < -50.0:
		tween.tween_callback(_decks[deck].stop)

# --- Buttons -------------------------------------------------------------------------

func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed.bind(node))

func _on_button_pressed(button: BaseButton) -> void:
	var sound: String = button.get_meta("sfx", "ui_click")
	if sound != "":
		play(sound)
