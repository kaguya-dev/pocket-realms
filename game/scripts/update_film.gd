class_name UpdateFilm
extends Node3D
## What is new, as a trailer that the game plays by itself: once on the first start after an update, and
## again from "About the game". Nothing is a video; toys, foes and worlds are the real ones.
## Every version has its shots in data/news.json, and tools/export refuses a version without any.
##   {"show": "world", "world": "table", "card": ["Dicey Heights", "A new world to visit"]}
## `show` names a pair of functions here: _build_<show> puts things on the stage while nobody sees it,
## _act_<show> happens when the shot begins (it may be missing). "short": true stays in the brief version.

const TIME := 3.9              ## seconds of a shot that says nothing else
const BEHIND := Vector3(0, -1.5, -27)      ## where the little world floats, seen from the stage

## Where the camera stands and where it glides to: [from, looks at, opening], from the usual side.
const VIEWS := {
	"title": [[Vector3(-3.4, 1.7, 9.8), Vector3(0, 0.6, 0), 40.0], [Vector3(0.6, 2.1, 11.4), Vector3(0, 0.75, 0), 40.0]],
	"world": [[Vector3(-17, 12.0, 1.0), BEHIND + Vector3(0, 1.0, 0), 44.0], [Vector3(13, 6.0, -3.0), BEHIND + Vector3(0, 1.6, 0), 40.0]],
	"foes": [[Vector3(-3.6, 1.6, 9.6), Vector3(-0.5, 0.6, 0), 42.0], [Vector3(3.0, 1.9, 10.2), Vector3(0.4, 0.6, 0), 42.0]],
	"boss": [[Vector3(-3.2, 0.9, 12.6), Vector3(0, 2.4, 0), 47.0], [Vector3(1.6, 1.5, 14.6), Vector3(0, 2.4, 0), 45.0]],
	"class": [[Vector3(-3.4, 1.5, 5.4), Vector3(0.0, 0.7, 0.9), 40.0], [Vector3(-1.6, 1.6, 7.0), Vector3(-0.9, 0.65, 0.9), 42.0]],
	"roll": [[Vector3(-2.6, 2.8, 10.6), Vector3(-0.5, 0.9, 0.6), 42.0], [Vector3(-1.6, 3.0, 9.0), Vector3(0.9, 0.6, 0.6), 42.0]],
	"looks": [[Vector3(4.4, 1.7, 8.8), Vector3(0.7, 0.7, 0.4), 40.0], [Vector3(-2.8, 1.9, 9.6), Vector3(-0.2, 0.7, 0.4), 40.0]],
	"story": [[Vector3(-2.6, 1.9, 8.8), Vector3(0.4, 1.0, 0), 40.0], [Vector3(1.8, 2.3, 7.6), Vector3(0.8, 1.0, 0), 40.0]]}

static var playing := false

var _shots: Array              ## from the file, those that this version of the game can show
var _groups: Array[Node3D] = []
var _skies := {}               ## world id -> its Realm
var _airs := {}                ## world id -> its Environment
var _globe := WorldGlobe.new(1.0)
var _film: Cinema
var _at := -1
var _time := 0.0

# --- When --------------------------------------------------------------------------------------------------

static func version() -> String: return ProjectSettings.get_setting("application/config/version")

static func news(of := version()) -> Dictionary: return GameData._load("news.json").get(of, {})

static func _newer(a: String, b: String) -> bool:
	var x := a.split_floats(".")
	var y := b.split_floats(".")
	for i in maxi(x.size(), y.size()):
		var one := x[i] if i < x.size() else 0.0
		var two := y[i] if i < y.size() else 0.0
		if one != two:
			return one > two
	return false

## This version's shots, and behind them those of every version somebody skipped.
static func shots() -> Array:
	var out: Array = news().shots.duplicate()
	var last: String = Settings.get_value("news_seen")
	if last == version():
		return out
	var skipped: Array = GameData._load("news.json").keys().filter(func(v): return _newer(version(), v) and _newer(v, last))
	skipped.sort_custom(_newer)
	for old: String in skipped:
		out += news(old).shots.filter(func(shot): return shot.show != "title")
	return out

## Somebody who played before this version, and has not been told what is new.
static func due() -> bool:
	return Story.is_told() and Profile.has_character() and not Profile.needs_class() and Settings.get_value("news_seen") != version() and not news().is_empty()

static func seen() -> void:
	if Settings.get_value("news_seen") != version():
		Settings.set_value("news_seen", version())

