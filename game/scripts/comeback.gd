class_name Comeback
extends RefCounted
## Host only: who may re-enter a running mission, and how they were doing when they left. A player is
## known by the token of their save. Tokens stay in here; nothing ever sends them to anybody.

const KEPT := ["hp", "down", "revived", "bleed", "shield", "own", "cans", "ult", "ult_rest", "ready_at", "next_item", "item_ready", "oil", "overwind_until", "candy_until", "perk"]

const LOADS := 10000       ## ms

var _tokens := {}          ## peer id -> token
var _roster := {}          ## tokens of everybody who started this mission
var _away := {}            ## token -> what is kept of somebody who left
var _back := {}            ## peer id -> the same, until the world has given it back
var _loading := {}         ## peer id -> since when (ms), from the welcome until their world is there
var _missed := {}          ## tokens of those who were away when the mission ended

static func token_of(loadout: Dictionary) -> String:
	var token: Variant = loadout.get("token")
	return token if token is String and token.length() == 32 and token.is_valid_hex_number() else ""

func note(id: int, token: String) -> void: _tokens[id] = token

func forget(id: int) -> void:
	_tokens.erase(id)
	_loading.erase(id)
	_back.erase(id)

## Who is connected with this token, or 0.
func peer_with(token: String) -> int:
	for id in _tokens:
		if token != "" and _tokens[id] == token:
			return id
	return 0

func is_loading(id: int) -> bool: return _loading.has(id)

## Busy loading, and not for suspiciously long yet.
func just_came(id: int) -> bool: return Time.get_ticks_msec() - _loading.get(id, -LOADS) < LOADS

func loaded(id: int) -> void: _loading.erase(id)

func began() -> void:
	clear()
	for id in _tokens:
		if _tokens[id] != "":
			_roster[_tokens[id]] = true

func clear() -> void:
	for all in [_roster, _away, _back, _loading, _missed]:
		all.clear()

## Came in later, for a bot.
func joined(token: String) -> void:
	if token != "":
		_roster[token] = true

## Was this one here when the mission began, and is not here now?
func may_return(token: String) -> bool: return token != "" and _roster.has(token) and _away.has(token)

## Somebody is gone. Their build, name and place in the party are locked in for the mission.
func left(id: int, info: Dictionary) -> void:
	var token: String = _tokens.get(id, "")
	if _roster.has(token):
		_away[token] = _back.get(id, {})      # gone again before the world was there
		_away[token].merge({"name": info.name, "slot": info.slot, "loadout": info.loadout, "real": info.get("real", {})}, true)

## Places in the party that wait for somebody who left. There are always enough: a newcomer needs a bot's place.
func places() -> Array: return _away.values().map(func(one): return one.slot)

## The world adds how they were doing.
func keep(id: int, sheet: Dictionary, counts: Dictionary, rested: bool) -> void:
	var token: String = _tokens.get(id, "")
	if not _away.has(token):
		return
	var one: Dictionary = _away[token]
	for key in KEPT:
		one[key] = sheet[key]
	one.counts = counts
	one.rested = rested

## Lets somebody in again: what they were when they left.
func welcome(id: int, token: String) -> Dictionary:
	var one: Dictionary = _away[token]
	_away.erase(token)
	_back[id] = one
	_loading[id] = Time.get_ticks_msec()
	return {"name": one.name, "slot": one.slot, "ready": false, "loadout": one.loadout}.merged({"real": one.real} if one.real else {})

## Gives a new sheet back what its player had: no free health, no fresh revives. Only the checkpoint
## helps those who were away, too, because it helped everybody.
func restore(id: int, world: Node) -> void:
	var one: Dictionary = _back.get(id, {})
	if not one.has("hp"):
		return
	_back.erase(id)
	var s: Dictionary = world.sheets[id]
	for key in KEPT:
		s[key] = one[key]
	if world.mission.state.rested and not one.rested and not (one.down and Hardcore.on()):
		s.merge({"hp": s.stats.max_hp, "down": false, "revived": 0, "bleed": 0.0, "own": s.own_max}, true)
	s.hp = minf(s.hp, s.stats.max_hp)
	s.own_at = world.now()
	s.safe_until = world.now() + 2.0
	world.tally.put(id, one.counts)

func ended() -> void:
	for token in _away:
		_missed[token] = true

## Whether this one was away when it ended and has not heard yet.
func missed_end(id: int) -> bool: return _missed.erase(_tokens.get(id, ""))
