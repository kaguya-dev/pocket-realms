extends Node
## All sound. The files come from tools/make_audio.py.
##   Sound.play("hit", position)   somewhere in the world, louder near the local player
##   Sound.play("coin")            in the interface
##   Sound.music("forest")         crossfades; "" fades out
## Every button clicks by itself. Give it the meta "sfx" to use another sound, or "" for silence.

const FOLDER := "res://assets/audio/"
const TRACKS := ["menu", "forest", "boss"]
## name: [seconds before it may start again, how many may overlap, random pitch, versions]
const SOUNDS := {
	"swing": [0.05, 4, 0.07, 3], "swing_heavy": [0.08, 3, 0.06, 2],
	"hit": [0.04, 4, 0.08, 4], "hit_heavy": [0.06, 3, 0.05, 2], "crit": [0.08, 2, 0.02, 1],
	"hurt": [0.10, 3, 0.05, 2], "down": [0.3, 2, 0.0, 1], "revive": [0.3, 2, 0.0, 1],
	"dodge": [0.08, 3, 0.06, 2], "step": [0.06, 4, 0.10, 4], "bolt": [0.05, 4, 0.06, 2],
	"bomb_tick": [0.10, 3, 0.03, 1], "explode": [0.07, 3, 0.06, 2], "land": [0.08, 3, 0.07, 2], "bubble": [0.08, 3, 0.06, 2],
	"coin": [0.045, 5, 0.0, 1], "item": [0.08, 3, 0.0, 1], "item_rare": [0.2, 2, 0.0, 1], "level_up": [0.5, 1, 0.0, 1],
	"victory": [1.0, 1, 0.0, 1], "defeat": [1.0, 1, 0.0, 1],
	"foe_die": [0.05, 4, 0.08, 3], "foe_spawn": [0.08, 3, 0.10, 1], "foe_windup": [0.10, 3, 0.06, 1], "foe_shoot": [0.06, 3, 0.07, 2],
	"boss_roar": [0.5, 1, 0.03, 1], "boss_slam": [0.15, 2, 0.04, 1], "boss_phase": [0.5, 1, 0.0, 1], "boss_die": [1.0, 1, 0.0, 1],
	"gate_open": [0.2, 2, 0.0, 1], "gate_close": [0.2, 2, 0.03, 1], "chest_open": [0.2, 2, 0.0, 1],
	"wave_start": [0.5, 1, 0.0, 1], "checkpoint": [0.5, 1, 0.0, 1],
	"ability_whirl": [0.1, 3, 0.04, 1], "ability_leap": [0.1, 3, 0.05, 1], "ability_bomb": [0.1, 3, 0.05, 1],
	"ability_music_box": [0.5, 2, 0.0, 1], "ability_overwind": [0.1, 3, 0.0, 1], "ability_bubble": [0.1, 3, 0.0, 1],
	"use_oil_can": [0.1, 3, 0.0, 1], "use_firecracker": [0.1, 3, 0.04, 1], "use_candy": [0.1, 3, 0.0, 1], "use_spare_key": [0.1, 3, 0.0, 1],
	"ui_click": [0.03, 3, 0.03, 1], "ui_hover": [0.04, 3, 0.05, 1], "ui_back": [0.05, 2, 0.02, 1], "ui_equip": [0.05, 3, 0.02, 1],
	"ui_buy": [0.05, 3, 0.0, 1], "ui_sell": [0.05, 3, 0.0, 1], "ui_ready": [0.1, 2, 0.0, 1], "ui_error": [0.1, 1, 0.0, 1], "ui_start": [0.3, 1, 0.0, 1],
}
## Big moments push the music down for this many seconds.
const DUCKS := {"victory": 3.0, "defeat": 3.5, "boss_phase": 2.2}
const COIN_STEPS := [0, 2, 4, 7, 9, 12, 14, 16]      ## semitones: a handful of coins climbs a scale
const FULL_VOLUME_RANGE := 9.0
const HEARING_RANGE := 42.0

var _streams := {}          ## name -> Array of AudioStream
var _last := {}             ## name -> when it last played, in seconds
var _spots: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _started := {}          ## player node -> [name, when]
var _ear := AudioListener3D.new()
var _track := ""
var _decks: Array[AudioStreamPlayer] = []      ## two music players, so one can fade out under the other
var _deck_tweens: Array[Tween] = [null, null]
var _deck := 0
var _duck := 0.0            ## dB taken off the music right now
var _duck_tween: Tween
var _coins := 0
var _unknown := {}
var _save_timer := Timer.new()

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_make_buses()
	for sound in SOUNDS:
		_streams[sound] = _load_versions(sound, SOUNDS[sound][3])
	for i in 24:
		var spot := AudioStreamPlayer3D.new()
		spot.bus = "SFX"
		spot.unit_size = FULL_VOLUME_RANGE
		spot.max_db = 0.0
		spot.max_distance = HEARING_RANGE
		spot.panning_strength = 0.6
		spot.attenuation_filter_db = -8.0
		_spots.append(spot)
		add_child(spot)
	for i in 10:
		_flat.append(_flat_player("SFX"))
	for i in 2:
		_decks.append(_flat_player("Music"))
	add_child(_ear)
	_ear.make_current()
	_save_timer.one_shot = true
	_save_timer.timeout.connect(Profile.save)
	add_child(_save_timer)
	get_tree().node_added.connect(_on_node_added)

