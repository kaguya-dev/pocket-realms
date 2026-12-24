class_name LobbyLife
extends Node
## Small life on the workbench: toys glance at each other and take part when one of them shows an emote,
## and a few things do something when you press them. Only looks, only on this PC, and nearly silent.

const PRESS := 12.0              ## pixels the pointer may move and still mean a press
const FINGER := 30.0             ## a thing is at least this big for a finger
const QUIET := 0.45              ## seconds between two sounds
const FLIPS := {"dance": 0.5, "cheer": 0.45, "wave": 0.4}     ## chance that a friend hops along

var _stage: LobbyStage
var _things: Array = []          ## [{node, high: middle above the node, radius, act}]
var _next := 5.0
var _down := Vector2.INF
var _last_sound := -9.0
var _moving := {}                # node -> Tween

func _init(stage: LobbyStage) -> void:
	_stage = stage

func _ready() -> void:
	Net.emoted.connect(_on_emoted)
	_stage.came.connect(_on_came)

## Something that can be pressed. `act` gets the node.
func add(node: Node3D, high: float, radius: float, act: Callable) -> void:
	_things.append({"node": node, "high": high, "radius": radius, "act": act})

func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(6.0, 12.0)
		_glance()

# --- Toys and each other --------------------------------------------------------------------------

func _others(than: int) -> Array: return range(Net.MAX_PLAYERS).filter(func(s): return s != than and _stage.toy(s) != null)

## `who` looks at something for a while.
func _look(who: int, at: Node3D, seconds: float, feeling := "") -> void:
	var toy := _stage.toy(who)
	if toy == null or toy.life == null:
		return
	toy.life.interest = at
	toy.life.interest_left = seconds
	if feeling != "":
		toy.life.feel(feeling, seconds)

## Two friends look at each other; somebody alone looks at their pet.
func _glance() -> void:
	var all := _others(-1)
	if all.is_empty():
		return
	var who: int = all.pick_random()
	var friends := _others(who)
	if friends.is_empty() or randf() < 0.25:
		if _stage.pet(who):
			_look(who, _stage.pet(who), 2.4, "happy")
			_stage.pet(who).hop()
		return
	friends.sort_custom(func(a, b): return absi(a - who) < absi(b - who))
	var friend: int = friends[0] if randf() < 0.7 else friends.pick_random()
	_look(who, _stage.toy(friend), 2.8, "curious")
	await get_tree().create_timer(0.6).timeout
	_look(friend, _stage.toy(who), 2.2, "joy" if randf() < 0.5 else "happy")

func _on_emoted(id: int, which: int) -> void:
	if not Net.players.has(id):
		return
	var slot: int = Net.players[id].slot
	var emote: String = Emotes.ids()[which]
	for other: int in _others(slot):
		_look(other, _stage.toy(slot), 3.2, {"cry": "worried", "angry": "surprised", "sleep": "sleepy", "laugh": "joy", "dance": "joy", "cheer": "joy"}.get(emote, "happy"))
		if randf() < FLIPS.get(emote, 0.0) and _stage.toy(other).emote == null:
			get_tree().create_timer(randf_range(0.5, 1.1)).timeout.connect(_stage.hop.bind(other))

## Everybody turns to somebody new.
func _on_came(slot: int) -> void:
	for other: int in _others(slot):
		_look(other, _stage.toy(slot), 2.6, "surprised" if randf() < 0.3 else "happy")

# --- Pressing things ------------------------------------------------------------------------------

## The things on the bench, and whoever stands there now.
func _all() -> Array:
	var out := _things.duplicate()
	for slot: int in _others(-1):
		out.append({"node": _stage.toy(slot), "high": 1.0, "radius": 0.62, "act": _poke.bind(slot)})
		if _stage.pet(slot):
			out.append({"node": _stage.pet(slot), "high": 0.35, "radius": 0.42, "act": _tickle.bind(slot)})
	return out

## What lies under a point of the screen, the nearest first, or {}.
func at(point: Vector2) -> Dictionary:
	var best := {}
	var nearest := INF
	var cam := _stage.cam
	for thing in _all():
		var node: Node3D = thing.node
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var middle: Vector3 = node.global_position + Vector3.UP * thing.high
		if cam.is_position_behind(middle):
			continue
		var on := cam.unproject_position(middle)
		var wide := on.distance_to(cam.unproject_position(middle + cam.global_basis.x * thing.radius))
		var far := cam.global_position.distance_to(middle)
		if on.distance_to(point) < (maxf(wide, FINGER) if InputMode.is_touch() else wide) and far < nearest:
			nearest = far
			best = thing
	return best

## Hears what no button wanted. Returns whether something was pressed.
func hear(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if event.pressed:
		_down = event.position
		return false
	var short: bool = _down.distance_to(event.position) < PRESS
	_down = Vector2.INF
	var thing := at(event.position) if short else {}
	if thing.is_empty():
		return false
	thing.act.call(thing.node)
	return true

func _click(sound := "ui_click", volume := 0.4) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_sound > QUIET:
		_last_sound = now
		Sound.play(sound, null, volume)

func _poke(toy: CharacterVisual, slot: int) -> void:
	if toy.emote:
		return
	_stage.hop(slot)
	toy.life.feel("joy", 1.6)
	_click()

func _tickle(pet: Pet, slot: int) -> void:
	pet.tickle()
	_look(slot, pet, 2.2, "happy")
	_click()

## One movement at a time for each thing, so it always ends where it began.
func _move(node: Node3D) -> Tween:
	if _moving.has(node) and _moving[node].is_running():
		return null
	_click()
	_moving[node] = node.create_tween()
	return _moving[node]

func spin(node: Node3D) -> void:
	var tw := _move(node)
	if tw:
		tw.tween_property(node, "rotation:y", node.rotation.y + TAU, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func rattle(node: Node3D) -> void:
	var tw := _move(node)
	if tw:
		for by: float in [0.09, -0.07, 0.045, -0.02, 0.0]:
			tw.tween_property(node, "rotation:z", by, 0.09).set_trans(Tween.TRANS_SINE)

## Tossed like a coin.
func flip(node: Node3D) -> void:
	var tw := _move(node)
	if tw:
		var low := node.position.y
		tw.tween_property(node, "position:y", low + 1.1, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(node, "rotation:x", TAU, 0.52)
		tw.tween_property(node, "position:y", low, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): node.rotation.x = 0.0)

func bounce(node: Node3D) -> void:
	var tw := _move(node)
	if tw:
		tw.tween_property(node, "scale", Vector3(1.12, 0.82, 1.12), 0.1)
		tw.tween_property(node, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
