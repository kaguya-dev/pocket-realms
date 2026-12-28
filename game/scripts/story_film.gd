class_name StoryFilm
extends Node3D
## The short scenes before and after a boss, and around the duel. Plays in the real arena with the real
## party, or from the story book on a small island with your own toy. Places are seen from the usual
## camera: x to the right, z toward the camera, the middle of the arena at 0.
## Every line in story.json names what happens meanwhile: a function _act_<name> and a view.

const PHONE := Vector3(-2.5, 1.9, 1.5)

## What the camera sees while something happens: [from, looks at, opening] and where it glides to.
const VIEWS := {
	"can": [[Vector3(-0.6, 2.5, 6.6), Vector3(-2.3, 1.9, 1.5), 30.0], [Vector3(-1.0, 2.3, 5.8), Vector3(-2.4, 1.9, 1.5), 30.0]],
	"crackle": [[Vector3(-1.0, 2.3, 5.8), Vector3(-2.4, 1.9, 1.5), 30.0], [Vector3(-1.5, 2.1, 4.9), Vector3(-2.45, 1.9, 1.5), 30.0]],
	"piece": [[Vector3(2.4, 2.6, 6.2), Vector3(0, 1.5, 0), 34.0], [Vector3(1.2, 2.2, 4.4), Vector3(0, 1.6, 0), 32.0]],
	"sneak": [[Vector3(3.6, 1.9, 7.6), Vector3(3.3, 1.2, 0.4), 34.0], [Vector3(1.9, 1.9, 6.6), Vector3(1.0, 1.35, 0.2), 32.0]],
	"jump": [[Vector3(3.3, 2.1, 6.4), Vector3(1.5, 1.7, 0.0), 34.0], [Vector3(2.8, 1.8, 5.3), Vector3(1.4, 1.35, 0.0), 32.0]],
	"flee": [[Vector3(-0.5, 2.3, 8.6), Vector3(2.0, 1.3, 0.0), 38.0], [Vector3(-0.5, 2.6, 9.4), Vector3(4.6, 1.2, -0.6), 40.0]],
	"rumble": [[Vector3(-0.6, 1.0, 8.4), Vector3(0.2, 2.0, 0.0), 46.0], [Vector3(-0.6, 0.8, 7.6), Vector3(0.2, 3.6, 0.0), 50.0]],
	"peek": [[Vector3(1.4, 2.0, 7.4), Vector3(2.7, 1.3, 0.4), 32.0], [Vector3(1.8, 1.8, 5.9), Vector3(2.4, 1.35, 0.4), 30.0]],
	"back": [[Vector3(1.8, 1.8, 5.9), Vector3(2.4, 1.3, 0.4), 30.0], [Vector3(2.0, 1.8, 4.7), Vector3(2.4, 1.15, 0.4), 28.0]],
	"land": [[Vector3(4.4, 1.7, 7.0), Vector3(1.4, 1.9, 0.0), 40.0], [Vector3(3.4, 1.5, 5.8), Vector3(1.4, 1.4, 0.0), 34.0]],
	"snip": [[Vector3(2.2, 1.7, 5.2), Vector3(1.4, 1.5, 0.0), 32.0], [Vector3(2.0, 1.6, 4.3), Vector3(1.4, 1.5, 0.0), 32.0]],
	"sit": [[Vector3(3.0, 1.9, 5.8), Vector3(1.5, 0.9, 0.2), 32.0], [Vector3(2.7, 1.6, 4.9), Vector3(1.5, 0.95, 0.2), 30.0]],
	"drop": [[Vector3(1.6, 2.2, 6.4), Vector3(0, 2.4, 0), 38.0], [Vector3(0.9, 1.9, 4.6), Vector3(0, 1.35, 0), 32.0]],
	"count": [[Vector3(1.0, 2.0, 5.2), Vector3(0, 1.6, 0), 32.0], [Vector3(0.6, 1.8, 4.2), Vector3(0, 1.7, 0), 32.0]],
	"take": [[Vector3(1.2, 1.9, 5.4), Vector3(0, 1.5, 0), 32.0], [Vector3(1.6, 2.4, 6.4), Vector3(0, 2.2, 0), 34.0]]}

