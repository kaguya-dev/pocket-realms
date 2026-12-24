class_name MapParty
extends Node3D
## The party on the map: the host's toy in front, friends in its footsteps, pets behind their toys.
## The toys are the ones from the workbench, only borrowed. Where they go is up to WorldMap.

signal arrived

const SIZE := 0.5              ## of a toy, compared to the workbench
const PACE := 6.5              ## metres per second
const LONGEST := 1.9           ## seconds, however far it is
const BEHIND := 0.85           ## metres between two walkers
const PLACES := [Vector3(0, 0, 0.05), Vector3(-0.78, 0, -0.12), Vector3(0.78, 0, -0.12), Vector3(-1.42, 0, 0.12), Vector3(1.42, 0, 0.12), Vector3(0.4, 0, 0.62)]
const PET_BACK := Vector3(0.36, 0, -0.42)

var stage: LobbyStage
var _walkers := {}             ## slot -> Node3D
var _pets := {}                ## slot -> Pet
var _order: Array = []         ## slots, the host first
var _way := PackedVector3Array()
var _along := 0.0              ## metres walked on it
var _long := 0.0
var _pace := PACE
var _trail: Array[Vector3] = []      ## where the first one was, newest first, a point every TRAIL metres
var _home := Vector3.ZERO

const TRAIL := 0.12

# --- Borrowing the toys ----------------------------------------------------------------------------

## Takes everybody who stands on the bench. Safe to call again whenever something changed.
func gather() -> void:
	var host: int = Net.players[1].slot if Net.players.has(1) else 0
	_order = range(Net.MAX_PLAYERS).filter(func(s): return stage.toy(s) != null)
	_order.sort_custom(func(a, b): return [int(a != host), a] < [int(b != host), b])
	for slot: int in _walkers.keys():
		if not slot in _order:
			_walkers[slot].queue_free()
			_walkers.erase(slot)
	for slot: int in _pets.keys():
		if not is_instance_valid(_pets[slot]) or _pets[slot] != stage.pet(slot):
			_pets.erase(slot)
	for slot: int in _order:
		if not _walkers.has(slot):
			_walkers[slot] = Node3D.new()
			_walkers[slot].scale = Vector3.ONE * SIZE
			add_child(_walkers[slot])
			_walkers[slot].position = _place(_order.find(slot))
		var toy := stage.toy(slot)
		if toy.get_parent() != _walkers[slot]:
			toy.reparent(_walkers[slot], false)
			toy.position = Vector3.ZERO
			toy.rotation = Vector3.ZERO
			toy.scale = Vector3.ONE
		var pet := stage.pet(slot)
		if pet and pet.get_parent() != self:
			pet.reparent(self, false)
			pet.scale = Vector3.ONE * SIZE
			pet.position = _walkers[slot].position + PET_BACK
			_pets[slot] = pet

## Everybody goes back to their stand.
func give_back() -> void:
	_way = PackedVector3Array()
	for slot: int in _walkers:
		var toy := stage.toy(slot)
		if toy and toy.get_parent() == _walkers[slot]:
			toy.waddle = 0.0
			toy.loop("Idle")
			stage.take_back(slot)
		_walkers[slot].queue_free()
	_walkers.clear()
	_pets.clear()

func toy_at(slot: int) -> Node3D: return _walkers.get(slot)

# --- Walking -----------------------------------------------------------------------------------------

func stand_at(spot: Vector3) -> void:
	_home = spot
	_way = PackedVector3Array()
	_trail.clear()
	for i in _order.size():
		_walkers[_order[i]].position = _place(i)
		_walkers[_order[i]].rotation.y = 0.0
		if _pets.has(_order[i]):
			_pets[_order[i]].position = _place(i) + PET_BACK

func _place(index: int) -> Vector3: return _home + PLACES[mini(index, PLACES.size() - 1)]

## Where the first one is.
func front() -> Vector3:
	return _walkers[_order[0]].position if _order and _walkers.has(_order[0]) else _home

func is_walking() -> bool: return not _way.is_empty()

