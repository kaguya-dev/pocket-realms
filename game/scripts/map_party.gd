class_name MapParty
extends Node3D
## The party on the map: everybody in one big ride, and the pets behind it.
## The toys are the ones from the workbench, only borrowed. Where they go is up to WorldMap.

signal arrived

const PACE := 7.0              ## metres per second
const LONGEST := 3.0           ## seconds, however far it is
const TAIL := 8.0              ## metres of the way behind the ride that are remembered, for the pets
const AXLE := 0.85             ## metres from its middle to where it follows the road, front and back
const PET_SIZE := 0.5
const PET_GAP := 0.62

var stage: LobbyStage
var roads: MapRoads
var world := ""                ## where it stands or goes
var ride: MapRide
var _riders: Array = []        ## slots, the host first
var _pets := {}                ## slot -> Pet
var _trip := MapRoads.Trip.new()
var _along := 0.0              ## where it is on the way
var _goal := 0.0
var _end := MapRoads.PARK      ## the angle at the end of the trip
var _park := MapRoads.PARK     ## and where it should stand, see park()
var _speed := 0.0
var _pace := PACE
var _riding := false
var _next := 3.0               ## seconds until somebody waves or looks around

# --- Borrowing the toys ----------------------------------------------------------------------------

## Takes everybody who stands on the bench. Safe to call again whenever something changed.
func gather() -> void:
	var fresh := ride == null
	if fresh:
		ride = MapRide.new(Net.party_ride())
		add_child(ride)
	elif ride.kind != Net.party_ride():
		ride.show_ride(Net.party_ride())
		Fx.dust(self, ride.global_position + Vector3.UP * 0.5, Color("fff0d2"), 14, 0.5)
	var host: int = Net.players[1].slot if Net.players.has(1) else 0
	var before := _riders
	_riders = range(Net.MAX_PLAYERS).filter(func(s): return stage.toy(s) != null)
	_riders.sort_custom(func(a, b): return [int(a != host), a] < [int(b != host), b])
	for slot in before:
		if not slot in _riders:
			ride.leave(slot)
			for friend: int in _riders:      # nobody looks after a toy that is about to be freed
				if stage.toy(friend).life:
					stage.toy(friend).life.interest = null
	for slot: int in _pets.keys():
		if not is_instance_valid(_pets[slot]) or _pets[slot] != stage.pet(slot):
			_pets.erase(slot)
	for i in _riders.size():
		var slot: int = _riders[i]
		var seat := ride.place(slot, i, fresh)
		var toy := stage.toy(slot)
		if toy.get_parent() != seat:
			toy.reparent(seat, false)
			toy.transform = Transform3D.IDENTITY
			toy.waddle = 0.0
			toy.loop("Sit_Floor_Idle")
		var pet := stage.pet(slot)
		if pet and pet.get_parent() != self:
			pet.reparent(self, false)
			pet.scale = Vector3.ONE * PET_SIZE
			pet.position = ride.position
			_pets[slot] = pet

## Everybody goes back to their stand.
func give_back() -> void:
	_riding = false
	_speed = 0.0
	for slot: int in _riders:
		var toy := stage.toy(slot)
		if toy and ride.is_ancestor_of(toy):
			toy.show_weapon(true)
			toy.loop("Idle")
			stage.take_back(slot)
	if ride:
		ride.queue_free()
		ride = null
	_pets.clear()
	_riders = []

func toy_at(slot: int) -> Node3D: return ride.rider(slot) if ride else null

func size() -> int: return _riders.size()

# --- Riding -----------------------------------------------------------------------------------------

func stand(id: String) -> void:
	world = id
	_riding = false
	_speed = 0.0
	_end = _park
	_trip = roads.parked(id, _end)
	_along = _trip.long
	_goal = _along
	_place(0.0, 0.0)
	var k := 0
	for slot: int in _pets:
		_pets[slot].position = _pet_spot(k)
		k += 1

## The lantern it stands beside. When that changes the ride rolls on a little, or back; on the way it simply
## stops there.
func park(difficulty: int) -> void:
	var angle := MapRoads.park_angle(difficulty)
	if is_equal_approx(angle, _park):
		return
	_park = angle
	if world == "":
		return
	if angle < _end - 0.0001:      # further round than the way leads so far
		roads._arc(_trip, world, _end, _end - angle, -1)
		_end = angle
	_goal = _trip.long - (angle - _end) * MapRoads.RING

func is_riding() -> bool: return _riding

func is_at(id: String) -> bool: return not _riding and world == id

func go(id: String) -> void:
	for ring in _trip.rings:      # the next round road ahead is where the way can change
		if _along > ring[1] + 0.001 and not is_same(ring, _trip.rings[-1]):
			continue
		var cut := clampf(_along, ring[0], ring[1])
		var from := maxf(_along - TAIL, 0.0)
		var all := _trip.part(from, cut)
		all.join(roads.ride(ring[2], ring[3] + ring[4] * (cut - ring[0]) / MapRoads.RING, ring[4], id, _park))
		_trip = all
		_along -= from
		break
	world = id
	_end = _park
	_goal = _trip.long
	_pace = maxf(PACE, (_goal - _along) / (LONGEST - 0.55))
	_riding = true