## Over the title screen. `hide` steps aside meanwhile. True once it is over, seen or skipped.
static func show_on(screen: Node, hide: Array) -> void:
	if playing or news().is_empty():
		return
	playing = true
	await StoryScenes.alone(screen, hide, func(set_: Node3D) -> Cinema:
		var show_ := UpdateFilm.new()
		set_.add_child(show_)
		return show_.play(screen, "full" if Cinema.wanted() == "off" else Cinema.wanted()))
	playing = false

# --- The film ------------------------------------------------------------------------------------------------

func play(on: Node, how: String) -> Cinema:
	var bent := Toy.world_bends
	Toy.set_world_bend(false)
	Sound.music(news().get("music", "menu"))
	_shots = usable(shots()).filter(func(shot): return how != "short" or shot.get("short", false))
	add_child(_globe)
	_globe.position = _place(BEHIND)
	_make_sky(_world_of(_shots[0]))
	var film := []
	for i in _shots.size():
		var shot: Dictionary = _shots[i]
		_make_sky(_world_of(shot))
		var group := Node3D.new()
		group.rotation.y = GameCamera.YAW
		add_child(group)
		_groups.append(group)
		if has_method("_build_" + shot.show):
			call("_build_" + shot.show, group, shot)
		_show_group(group, false)
		var view: Array = VIEWS[shot.show]
		film.append({"time": shot.get("time", TIME), "from": _view(view[0]), "to": _view(view[1]), "ease": false,
			"card": [String(shot.card[0]).replace("%s", version()), shot.card[1]], "do": _begin.bind(i)})
	_film = Cinema.play(on, film)
	_film.hold = StoryScenes.HOLD
	_film._camera.environment = _airs[_world_of(_shots[0])]
	_film.done.connect(func(_skipped):
		Toy.set_world_bend(bent)
		Sound.music("menu"))
	return _film

## A world, foe or class that was taken out, or isn't in yet, must not stop the show.
static func usable(shots: Array) -> Array:
	return shots.filter(func(shot):
		return VIEWS.has(shot.show) and shot.get("world", "forest") in GameData.WORLDS and GameData.enemies().has(shot.get("boss", "boss")) and GameData.classes().has(shot.get("class", "guard")))

func _world_of(shot: Dictionary) -> String: return shot.get("world", "forest")

## Every world has its own light. All are ready before the first picture; one shines at a time.
func _make_sky(id: String) -> void:
	if _skies.has(id):
		return
	var sky := Realm.new()
	sky.world_id = id
	add_child(sky)
	sky.add_atmosphere(false)
	for air: WorldEnvironment in sky.find_children("*", "WorldEnvironment", true, false):
		_airs[id] = air.environment
		air.queue_free()
	_skies[id] = sky
	var floor_ := Node3D.new()
	floor_.name = "Floor"
	sky.add_child(floor_)
	StoryProps.stage(floor_, id)
	_show_group(sky, false)

func _show_group(group: Node3D, on: bool) -> void:
	group.visible = on
	group.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

func _begin(i: int) -> void:
	_at = i
	_time = 0.0
	var shot: Dictionary = _shots[i]
	for j in _groups.size():
		_show_group(_groups[j], j == i)
	for id in _skies:
		_show_group(_skies[id], id == _world_of(shot))
		_skies[id].get_node("Floor").visible = shot.show != "world"      # it would stand in the way
	if _globe.world_id != _world_of(shot):
		_globe.show_now(_world_of(shot))
	if _film:
		_film._camera.environment = _airs[_world_of(shot)]
	if has_method("_act_" + shot.show):
		call("_act_" + shot.show, _groups[i], shot)

func _process(delta: float) -> void:
	_time += delta
	if _at >= 0 and has_method("_live_" + _shots[_at].show):
		call("_live_" + _shots[_at].show, _groups[_at], delta)

func _place(at: Vector3) -> Vector3: return at.rotated(Vector3.UP, GameCamera.YAW)

func _view(view: Array) -> Array: return [to_global(_place(view[0])), to_global(_place(view[1])), view[2]]

## Calls something later in this shot, unless the film has moved on.
func _later(seconds: float, what: Callable) -> void:
	var tw := _groups[_at].create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(what)

# --- Toys and foes ---------------------------------------------------------------------------------------------

func _toy(group: Node3D, loadout: Dictionary, at: Vector3, yaw := 0.0) -> CharacterVisual:
	var toy := CharacterVisual.new()
	group.add_child(toy)
	toy.setup_hero(Loadout.clean(loadout))
	toy.position = at
	toy.rotation.y = yaw
	toy.loop("Idle")
	toy.anim.advance(0.0)      # or its first picture shows it with both arms out
	return toy