## Which way it goes, for the camera.
func heading() -> Vector3:
	if not is_walking():
		return Vector3.ZERO
	return _point(minf(_along + 1.5, _long)) - _point(_along)

func walk(way: PackedVector3Array) -> void:
	if way.size() < 2:
		return
	_way = way
	_along = 0.0
	_long = MapRoads.length(way)
	_pace = maxf(PACE, _long / LONGEST)
	_home = way[-1]
	if _trail.is_empty():
		_trail.append(way[0])

## What is left of the walk.
func rest() -> PackedVector3Array:
	var out := PackedVector3Array([front()])
	var sum := 0.0
	for i in range(1, _way.size()):
		sum += _way[i - 1].distance_to(_way[i])
		if sum > _along:
			out.append(_way[i])
	return out

## The way back to a place this walk came through, or [].
func back_to(spot: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([front()])
	var been := PackedVector3Array()
	var sum := 0.0
	for i in _way.size():
		if i > 0:
			sum += _way[i - 1].distance_to(_way[i])
		if sum > _along:
			break
		been.append(_way[i])
	for i in range(been.size() - 1, -1, -1):
		out.append(been[i])
		if been[i].is_equal_approx(spot):
			return out
	return PackedVector3Array()

func _point(along: float) -> Vector3:
	var left := along
	for i in _way.size() - 1:
		var step := _way[i].distance_to(_way[i + 1])
		if left <= step:
			return _way[i].lerp(_way[i + 1], left / maxf(step, 0.001))
		left -= step
	return _way[-1]

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var walking := is_walking()
	if walking:
		_along += _pace * delta
		var at := _point(_along)
		while _trail[0].distance_to(at) > TRAIL:
			_trail.push_front(_trail[0].move_toward(at, TRAIL))
		if _trail.size() > 60:
			_trail.resize(60)
		if _along >= _long:
			_way = PackedVector3Array()
	for i in _order.size():
		var slot: int = _order[i]
		var goal := _place(i)
		if is_walking():
			goal = _point(_along) if i == 0 else _trail[mini(int(i * BEHIND / TRAIL), _trail.size() - 1)]
		_move(slot, goal, delta, i == 0 and is_walking())
	if walking and not is_walking():
		_hop.call_deferred()
		arrived.emit()

func _move(slot: int, goal: Vector3, delta: float, exact: bool) -> void:
	var walker: Node3D = _walkers[slot]
	var before := walker.position
	walker.position = goal if exact else before.move_toward(goal, maxf(_pace * 1.15, 4.0) * delta)
	var step := walker.position - before
	var toy := stage.toy(slot)
	var runs := step.length() > 0.6 * delta
	var turn := atan2(step.x, step.z) if runs else 0.0
	walker.rotation.y = lerp_angle(walker.rotation.y, turn, 1.0 - exp(-14.0 * delta))
	if toy:
		toy.waddle = 1.0 if runs else 0.0
		toy.loop("Running_A" if runs else "Idle", clampf(_pace / 6.0, 1.0, 1.8) if runs else 1.0)
	if _pets.has(slot) and is_instance_valid(_pets[slot]):
		var pet: Pet = _pets[slot]
		var spot := walker.position + Basis(Vector3.UP, walker.rotation.y) * PET_BACK
		var gap := spot - pet.position
		pet.position += gap * (1.0 - exp(-7.0 * delta))
		pet.look.pace = gap.length() * 7.0
		pet.rotation.y = lerp_angle(pet.rotation.y, atan2(gap.x, gap.z) if gap.length() > 0.12 else 0.0, 1.0 - exp(-10.0 * delta))

## They are there: a hop, one after the other.
func _hop() -> void:
	for i in _order.size():
		get_tree().create_timer(0.07 * i).timeout.connect(_hop_one.bind(_order[i]))

func _hop_one(slot: int) -> void:
	if is_walking() or not _walkers.has(slot) or stage.toy(slot) == null or stage.toy(slot).emote:
		return
	stage.toy(slot).once("Jump_Full_Short", 0.5)
	stage.toy(slot).squash(-0.9)
	if _pets.has(slot) and is_instance_valid(_pets[slot]):
		_pets[slot].hop()