## Where it is now.
func middle() -> Vector3: return _trip.at(_along)
func heading() -> Vector3: return _trip.at(_along + 1.0) - _trip.at(_along) if _riding else Vector3.ZERO

func _process(delta: float) -> void:
	if ride == null:
		return
	delta = minf(delta, 0.05)
	var before := _along
	if _riding:
		_speed = move_toward(_speed, minf(_pace, sqrt(maxf(_goal - _along, 0.0) * _pace * 4.0) + 0.5), _pace * 4.0 * delta)
		_along = minf(_along + _speed * delta, _goal)
		for bump in _trip.bumps:
			if before < bump and _along >= bump:
				ride.hop(0.6)
		if _along >= _goal - 0.002:
			_riding = false
			_speed = 0.0
			_arrive()
	else:
		_along = move_toward(_along, _goal, (1.6 + 3.0 * absf(_goal - _along)) * delta)
	_place(delta, _along - before)
	_social(delta)

## Front and back follow the road, so it swings through a bend like something long.
func _place(delta: float, rolled: float) -> void:
	var b := _trip.at(_along - AXLE)
	var a := _trip.at(_along + AXLE)
	if _along + AXLE > _trip.long:      # the last piece of way isn't there: it goes on round the globe
		var ring: Array = _trip.rings[-1]
		a = roads.on_ring(ring[2], ring[3] + ring[4] * (_along + AXLE - ring[0]) / MapRoads.RING)
	var way := a - b
	if way.length_squared() > 0.0001:
		ride.transform = Transform3D(Basis.looking_at(-way.normalized(), Vector3.UP).scaled(Vector3.ONE * MapRide.SIZE), (a + b) / 2.0 + Vector3.UP * MapWay.HIGH)
	if delta <= 0.0:
		return
	var ahead := _trip.at(_along + AXLE + 1.0) - a
	var bend := signf(way.z * ahead.x - way.x * ahead.z) * way.angle_to(ahead) if _riding and ahead.length_squared() > 0.01 else 0.0
	ride.live(delta, rolled, rolled / delta, -bend * 1.6)
	_lead_pets(delta)

# --- Pets and good manners ---------------------------------------------------------------------------------

## In a row on the round road in front of the globe, clear of the ride wherever it parks.
func _pet_spot(index: int) -> Vector3:
	var angle := MapRoads.park_angle(4) - 0.95 - index * PET_GAP / MapRoads.RING
	return roads.on_ring(world, angle) + Vector3.UP * MapWay.HIGH

func _lead_pets(delta: float) -> void:
	var k := 0
	for slot: int in _riders:
		if not _pets.has(slot) or not is_instance_valid(_pets[slot]):
			continue
		var pet: Pet = _pets[slot]
		var goal := _trip.at(_along - 2.1 - k * PET_GAP) + Vector3.UP * MapWay.HIGH if _riding else _pet_spot(k)
		k += 1
		var gap := goal - pet.position
		var step := gap * (1.0 - exp(-(9.0 if _riding else 4.0) * delta))
		if not _riding:      # round the ride, not through it
			var next := (pet.position + step - ride.position) * Vector3(1, 0, 1)
			if next.length() < 1.7:
				step += next.normalized() * (1.7 - next.length()) * 0.4
		pet.position += step
		pet.look.pace = gap.length() * 7.0
		pet.rotation.y = lerp_angle(pet.rotation.y, atan2(gap.x, gap.z) if gap.length() > 0.12 else 0.0, 1.0 - exp(-10.0 * delta))

## Everybody bobs; where a boss still waits they cheer.
func _arrive() -> void:
	ride.hop()
	var boss: String = GameData.world(world).get("boss", "")
	var cheers := boss != "" and int(Profile.account.medals.get(boss, 0)) == 0
	for i in _riders.size():
		get_tree().create_timer(0.09 * i).timeout.connect(_greet.bind(_riders[i], cheers))
	arrived.emit()

func _greet(slot: int, cheers: bool) -> void:
	var toy := stage.toy(slot)
	if _riding or ride == null or toy == null or not slot in _riders:
		return
	toy.squash(-0.7)
	if cheers and toy.emote == null:
		toy.once("Cheer", 1.1)
	if _pets.has(slot) and is_instance_valid(_pets[slot]):
		_pets[slot].hop()

## Hands stay empty while sitting. Now and then somebody looks at you, at a friend, or waves.
func _social(delta: float) -> void:
	for slot: int in _riders:
		var toy := stage.toy(slot)
		if toy and toy.emote == null:
			toy.show_weapon(false)
	_next -= delta
	if _next > 0.0 or _riders.is_empty():
		return
	_next = randf_range(3.0, 6.0)
	var who: int = _riders.pick_random()
	var toy := stage.toy(who)
	if toy == null or toy.life == null:
		return
	var friends := _riders.filter(func(s): return s != who)
	if friends and randf() < 0.4:
		var friend: int = friends.pick_random()
		_look(who, stage.toy(friend))
		_look(friend, toy)
	else:
		_look(who, stage.cam)
		toy.feel("happy", 2.0)
		if randf() < 0.4 and toy.emote == null and not _riding:
			toy.show_emote("wave")

func _look(who: int, at: Node3D) -> void:
	var toy := stage.toy(who)
	if toy and toy.life:
		toy.life.interest = at
		toy.life.interest_left = 2.6