## Who must be whole in the picture meanwhile, see FilmBody. "face" is a close-up, "lands" comes from above.
const SUBJECTS := {"can": ["can", ""], "crackle": ["can", ""], "piece": ["prize", ""], "sneak": ["thief", ""], "jump": ["thief", "lands"], "flee": ["thief", ""],
	"rumble": ["thief", ""], "peek": ["thief", ""], "back": ["thief", "face"], "land": ["thief", "lands"], "snip": ["thief", ""], "sit": ["thief", ""], "drop": ["prize", ""], "take": ["prize", ""], "count": ["prize", ""]}

## Where that thing comes to rest, or was before it left: only these axes count.
const REST := {"can": Vector3(INF, PHONE.y, INF), "crackle": Vector3(INF, PHONE.y, INF), "drop": Vector3(INF, 1.7, INF), "peek": Vector3(2.4, INF, 0.4)}

var _page := ""
var _world_id := ""
var _count := 0                ## pieces, this one included
var _watching: Array           ## the toys; they leave the picture after the first shot
var _party := Vector3(0.8, 0, 6.5)      ## where the toys stand, seen from the stage
var _phone: Node3D
var _flees := false
var _talk := 0.0               ## how much the can wobbles
var _rival := RivalLook.toy()  ## made before the film, so nothing stutters in it
var _came := false             ## he is on stage
var _piece: Node3D
var _under: Node3D             ## the small table the piece lies on
var _shade: Node3D
var _film: Cinema
var _time := 0.0

## `spot`: the middle of the stage. `party`: the toys that watch. `count`: pieces with this one.
func _init(page: String, world_id: String, spot: Vector3, party: Array, count := 0) -> void:
	_page = page
	_world_id = world_id
	_count = count
	_watching = party
	position = spot
	rotation.y = GameCamera.YAW
	if party:
		var middle := Vector3.ZERO
		for toy: Node3D in party:
			middle += toy.global_position / party.size()
		_party = (middle - spot).rotated(Vector3.UP, -GameCamera.YAW)

func _ready() -> void:
	_rival.visible = false
	add_child(_rival)
	_phone = StoryProps.phone(self)
	_phone.position = PHONE + Vector3.UP * 14.0
	_phone.rotation.y = 0.35
	if _page.begins_with("before_"):
		_under = StoryProps.pedestal(self, Color(GameData.world(_world_id).accent))
		_piece = Node3D.new()
		_piece.position.y = 1.72
		_under.add_child(_piece)
		StoryProps.piece_of(_piece, _world_id).scale = Vector3.ONE * 0.62
	elif _page.begins_with("after_"):
		_piece = Node3D.new()
		_piece.position.y = 15.0
		add_child(_piece)
		StoryProps.piece_of(_piece, _world_id)

## Shows it, and goes away afterwards. Await `done` of what you get.
func play(on: Node, how: String) -> Cinema:
	var shots := _shots(how)
	_film = Cinema.play(on, shots)
	_film.done.connect(func(_skipped):
		_show_party(true)
		queue_free())
	return _film

func _shots(how: String) -> Array:
	var out := []
	if _page.begins_with("after_"):
		var words := tr("Piece %d of %d") % [_count, Story.key_worlds().size()] if Story.of(_world_id).key else tr("A piece of... something")
		out.append(_shot("drop", "", "").merged({"time": 2.5, "card": [Story.of(_world_id).piece, words]}, true))
	for line in Story.lines(_page, how):
		out.append(_shot(line[2].trim_prefix("*"), line[0], line[1]))
	if _page.begins_with("after_") and how == "full" and Story.of(_world_id).key and _count > 0:
		var said: Array = Story.data().count[mini(_count, Story.data().count.size() - 1)]
		out.append(_shot(said[2], said[0], said[1]))
	if out.size() > 1:
		out[1]["do"] = _then_hide(out[1]["do"])
	# The first picture comes from behind the party, so everybody knows where they are.
	if not _page.begins_with("after_"):
		var out_from := _party.normalized() * 3.4 + Vector3.UP * 3.5
		out[0]["from"] = _view([_party + out_from, Vector3(0, 1.0, 0), 42.0])
		out[0].time += 0.7
	return out

func _then_hide(act: Callable) -> Callable:
	return func():
		_show_party(false)
		act.call()