func _foe(group: Node3D, kind: String, at: Vector3, yaw := 0.0) -> CharacterVisual:
	var data: Dictionary = GameData.enemies()[kind]
	var foe := CharacterVisual.new()
	group.add_child(foe)
	foe.setup(data.scene, [], Color(data.look.key))
	foe.scale = Vector3.ONE * float(data.look.get("size", 1.0))
	FoeLook.dress(foe, data.look, kind)
	var look: Object = null
	if data.has("dress"):
		look = Toy.kept(data.dress).new(foe)
	elif kind == "boss":
		look = BossLook.new(foe)
	if look and not look is RefCounted and not look is Node:
		pass
	elif look:
		foe.set_meta("look", look)
	foe.position = at
	foe.rotation.y = yaw
	foe.loop("Idle_Combat")
	return foe

func _all(group: Node3D) -> Array: return group.get_children().filter(func(n): return n is CharacterVisual)

## Your own toy, with friends of the other classes around it.
func _build_title(group: Node3D, _shot: Dictionary) -> void:
	_toy(group, Profile.loadout(), Vector3(0, 0, 1.2))
	var others: Array = GameData.classes().keys().filter(func(c): return c != Profile.data["class"])
	for i in mini(others.size(), 4):
		var x: float = [-1.9, 1.9, -3.5, 3.5][i]
		_toy(group, {"class": others[i], "level": 20, "look": LobbyCreate.STARTS[others[i]]}, Vector3(x, 0, 0.2 - absf(x) * 0.25), -x * 0.06)

func _act_title(group: Node3D, _shot: Dictionary) -> void:
	var toys := _all(group)
	for i in toys.size():
		_later(0.25 + i * 0.16, func(): toys[i].show_emote("cheer" if i == 0 else ["wave", "clap", "cheer", "wave"][i - 1]))

func _build_foes(group: Node3D, shot: Dictionary) -> void:
	var kinds: Array = shot.get("kinds", GameData.world(shot.world).kinds.values())
	for i in kinds.size():
		var x := (i - (kinds.size() - 1) / 2.0) * 2.0
		_foe(group, kinds[i], Vector3(x, 0, 0.4 - absf(x) * 0.22), -x * 0.05)

func _act_foes(group: Node3D, _shot: Dictionary) -> void:
	var foes := _all(group)
	for i in foes.size():
		foes[i].visible = false
		_later(0.12 + i * 0.28, func():
			foes[i].visible = true
			foes[i].squash(1.5)
			foes[i].once("Spawn_Ground_Skeletons", 0.7)
			Fx.puff(_groups[_at], foes[i].global_position, UiKit.CREAM, 1.0))

func _build_boss(group: Node3D, shot: Dictionary) -> void:
	_foe(group, shot.boss, Vector3.ZERO)

func _act_boss(group: Node3D, _shot: Dictionary) -> void:
	var boss: CharacterVisual = _all(group)[0]
	boss.position.y = 7.0
	var tw := boss.create_tween()
	tw.tween_property(boss, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		boss.squash(1.8)
		_film.shake(0.22)
		Fx.dust(group, group.to_global(Vector3(0, 0.1, 0.6)), UiKit.CREAM, 16, 0.6)
		Sound.play("gate_close"))

# --- A new class -------------------------------------------------------------------------------------------------

func _build_class(group: Node3D, shot: Dictionary) -> void:
	var toy := _toy(group, {"class": shot["class"], "level": 30, "look": shot.get("look", LobbyCreate.STARTS[shot["class"]]),
		"equip": {"weapon": {"id": shot.weapon, "rarity": 3, "level": 30, "affixes": [], "uid": "new"}}}, Vector3(0.7, 0, 0.9), -PI / 2)
	var goal := StoryProps.pedestal(group, Color(GameData.classes()[shot["class"]].color))
	goal.position = Vector3(-5.2, 0, 0.9)

