class_name Charge
extends RefCounted
## Holding the attack button. One answer for every weapon, with mouse, gamepad and finger:
##   a press attacks at once, holding on winds the weapon up, letting go when it glows does its big move.
##   Hold on for longer and it goes by itself as soon as an enemy is in reach, so holding always keeps fighting.
## Weapons that shoot keep shooting while you hold, and wind up meanwhile; so does every weapon with the
## setting "attack_mode" on "tap". That takes twice as long, and only letting go does the big move.
## A bow has no first attack: it is drawn while you hold. Let go in the golden moment for a perfect shot.
## The numbers are in data/combat.json ("skills" and "draw"); the host checks them, see SkillMoves.

const NOT_YET := -1
const PLAIN := 0             ## the next blow of the combo, or an ordinary shot
const PERFECT := 1           ## a bow let go at the right moment
const SKILL := 100
const GRACE := 0.25          ## glowing for this long before it may go by itself
const EARLY := 0.2           ## held for less, letting go means nothing
const SLOW := 0.5            ## walking speed meanwhile
const ROAMER := 0.88
const SNAP := 2.0            ## seconds after a dodge in which "Snap Shot" needs no patience

var time := -1.0             ## seconds it has been winding up, or below zero
var _player: Player
var _tell: ChargeTell
var _snap_until := 0.0

func _init(player: Player) -> void:
	_player = player

# --- Rules, the same on every PC ------------------------------------------------------

static func skill(kind: String) -> Dictionary: return GameData.combat().skills[kind]

static func is_bow(kind: String) -> bool: return kind == "bow"

## Whether this toy goes on attacking while it winds up.
func keeps_on() -> bool:
	return not is_bow(_player.weapon) and (skill(_player.weapon).has("bolt") or _player.is_local and Settings.get_value("attack_mode") == "tap")

## Seconds until yours is ready.
func ready_at() -> float: return full(_player.weapon, _player.haste()) * (2.0 if keeps_on() else 1.0)

## Seconds until the big move is ready.
static func full(kind: String, haste: float) -> float: return skill(kind).charge / haste

## Seconds until a bow is fully drawn; the golden moment starts here.
static func drawn(haste: float) -> float: return GameData.combat().draw.full / haste

## How much of its damage a dart has after drawing for so long.
static func strength(held: float, haste: float) -> float:
	return lerpf(GameData.combat().draw.weakest, 1.0, clampf(held / drawn(haste), 0.0, 1.0))

## `slack`: how far a message may be off, for the host.
static func is_perfect(held: float, haste: float, slack := 0.0) -> bool:
	var from := drawn(haste)
	return held >= from - slack and held <= from + float(GameData.combat().draw.window) + slack

# --- The local player -----------------------------------------------------------------

func active() -> bool: return time >= 0.0

## How fast the toy walks while it winds up.
func slow() -> float:
	return 1.0 if not active() or keeps_on() else ROAMER if is_bow(_player.weapon) and _player.has_rule("roamer") else SLOW

## Time goes on during an attack, too.
func tick(delta: float) -> void:
	if active():
		time += delta

## One physics step. Returns what to attack with, or NOT_YET.
func step(delta: float, pressed: bool, held: bool) -> int:
	var kind := _player.weapon
	var bow := is_bow(kind)
	if not active():
		if pressed and not bow:
			return PLAIN
		if pressed or held:
			_start()
		return NOT_YET
	time += delta
	var fast := _player.haste()
	var ready := ready_at()
	if held and keeps_on():
		return PLAIN
	if held and (time < ready + GRACE or not _foe_near(skill(kind).range)):
		return NOT_YET
	if bow and time < GameData.combat().draw.least / fast:
		return NOT_YET         # a quick tap still draws a little
	var was := time
	_end()
	if was >= ready:
		return SKILL
	if bow:
		var snap := snaps()
		_snap_until = 0.0
		return PERFECT if snap or is_perfect(was, fast) else PLAIN
	_player.ask(&"submit_charge", [false])
	return PLAIN if was >= EARLY and not keeps_on() else NOT_YET

func dodged() -> void:
	if is_bow(_player.weapon) and _player.has_rule("snap_shot"):
		_snap_until = Net.world.now() + SNAP

## Whether any shot would be a perfect one right now.
func snaps() -> bool: return _snap_until > 0.0 and Net.world.now() < _snap_until

func _start() -> void:
	time = 0.0
	show(true)
	_player.ask(&"submit_charge", [true])

func _end() -> void:
	time = -1.0
	show(false)
	_player.visual.unpose()

## Rolled away, fell over, opened a menu: nothing comes of it.
func cancel() -> void:
	if active():
		_end()
		_player.ask(&"submit_charge", [false])

func _foe_near(reach: float) -> bool:
	for foe: Enemy in Net.world.enemies.values() if Net.world else []:
		if not foe.is_dead() and foe.global_position.distance_to(_player.global_position) < reach + foe.body_radius:
			return true
	return false

# --- What everybody sees --------------------------------------------------------------

func show(on: bool) -> void:
	if is_instance_valid(_tell):
		_tell.queue_free()
		_tell = null
	if on and not _player.is_down():
		if not keeps_on():
			var pose: Array = skill(_player.weapon).pose
			_player.visual.pose(pose[0], pose[1])
		_tell = ChargeTell.new(_player)
		_player.add_child(_tell)
	_player.visual.draw_bow(0.0)