func _shot(act: String, who: String, text: String) -> Dictionary:
	var view: Array = VIEWS[act]
	var out := {"time": Story.seconds(text), "from": _view(view[0]), "to": _view(view[1]), "do": Callable(self, "_act_" + act)}
	if text != "":
		out.say = [Story.name_of(who, _world_id), text]
	if SUBJECTS.has(act):
		out.keep = FilmBody.new(Callable(self, "_" + SUBJECTS[act][0]), SUBJECTS[act][1] == "face")
		out.keep.arrives = SUBJECTS[act][1] == "lands"
		if REST.has(act):      # nobody waits for the camera to find it
			out.keep.shift = _way_to_rest.bind(act)
	if who == Story.RIVAL and not Story.seen(Story.MET):
		Profile.saw_scene(Story.MET)
		out.card = Story.data().cards.snatchet
		out.time += 0.6
	return out

func _view(view: Array) -> Array: return [to_world(view[0]), to_world(view[1]), view[2]]

func to_world(at: Vector3) -> Vector3: return position + at.rotated(Vector3.UP, GameCamera.YAW)

func _can() -> Array: return [_phone]
func _prize() -> Array: return [_piece] if is_instance_valid(_piece) and _shade == null else []
func _thief() -> Array: return [_rival] if _came and not (_flees and _rival.position.x > 6.0) else []      # further out he is running away

func _way_to_rest(act: String) -> Vector3:
	var who: Array = call("_" + SUBJECTS[act][0])
	if who.is_empty():
		return Vector3.ZERO
	var way := Vector3.ZERO
	for axis in 3:
		if is_finite(REST[act][axis]):
			way[axis] = REST[act][axis] - who[0].position[axis]
	return way.rotated(Vector3.UP, GameCamera.YAW)

## Close by the camera, somebody's head would be all there is to see.
func _show_party(on: bool) -> void:
	for toy in _watching:
		if is_instance_valid(toy):
			toy.visible = on

func _exit_tree() -> void: _show_party(true)

func _process(delta: float) -> void:
	_time += delta / Engine.time_scale
	_talk = move_toward(_talk, 0.0, delta * 0.5)
	_phone.rotation.z = sin(_time * 1.1) * 0.05 + sin(_time * 21.0) * 0.05 * _talk
	_phone.rotation.x = sin(_time * 0.8) * 0.05 + 0.08
	if is_instance_valid(_piece):
		_piece.rotation.y = _time * 1.3

# --- What happens ----------------------------------------------------------------------------------------

func _tween() -> Tween: return create_tween().set_parallel()