func _act_class(group: Node3D, shot: Dictionary) -> void:
	var toy: CharacterVisual = _all(group)[0]
	if shot["class"] != "archer":
		_later(0.4, func(): toy.once("Cheer", 1.4))
		return
	var pose: Array = Charge.skill(GameData.items()[shot.weapon].moves).pose
	toy.pose(pose[0], pose[1])
	for i in 3:
		_later(0.35 + i * 1.15, func():
			var pull := toy.create_tween()
			pull.tween_method(toy.draw_bow, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
			pull.tween_interval(0.12)
			pull.tween_callback(func():
				toy.draw_bow(0.0)
				toy.squash(0.7)
				_dart(group, toy.position + Vector3(-0.8, 1.05, 0))))

func _dart(group: Node3D, from: Vector3) -> void:
	var dart := MeshInstance3D.new()
	dart.mesh = ArcherDart.mesh("dart_gold")
	group.add_child(dart)
	dart.position = from
	dart.rotation.y = -PI / 2
	Fx.star(group, group.to_global(from), 1.0, UiKit.GOLD)
	Sound.play("bolt")
	var tw := dart.create_tween()
	tw.tween_property(dart, "position:x", -5.0, 0.24)
	tw.tween_callback(func():
		Fx.star(group, dart.global_position, 2.6, UiKit.CORAL)
		dart.queue_free())

# --- Away in the last moment ----------------------------------------------------------------------------------

func _build_roll(group: Node3D, shot: Dictionary) -> void:
	var toy := _toy(group, Profile.loadout(), Vector3(-0.6, 0, 0.9), PI / 2)
	toy.set_meta("roller", true)
	_foe(group, shot.get("foe", "warrior"), Vector3(-3.4, 0, -0.2), PI / 2)

func _act_roll(group: Node3D, _shot: Dictionary) -> void:
	var toy: CharacterVisual = _all(group).filter(func(v): return v.has_meta("roller"))[0]
	var foe: CharacterVisual = _all(group).filter(func(v): return not v.has_meta("roller"))[0]
	_later(0.7, func():
		var mark := FoeMark.new("circle", 1.7, 0.0, 1.3)
		group.add_child(mark)
		mark.position = Vector3(-0.6, 0.03, 0.9)
		foe.once("Cheer", 1.2))
	_later(1.85, func():
		toy.once("Dodge_Forward", Player.DODGE_TIME + 0.05)
		toy.squash(-1.0)
		toy.create_tween().tween_property(toy, "position:x", 3.1, Player.DODGE_TIME + 0.05))
	_later(2.02, func():
		Fx.dust(group, group.to_global(Vector3(-0.6, 0.1, 0.9)), UiKit.CREAM, 16, 0.6)
		_film.shake(0.12)
		Fx.star(group, toy.global_position + Vector3.UP * 1.2, 1.5, Color("ffe9a8"))
		Sound.play("frost_note_3", null, 0.35))
	_later(2.6, func(): toy.show_emote("cheer"))

# --- New things to wear, emotes, pets --------------------------------------------------------------------------------

func _build_looks(group: Node3D, shot: Dictionary) -> void:
	var cast: Array = shot.toys
	for i in cast.size():
		var x := (i - (cast.size() - 1) / 2.0) * 1.95
		var toy := _toy(group, {"class": cast[i]["class"], "level": 20, "look": cast[i].look}, Vector3(x, 0, 0.4 - absf(x) * 0.18), -x * 0.05)
		toy.set_meta("emote", cast[i].emote)
		var pet := Pet.of({"look": {"pet": cast[i].get("pet", "none")}})
		if pet:
			pet.sit(toy, Vector3(x + 0.85, 0, 1.5), group)

func _act_looks(group: Node3D, _shot: Dictionary) -> void:
	for toy: CharacterVisual in _all(group):
		toy.show_emote(toy.get_meta("emote"))

# --- The story -----------------------------------------------------------------------------------------------------------

func _build_story(group: Node3D, _shot: Dictionary) -> void:
	var key := Node3D.new()
	key.name = "Key"
	key.position = Vector3(-0.6, 1.5, 0)
	key.scale = Vector3.ONE * 0.5
	group.add_child(key)
	var parts := StoryProps.whole_key(key)
	var i := 0
	for which in parts:      # in pieces, but one can see what it was
		parts[which].position += Vector3(sin(i * 2.4) * 0.55, cos(i * 1.7) * 0.3, cos(i * 2.4) * 0.35)
		parts[which].rotation += Vector3(0.25 * sin(i * 3.0), 0, 0.3 * cos(i * 2.0))
		i += 1
	var thief := RivalLook.toy()
	thief.position = Vector3(6.4, 0, -0.8)
	thief.rotation.y = -PI / 2 + 0.4
	group.add_child(thief)

func _act_story(group: Node3D, _shot: Dictionary) -> void:
	var thief: CharacterVisual = _all(group)[0]
	thief.loop("Walking_D_Skeletons")
	thief.waddle = 0.6
	var tw := thief.create_tween()
	tw.tween_property(thief, "position:x", 2.3, 2.2)
	tw.tween_callback(func(): thief.loop("Idle"))

func _live_story(group: Node3D, delta: float) -> void: group.get_node("Key").rotate_y(delta * 0.8)
