class_name LobbyLife
extends Pokes
## Small life on the workbench: toys glance at each other and take part when one of them shows an emote,
## and a few things do something when you press them. Only looks, only on this PC, and nearly silent.

const FLIPS := {"dance": 0.5, "cheer": 0.45, "wave": 0.4}     ## chance that a friend hops along

var _stage: LobbyStage
var _next := 5.0

func _init(stage: LobbyStage) -> void:
	_stage = stage

func _ready() -> void:
	cam = _stage.cam
	Net.emoted.connect(_on_emoted)
	_stage.came.connect(_on_came)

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