func _exit_tree() -> void:
	if not _save_timer.is_stopped():
		Profile.save()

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
	for bus in ["Music", "SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
		_apply_volume(bus.to_lower())
	# A big brawl gets squeezed together instead of piling up; the limiter is the safety net.
	var squeeze := AudioEffectCompressor.new()
	squeeze.threshold = -14.0
	squeeze.ratio = 3.0
	squeeze.attack_us = 2000.0
	squeeze.release_ms = 120.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), squeeze)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)

func set_volume(bus: String, value: float) -> void:
	Profile.account.volume[bus] = clampf(value, 0.0, 1.0)
	_apply_volume(bus)
	_save_timer.start(0.4)      # a dragged slider calls this many times a second

func _apply_volume(bus: String) -> void:
	var value := float(Profile.account.volume.get(bus, 0.8))
	var index := AudioServer.get_bus_index("Music" if bus == "music" else "SFX")
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)) + (_duck if bus == "music" else 0.0))
	AudioServer.set_bus_mute(index, value <= 0.0)

func _set_duck(db: float) -> void:
	_duck = db
	_apply_volume("music")

func _duck_music(seconds: float) -> void:
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck, _duck, -9.0, 0.15)
	_duck_tween.tween_interval(seconds)
	_duck_tween.tween_method(_set_duck, -9.0, 0.0, 1.2)

# --- Effects -------------------------------------------------------------------------

func play(sound: String, at: Variant = null, volume := 1.0) -> void:
	if _streams.get(sound, []).is_empty():
		if not _unknown.has(sound):
			_unknown[sound] = true
			push_warning("No sound called '%s'" % sound)
		return
	var rules: Array = SOUNDS[sound]
	var now := Time.get_ticks_msec() / 1000.0
	var since: float = now - _last.get(sound, -100.0)
	if volume <= 0.0 or since < rules[0]:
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
	_started[player] = [sound, now]
	if at is Vector3:
		player.global_position = at
	player.stream = _streams[sound].pick_random()
	player.volume_db = linear_to_db(volume)
	player.pitch_scale = 1.0 + randf_range(-rules[2], rules[2])
	if sound == "coin":
		_coins = _coins + 1 if since < 0.35 else 0
		player.pitch_scale = 2.0 ** (COIN_STEPS[mini(_coins, COIN_STEPS.size() - 1)] / 12.0)
	player.play()
	if DUCKS.has(sound):
		_duck_music(DUCKS[sound])

## A silent player, or the one that has played longest. Null when this sound already has all its voices.
func _free_player(pool: Array, sound: String, voices: int) -> Node:
	var free: Node = null
	var oldest: Node = pool[0]
	for player in pool:
		if not player.playing:
			free = player
			continue
		if _started[player][0] == sound:
			voices -= 1
		if not oldest.playing or _started[player][1] < _started[oldest][1]:
			oldest = player
	if voices <= 0:
		return null
	return free if free else oldest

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

func _process(_delta: float) -> void:
	if Net.world:
		_place_ear()
		if not _ear.is_current():
			_ear.make_current()

# --- Music ---------------------------------------------------------------------------

func music(track: String) -> void:
	if track == _track:
		return
	if track != "" and not track in TRACKS:
		push_warning("No music called '%s'" % track)
		return
	_track = track
	_fade(_deck, -60.0, 1.2)
	if track == "":
		return
	_deck = 1 - _deck
	_decks[_deck].stream = load(FOLDER + "music_" + track + ".ogg")
	_decks[_deck].volume_db = -24.0
	_decks[_deck].play()
	_fade(_deck, 0.0, 0.8)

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
		node.mouse_entered.connect(_on_button_hover.bind(node))
		node.focus_entered.connect(_on_button_focus.bind(node))

func _on_button_pressed(button: BaseButton) -> void:
	var sound: String = button.get_meta("sfx", "ui_click")
	if sound != "":
		play(sound)

func _on_button_hover(button: BaseButton) -> void:
	if not button.disabled and button.get_meta("sfx", "ui_click") != "":
		play("ui_hover")

## Moving with the keyboard or a gamepad. Focus also changes on clicks and when a page opens: no sound then.
func _on_button_focus(button: BaseButton) -> void:
	for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"]:
		if Input.is_action_pressed(action):
			_on_button_hover(button)
			return
