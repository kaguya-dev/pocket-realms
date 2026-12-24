class_name CloseCall
extends RefCounted
## Host only: rolling away in the last moment. It gives a short bonus to damage and clears the row of rolls
## (see Player.roll_row). Two ways to earn it: a blow meets you while you roll, or a warning you stood on is full
## just after you rolled off it. One roll earns it once, and so does one danger.

const WINDOW := 0.25      ## seconds between the start of the roll and the blow
const BONUS := 0.2
const LASTS := 2.0
const AGAIN := 1.2        ## the same thing, still touching you after this long, is one danger
const LATEST := 0.2       ## a guest's roll is judged by what they saw, but not later than this

static var pretend_late := {}      ## tests only: player id -> seconds there and back

var world: Node
var _rolls := {}          ## player id -> {at, marks, used}
var _touched := {}        ## [player id, where from] -> when

## How much later than the host a player sees and tells everything, there and back.
func late(id: int) -> float:
	if pretend_late.has(id):
		return minf(pretend_late[id], LATEST)
	var peer := world.multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if id == 1 or peer == null or not id in world.multiplayer.get_peers():
		return 0.0
	var link := peer.get_peer(id)
	return clampf(link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) / 1000.0, 0.0, LATEST) if link else 0.0

## A roll starts at `from`.
func rolled(id: int, from: Vector3) -> void:
	var behind := late(id)
	var marks := []
	for mark: FoeMark in world.get_tree().get_nodes_in_group("foe_marks"):
		if mark.left() > 0.0 and mark.left() + behind <= WINDOW and world.is_ancestor_of(mark) and Diary.covers(mark, from):
			marks.append(mark)
	_rolls[id] = {"at": world.now() - behind, "marks": marks, "used": false}

## Something would have hurt this player, who is rolling.
func met(id: int, from: Vector3) -> void:
	var key := [id, from.snapped(Vector3.ONE * 0.5) if from.is_finite() else from]
	var known: bool = world.now() - _touched.get(key, -INF) < AGAIN
	touched(id, from)
	if _rolls.has(id) and not known and world.now() - _rolls[id].at <= WINDOW:
		_earn(id)

func touched(id: int, from: Vector3) -> void:
	if _touched.size() > 60:
		_touched = _touched.duplicate()
		for old in _touched.keys():
			if world.now() - _touched[old] > AGAIN:
				_touched.erase(old)
	_touched[[id, from.snapped(Vector3.ONE * 0.5) if from.is_finite() else from]] = world.now()

func tick() -> void:
	for id: int in _rolls:
		var roll: Dictionary = _rolls[id]
		for i in range(roll.marks.size() - 1, -1, -1):
			var mark: Variant = roll.marks[i]
			if not is_instance_valid(mark):
				roll.marks.remove_at(i)
			elif mark.is_full():
				roll.marks.remove_at(i)
				if world.sheets.has(id) and world.sheets[id].get("hit_at", -INF) < roll.at:
					_earn(id)
			elif mark.left() <= 0.0:      # called off
				roll.marks.remove_at(i)

func _earn(id: int) -> void:
	var s: Dictionary = world.sheets.get(id, {})
	if s.is_empty() or s.down or _rolls[id].used:
		return
	_rolls[id].used = true
	s.perk.close_call = world.now() + LASTS      # again only makes it last, it never adds up
	world.tally.add(id, "close_calls")
	Net.world_event.rpc("close_call", [id])

func dealt(id: int) -> float: return BONUS if world.now() < world.sheets[id].perk.get("close_call", 0.0) else 0.0