## The can comes down on its string the first time; after that it only wobbles while Tic speaks.
func _act_can() -> void:
	_talk = 1.0
	if _phone.position.y > PHONE.y + 1.0:
		_tween().tween_property(_phone, "position:y", PHONE.y, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _act_crackle() -> void:
	_talk = 2.2
	_tween().tween_property(_phone, "position:y", PHONE.y + 16.0, 0.7).set_delay(1.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

func _act_piece() -> void:
	if _piece:
		Fx.sparkle(get_parent(), _piece.global_position, StoryProps.BRASS)

func _act_drop() -> void:
	_piece.position.y = 9.0
	var tw := create_tween()
	tw.tween_property(_piece, "position:y", 0.75, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Fx.dust(get_parent(), global_position, UiKit.CREAM, 12, 0.4)
		Sound.play("item_rare"))
	tw.tween_property(_piece, "position:y", 1.7, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _act_take() -> void:
	_act_can()
	Fx.star(get_parent(), _piece.global_position, 2.2, StoryProps.BRASS)
	_tween().tween_property(_piece, "position:y", 3.0, 2.2).set_trans(Tween.TRANS_SINE)

## The light goes, and somebody counts along. He is one further every time.
func _act_count() -> void:
	_rival.visible = false      # gone at the first tick
	_phone.visible = false
	Sound.play("gate_close")
	var tw := create_tween()
	for dark: float in [0.75, 0.3, 0.86]:
		tw.tween_property(_film, "dim", dark, 0.12)
	tw.tween_interval(1.5)
	tw.tween_property(_film, "dim", 0.0, 0.5)
	var home := _piece.position
	for i in 6:
		tw.parallel().tween_property(_piece, "position:x", home.x + 0.05 * (1 if i % 2 else -1), 0.07).set_delay(i * 0.07)

func _get_rival(at: Vector3, face: Vector3) -> CharacterVisual:
	_came = true
	_flees = false
	_rival.visible = true
	_rival.position = at
	_look(face)
	return _rival

func _look(way: Vector3, time := 0.0) -> void:
	var yaw := atan2(way.x, way.z)
	if time <= 0.0:
		_rival.rotation.y = yaw
	else:
		_tween().tween_property(_rival, "rotation:y", _rival.rotation.y + angle_difference(_rival.rotation.y, yaw), time)

func _walk(to: Vector3, time: float, animation: String, waddle := 0.5) -> void:
	_look(to - _rival.position, 0.15)
	_rival.loop(animation)
	_rival.waddle = waddle
	var tw := create_tween()
	tw.tween_property(_rival, "position", to, time)
	tw.tween_callback(func():
		_rival.waddle = 0.0
		_rival.loop("Idle"))

## On tiptoe, from the right, toward what isn't his.
func _act_sneak() -> void:
	_get_rival(Vector3(5.4, 0, 0.9), Vector3.LEFT)
	_walk(Vector3(1.45, 0, 0.25), 2.0, "Walking_D_Skeletons", 0.7)

func _act_jump() -> void:
	_get_rival(Vector3(1.5, 8.0, 0.0), Vector3(0.45, 0, 1))
	_rival.loop("Jump_Idle")
	var tw := create_tween()
	tw.tween_property(_rival, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_rival.squash(1.5)
		_rival.loop("Idle")
		_rival.once("Taunt", 1.5)
		Fx.dust(get_parent(), _rival.global_position, UiKit.CREAM, 12, 0.4))

## Off he runs, and something enormous takes the piece away.
func _act_flee() -> void:
	_take_away()
	if not _came:
		_get_rival(Vector3(1.5, 0, 0.2), Vector3.RIGHT)
	_rival.once("Hit_B", 0.4)
	_rival.squash(-1.0)
	await get_tree().create_timer(0.55, true, false, true).timeout
	if is_instance_valid(_rival) and is_inside_tree():
		_flees = true
		_walk(Vector3(10.5, 0, -1.8), 1.5, "Running_A", 1.0)
		Fx.dust(get_parent(), _rival.global_position, UiKit.CREAM, 10, 0.35)

func _act_rumble() -> void:
	_take_away()
	for i in 5:
		var at := to_world(Vector3(randf_range(-4, 4), 0, randf_range(-2, 2)))
		get_tree().create_timer(i * 0.3, true, false, true).timeout.connect(func(): if is_inside_tree(): Fx.dust(get_parent(), at, UiKit.CREAM, 8, 0.4))
	if _came:
		_look(Vector3(-0.8, 0, -1), 0.2)
		_rival.once("Hit_B", 0.6)

func _take_away() -> void:
	if _shade or _under == null:
		return
	Sound.play("room_start")
	_shade = StoryProps.shade(self, 0.2)
	_tween().tween_property(_shade, "scale", Vector3(5.4, 1, 5.4), 2.4).set_trans(Tween.TRANS_SINE)
	var tw := create_tween()
	for i in 6:
		tw.tween_property(_under, "position:x", 0.07 * (1 if i % 2 else -1), 0.07)
	tw.tween_property(_under, "position:y", -2.6, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

func _act_peek() -> void:
	if not _came:
		_get_rival(Vector3(6.4, 0, 0.6), Vector3.LEFT)
		_walk(Vector3(2.4, 0, 0.4), 1.2, "Walking_A", 0.8)
	_turn_later(Vector3(-0.1, 0, 1))

func _turn_later(way: Vector3) -> void:
	await get_tree().create_timer(1.25, true, false, true).timeout
	if is_instance_valid(_rival) and is_inside_tree():
		_look(way, 0.25)

## Turns round to go, and there is the hole where a key should be.
func _act_back() -> void:
	if not _came:
		_get_rival(Vector3(2.4, 0, 0.4), Vector3(0, 0, 1))
	_rival.loop("Idle")
	await get_tree().create_timer(1.1, true, false, true).timeout
	if is_instance_valid(_rival) and is_inside_tree():
		_look(Vector3(0.25, 0, -1), 0.35)

func _act_land() -> void:
	_act_jump()

func _act_snip() -> void:
	if not _came:
		_get_rival(Vector3(1.5, 0, 0), Vector3(0.45, 0, 1))
	_rival.once("Cheer", 1.4)
	_rival.get_meta("look").snip(6)

func _act_sit() -> void:
	if _came:
		return
	_get_rival(Vector3(1.5, 0, 0.2), Vector3(0.4, 0, 1))
	_rival.loop("Sit_Floor_Idle")
	FoeLook.dizzy(_rival, 3.0, 2.1)
