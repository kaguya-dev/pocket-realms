class_name Emotes
extends RefCounted
## One toy showing an emote: the pose, the face and the little things that fly around it.
## No two toys are built alike, so hands get no fixed angles but places to go: on the belly, beside the
## head, on the hip, wherever those are on this toy (LookSpace). Springs carry them there.
## Only looks, on every PC by itself. Anything the toy really does ends it: see CharacterVisual.
##   Net.submit_emote.rpc_id(1, 0)  ->  everybody's EmoteWheel hears Net.emoted  ->  visual.show_emote("dance")

## id: name, seconds, face (LookLife.FACES), what flies, seconds between two of those (0: the pose says when), animation underneath
const KINDS := {
	"dance": ["Dance", 7.6, "joy", "note", 0.476, "Idle"],
	"wave": ["Wave", 3.0, "joy", "swish", 0.31, "Idle"],
	"cheer": ["Cheer", 3.6, "joy", "confetti", 0.0, "Idle"],
	"clap": ["Clap", 3.4, "joy", "spark", 0.0, "Idle"],
	"flex": ["Flex", 4.8, "proud", "star", 0.6, "Idle"],
	"laugh": ["Laugh", 3.8, "laugh", "drop", 0.34, "Idle"],
	"cry": ["Cry", 4.6, "cry", "tear", 0.11, "Idle"],
	"angry": ["Angry", 3.8, "angry", "steam", 0.20, "Idle"],
	"sleep": ["Sleep", 9.0, "asleep", "zzz", 0.85, "Sit_Floor_Idle"],
	"power": ["Full Wind", 5.4, "effort", "", 0.0, "Idle"],      # these three: see EggEmotes
	"ribbons": ["Ribbons", 4.8, "joy", "star", 0.34, "Idle"],
	"toast": ["Late Again", 7.0, "worried", "", 0.0, "Idle"]}
const WAIT := 0.6               ## seconds between two emotes of one player
const PAINTS := [Color("ff7eb0"), Color("ffc53d"), Color("2bb8ae"), Color("6fc3ff")]
const SHOULDER := Vector3(0.212, 1.107, 0.0)     ## at rest, on the left
const UPPER := 0.2415           ## the two halves of an arm
const BEAT := 0.476             ## of the dance
const SWIVELS := [0.0, 0.45, -0.45, 0.9, -0.9, 1.35, -1.35]
const FASTEST := 8.0            ## metres a second a mitt may move, whatever pushes it
const CLAPS := [0.34, 0.70, 1.06, 1.28, 1.50, 1.86, 2.22, 2.44, 2.66, 2.96]

var id := ""
var face := ""
var below := "Idle"             ## the animation the pose is added to
var lift := 0.0                 ## how high the whole toy is off the ground
var turn := Vector3.ZERO        ## and how it leans and spins
var extras: Node3D              ## things that came with it, see EggEmotes
var updraft := 0.0              ## lifts hair and cloth
var ran := 0.0                  ## seconds it was carried about

var _time := 0.0
var _long := 1.0
var _weight := 0.0
var _next := 0.18
var _count := 0
var _walked := 0.0
var _spots := {}                ## bone -> where the pose put it; afterwards the skeleton only remembers the animation
var _space: LookSpace
var _lower := 0.361 if LookParts.crafted else 0.386           ## elbow to the middle of a mitt; the doll's are shorter
var _reach := UPPER + _lower - 0.0075                          ## from the shoulder to there, arm stretched
var _set := false
var _full := 0.0                ## how long it lasts when nobody interrupts
var _delta := 0.0
var _event := -1                ## the last clap, jump or stomp that was heard of
var _body := {}                 ## what bends: name -> Bend
var _hands := {}                ## side -> Hand
var _spot := {}                 ## places found on this toy

## Where a mitt is and wants to be, on a toy at rest.
class Hand:
	var at: Vector3
	var speed := Vector3.ZERO
	var goal: Vector3
	var elbow := Vector3(0.55, -0.8, -0.25)     ## which way it points; x is away from the body
	var stick := 0.0            ## 1: moves along with the head, -1: with the belly, 0: with the chest
	var stuck := 0.0
	var swivel := 0.0           ## how far the elbow turned away from what it would bump into
	var shown := Vector3.INF    ## where it was drawn last

class Bend:
	var now := 0.0
	var speed := 0.0
	var goal := 0.0
	var fast := 15.0
	var damp := 0.55

func _init(which: String) -> void:
	id = which
	var kind: Array = KINDS[id]
	_long = kind[1]
	_full = _long
	face = kind[2]
	below = kind[5]

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(extras):
		extras.queue_free()

static func ids() -> Array: return KINDS.keys()

static func title(which: String) -> String: return KINDS[which][0]

func stop() -> void: _long = minf(_long, _time)

func ending() -> bool: return _time >= _long

## Moves the whole toy and lets things fly. Returns false once it has faded out.
func step(visual: CharacterVisual, delta: float) -> bool:
	# Somebody who keeps walking isn't dancing, whatever order the messages came in.
	_walked = _walked + delta if visual.waddle > 0.5 and not EggEmotes.runs(id) else 0.0
	if _walked > 0.25:
		stop()
	if _space == null:
		_space = visual.space()
	if not _space.ready and not ending():
		return true                 # a few frames, the first time only
	if not _set and _space.ready:
		_find_spots()
	_time += delta
	_delta = delta
	_weight = move_toward(_weight, 0.0 if ending() else 1.0, delta * (7.0 if ending() else 6.0))
	lift = 0.0
	turn = Vector3.ZERO
	updraft = 0.0
	if _set:
		if _time < _full - 0.32:
			_act(visual)
		else:
			_relax()
		_spring(minf(delta, 0.034))
	EggEmotes.move(self, visual, delta)
	updraft *= _weight
	lift = lift * _weight
	turn = (turn + Vector3(0, _now("turn"), _now("lean"))) * _weight
	_next -= delta
	if _next <= 0.0 and not ending() and KINDS[id][4] > 0.0:
		_next = KINDS[id][4]
		_throw(visual)
	return _weight > 0.0 or not ending()

func _throw(visual: CharacterVisual, many := 1) -> void:
	for i in many:
		if visual.life.seen() and randf() <= Settings.get_value("effects") + 0.25:
			_fly(visual, KINDS[id][3])
		_count += 1

## True once for every new number.
func _new(event: int) -> bool:
	if event == _event:
		return false
	_event = event
	return true

# --- Springs -----------------------------------------------------------------------------

func _now(what: String) -> float: return _body[what].now if _body.has(what) else 0.0

## Lets a part of the body swing to a new place, and a little past it unless `damp` is 1.
func _bend(what: String, goal: float, fast := 15.0, damp := 0.55) -> void:
	if not _body.has(what):
		_body[what] = Bend.new()
	var b: Bend = _body[what]
	b.goal = goal
	b.fast = fast
	b.damp = damp

func _to(side: float, goal: Vector3, elbow := Vector3(0.55, -0.8, -0.25), stick := 0.0) -> void:
	var hand: Hand = _hands[side]
	hand.goal = goal
	hand.elbow = hand.elbow.lerp(elbow, 0.25)
	hand.stick = stick

func _spring(delta: float) -> void:
	for half in 2:
		var dt := delta / 2.0
		for what: String in _body:
			var b: Bend = _body[what]
			b.speed += ((b.goal - b.now) * b.fast * b.fast - b.speed * 2.0 * b.fast * b.damp) * dt
			b.now += b.speed * dt
		for hand: Hand in _hands.values():
			hand.speed += ((hand.goal - hand.at) * 520.0 - hand.speed * 30.0) * dt
			hand.at += hand.speed * dt
			hand.stuck = lerpf(hand.stuck, hand.stick, 1.0 - exp(-14.0 * dt))

# --- Places on this toy --------------------------------------------------------------------

func _find_spots() -> void:
	_set = true
	for s: float in [-1.0, 1.0]:
		var hand := Hand.new()
		hand.at = Vector3(s * 0.56, 0.72, 0.05)
		hand.goal = hand.at
		_hands[s] = hand
		_spot[_n("hip", s)] = _beside_hip(s)
		_spot[_n("top", s)] = _highest(s)
		_spot[_n("belly", s)] = _reachable(s, 0.17, [0.72, 0.66, 0.80], false)
		_spot[_n("chest", s)] = _reachable(s, 0.145, [1.0, 0.92, 0.84, 0.76, 0.68], false)
		_spot[_n("cheek", s)] = _reachable(s, 0.27, [1.56, 1.50, 1.44, 1.38, 1.32], true)
	# Both hands as high as the lower one, or it looks like a mistake.
	var l: Vector2 = _spot[_n("top", 1.0)]
	var r: Vector2 = _spot[_n("top", -1.0)]
	var both := l if l.x < r.x else r
	if _free(1.0, both.x, both.y) and _free(-1.0, both.x, both.y):
		_spot[_n("top", 1.0)] = both
		_spot[_n("top", -1.0)] = both

## Hands on the hips, or as near as a wide skirt or coat lets the arm come without going through it.
func _beside_hip(side: float) -> Vector3:
	for gap: float in [0.0, 0.05, 0.10, 0.16]:
		for high: float in [0.74, 0.82, 0.66, 0.90]:
			for z: float in [0.06, 0.16]:
				var p := _space.beside(side, high, z) + Vector3(side * gap, 0, 0)
				if p.distance_to(SHOULDER * Vector3(side, 1, 1)) < _reach - 0.02 and _wrist_free(side, p):
					return p
	for angle: float in [-0.9, -0.6, -0.3, 0.0]:      # nowhere near: held out to the side
		if _free(side, angle, 0.3):
			return _arc(side, angle, 0.3)
	return _space.beside(side, 0.74, 0.06)

static func _n(what: String, side: float) -> String: return what + ("l" if side > 0.0 else "r")

## How high a stretched arm can go beside this head and hat: x the angle above level, y how far forward.
func _highest(side: float) -> Vector2:
	var best := Vector2(-0.7, 0.3)
	for ahead: float in [0.12, 0.40, 0.70]:
		var angle := 1.25
		while angle > best.x + 0.12:
			if _free(side, angle, ahead):
				best = Vector2(angle, ahead)
				break
			angle -= 0.06
	return best

func _free(side: float, angle: float, ahead: float) -> bool:
	var hand := _arc(side, angle, ahead, 1.0)
	var arm := _arc(side, angle, ahead, 0.72)      # it may come out of a wide shoulder, but not out of a cheek
	return minf(_space.head.at(hand), _space.body.at(hand)) > LookSpace.HAND + 0.03 and _space.head.at(arm) > 0.11 and _space.body.at(arm) > 0.0

## A place on the ball around a shoulder that the hand can reach.
func _arc(side: float, angle: float, ahead: float, far := 0.97) -> Vector3:
	return SHOULDER * Vector3(side, 1, 1) + Vector3(side * cos(angle), sin(angle), ahead).normalized() * _reach * far

## `down`: lower than as high as it can.
func _up(side: float, down := 0.0, far := 0.97) -> Vector3:
	var top: Vector2 = _spot[_n("top", side)]
	return _arc(side, top.x - down, top.y, far)

## The first of these heights where the front of the toy is near enough to touch; further aside when it is too thick everywhere.
func _reachable(side: float, x: float, heights: Array, on_head: bool) -> Vector3:
	var best := Vector3.ZERO
	var least := 9.0
	for wider: float in [1.0, 1.5, 2.0, 2.6]:
		for y: float in heights:
			var p := _space.front(Vector2(x * wider * side, y), on_head, 0.02 if on_head else 0.04)
			var there := p
			if on_head:      # crying toys bow their head and lift their shoulders
				there = Vector3(0, LookSpace.NECK, 0) + (p - Vector3(0, LookSpace.NECK, 0)).rotated(Vector3.RIGHT, 0.24) - Vector3(0, 0.07, 0.10)
			var far := there.distance_to(SHOULDER * Vector3(side, 1, 1))
			if far < least:
				least = far
				best = p
			if far < _reach - 0.02 and (on_head or _wrist_free(side, p)):
				return p
	# Too stout for its short arms: as far to the front as they go.
	for ahead: float in [2.4, 1.8, 1.4, 1.0, 0.7, 0.4]:
		for angle: float in [-0.35, -0.6, -0.1]:
			if not on_head and _free(side, angle, ahead):
				return _arc(side, angle, ahead)
	return best

## Is there a way to hold the elbow that keeps the arm out of a thick coat?
func _wrist_free(side: float, p: Vector3) -> bool:
	var shoulder := SHOULDER * Vector3(side, 1, 1)
	var line := (p - shoulder).normalized()
	for angle: float in SWIVELS:
		var wrist := _elbow(shoulder, p, Vector3(side * 0.9, -0.5, -0.1).rotated(line, angle * side)).lerp(p, 0.65)
		if minf(_space.body.at(wrist), _space.head.at(wrist)) > 0.07:
			return true
	return false

# --- What it does --------------------------------------------------------------------------
# Directions are the toy's own: x to its left, y up, z forward.

## Hands go back to the sides before the pose is over, around the belly and not through it.
func _relax() -> void:
	for s: float in [-1.0, 1.0]:
		_to(s, _spot[_n("hip", s)] + Vector3(s * 0.05, 0.0, 0.02))
	for what: String in _body:
		_body[what].goal = 0.0

func _act(visual: CharacterVisual) -> void:
	match id:
		"dance": _dance(visual)
		"wave": _wave(visual)
		"cheer": _cheer(visual)
		"clap": _clap(visual)
		"flex": _flex(visual)
		"laugh": _laugh()
		"cry": _cry()
		"angry": _angry(visual)
		"sleep": _sleep()
		_: EggEmotes.act(self, visual)

## Points left and right, turns once around, rolls its arms, and ends in a pose.
func _dance(visual: CharacterVisual) -> void:
	var beat := _time / BEAT
	var step := int(beat)
	var side := 1.0 if step % 2 == 0 else -1.0
	var bounce := absf(sin(PI * beat))
	var spin := smoothstep(5.0, 6.6, beat) + smoothstep(12.0, 13.6, beat)
	turn.y = TAU * spin
	lift = bounce * 0.07
	var turning := beat > 4.8 and beat < 6.5 or beat > 11.8 and beat < 13.5
	if turning:
		if _new(100 + int(beat > 11.0)):
			visual.squash(0.35)
		lift = 0.10 * sin(PI * clampf((beat - (5.0 if beat < 9.0 else 12.0)) / 1.6, 0.0, 1.0))
		for s: float in [-1.0, 1.0]:
			_to(s, _spot[_n("chest", s)] + Vector3(s * 0.10, 0, 0.03))
		_bend("lean", 0.0)
		_bend("hips", 0.0)
		return
	if beat >= 13.5:        # the end: one hand up, one on the hip, and hold it
		lift = 0.0
		if _new(200):
			visual.squash(0.5)
			_throw(visual, 2)
		_to(-1.0, _up(-1.0))
		_to(1.0, _spot.hipl, Vector3(1.0, 0.1, -0.35))
		_bend("lean", 0.10)
		_bend("nod_side", -0.16)
		_bend("nod", -0.10)
		_bend("hips", 0.35)
		return
	if beat > 6.5 and beat < 10.0:
		for s: float in [-1.0, 1.0]:
			var roll := sin(PI * beat + (0.0 if s > 0.0 else PI))
			_to(s, _spot[_n("chest", s)] + Vector3(s * 0.05, 0.10 * roll, 0.05 + 0.05 * cos(PI * beat + (0.0 if s > 0.0 else PI))), Vector3(0.9, -0.3, -0.1))
		_bend("lean", 0.07 * sin(PI * beat / 2.0))
		_bend("turn", 0.30 * sin(PI * beat / 2.0))
		_bend("nod", 0.10 * bounce)
		_bend("nod_side", 0.0)
		_bend("hips", 0.25 * sin(PI * beat))
		return
	# A small dip against the way it goes makes every point land.
	var dip := 1.0 - smoothstep(0.0, 0.30, fmod(beat, 1.0))
	_to(side, _up(side, 0.35 * dip))
	_to(-side, _spot[_n("hip", -side)] + Vector3(-side * 0.10 * dip, 0, 0.05), Vector3(1.0, 0.1, -0.3))
	_bend("lean", -side * 0.12)
	_bend("turn", side * 0.32)
	_bend("nod_side", side * 0.16)
	_bend("nod", -0.08)
	_bend("hips", -side * 0.32)

func _wave(visual: CharacterVisual) -> void:
	if _time < 0.22:            # takes a little run-up
		_to(-1.0, _spot.hipr + Vector3(-0.08, -0.04, 0.08))
		_bend("lean", -0.07)
		_bend("nod", 0.08)
	else:
		if _new(1):
			visual.squash(-0.45)
		var t := _time - 0.22
		var tired := 1.0 - 0.45 * smoothstep(1.4, 2.6, t)
		var swing := 0.5 - 0.5 * cos(t * 10.5)
		_to(-1.0, _up(-1.0, (0.62 * swing) * tired, 0.92), Vector3(0.6, -0.9, -0.1))
		_bend("lean", 0.09 + 0.02 * swing)
		_bend("nod_side", 0.15 + 0.05 * swing)
		_bend("nod", -0.10 + 0.24 * exp(-pow((t - 2.3) * 6.0, 2.0)))      # and a nod goodbye
		_bend("turn", -0.10)
	_to(1.0, _spot.hipl, Vector3(1.0, 0.1, -0.35))

## Three hops and a big one with a turn. Crouch, fly, land.
func _cheer(visual: CharacterVisual) -> void:
	var each := 0.66
	var hop := mini(int(_time / each), 4)
	var u := _time / each - hop
	var air := clampf((u - 0.24) / 0.60, 0.0, 1.0)
	var big := hop == 3
	if hop >= 4:                # lands and shakes both hands
		if _new(99):
			visual.squash(0.7)
			_throw(visual, 6)
		for s: float in [-1.0, 1.0]:
			_to(s, _up(s, 0.12 + 0.12 * sin(_time * 21.0 + s)))
		_bend("nod", -0.14)
		_bend("spread", 0.22)
		_bend("nod_side", 0.10 * sin(_time * 7.0))
		return
	lift = 4.0 * air * (1.0 - air) * (0.52 if big else 0.36)
	if big:
		turn.y = TAU * smoothstep(0.05, 0.95, air)
	var flying := air > 0.0 and air < 0.95
	if _new(hop * 2 + int(flying)):
		visual.squash(-0.5 if flying else 0.55)
		if flying:
			_throw(visual, 9 if big else 6)
	for s: float in [-1.0, 1.0]:
		_to(s, _up(s, 0.10 if hop % 2 == 0 else 0.0) if flying else _spot[_n("hip", s)] + Vector3(s * 0.08, 0.02, -0.02))
	_bend("nod", -0.20 if flying else 0.12)
	_bend("bow", -0.06 if flying else 0.12)
	_bend("spread", 0.34 if flying else 0.05)

## Applause with a rhythm, not a machine.
func _clap(visual: CharacterVisual) -> void:
	var last := 0.0
	var next := 9.0
	var hit := -1
	for i in CLAPS.size():
		if _time >= CLAPS[i]:
			last = CLAPS[i]
			hit = i
		else:
			next = CLAPS[i]
			break
	if next > 8.0:
		next = last + 0.5
	var u := clampf((_time - last) / (next - last), 0.0, 1.0)
	var open := pow(sin(PI * pow(u, 0.8)), 0.8) * minf(0.24, (next - last) * 0.85)
	var after := 1.0 - smoothstep(0.0, 0.5, u) if hit >= 0 else 0.0
	for s: float in [-1.0, 1.0]:
		var at: Vector3 = _spot[_n("chest", s)] + Vector3(s * open, 0.05 * open, 0.03 - open * 0.25)
		_to(s, at, Vector3(0.9, -0.6, -0.1))
		_hands[s].at = _hands[s].at.lerp(at, 0.35)          # the hands meet when the spark flies
	if hit >= 0 and _new(hit):
		visual.squash(0.16)
		_throw(visual)
	_bend("nod", 0.10 * after - 0.05)
	_bend("bow", 0.05 * after)
	_bend("nod_side", 0.12 * sin(_time * 2.2))
	_bend("lean", 0.05 * sin(_time * 2.2))
	lift = 0.03 * sin(PI * u)

## Three poses: both arms, a squeeze in front, and one to the sky. Each is wound up, hit and pumped twice.
func _flex(visual: CharacterVisual) -> void:
	var each := 1.55
	var pose := mini(int(_time / each), 2)
	var u := _time - pose * each
	var wind := u < 0.20
	if not wind and _new(pose):
		visual.squash(0.30)
	var pump := maxf(sin((u - 0.55) * 11.0), 0.0) if u > 0.55 and u < 1.12 else 0.0
	_bend("nod", 0.10 if wind else -0.08)
	_bend("bow", 0.12 if wind else -0.07 - 0.05 * pump)
	if wind:
		for s: float in [-1.0, 1.0]:
			_to(s, _spot[_n("hip", s)] + Vector3(s * 0.04, 0.03, 0.10))
		_bend("lean", 0.0)
		_bend("turn", 0.0)
		return
	match pose:
		0:
			for s: float in [-1.0, 1.0]:
				_to(s, _up(s, 0.08 + 0.10 * pump, 0.80), Vector3(0.9, -0.55, 0.0))
			_bend("nod_side", 0.12)
		1:
			for s: float in [-1.0, 1.0]:
				_to(s, _spot[_n("belly", s)] + Vector3(s * (0.03 - 0.03 * pump), 0.10, 0.03), Vector3(1.0, 0.25, -0.1))
			_bend("bow", 0.10 + 0.05 * pump)
			_bend("turn", 0.30)
			_bend("nod_side", -0.10)
		2:
			_to(-1.0, _up(-1.0, 0.0))
			_to(1.0, _spot.chestl + Vector3(0.10, 0.02 + 0.03 * pump, 0.04), Vector3(1.0, 0.15, 0.0))
			_bend("turn", -0.28)
			_bend("lean", 0.09)
			_bend("nod_side", 0.16)
			_bend("hips", 0.30)

## Bursts of laughter: leans back, folds over, one hand on the belly and the other slapping its side.
func _laugh() -> void:
	var u := fmod(_time, 1.25) / 1.25
	var burst := exp(-u * 1.6)
	var shake := sin(_time * 27.0) * burst
	var fold := smoothstep(0.45, 0.70, u) * (1.0 - smoothstep(0.88, 1.0, u))
	lift = absf(sin(_time * 13.5)) * 0.055 * burst
	_to(1.0, _spot.bellyl + Vector3(0, 0.012 * shake, 0.012), Vector3(1.0, -0.2, -0.1), -1.0)
	if fold > 0.3:
		_to(-1.0, _spot.hipr + Vector3(-0.02, -0.06, 0.12))
	else:
		_to(-1.0, _spot.bellyr + Vector3(-0.16, 0.12 + 0.02 * shake, 0.06), Vector3(1.0, -0.2, -0.1), -1.0)
	_bend("bow", lerpf(-0.18, 0.20, fold) + shake * 0.03)
	_bend("nod", lerpf(-0.24, 0.10, fold) + shake * 0.05)
	_bend("lean", 0.06 * sin(_time * 2.5))
	_bend("nod_side", 0.12 * sin(_time * 2.5 + 0.6))

## Bowed head, mitts wiping the cheeks in turn. A gulp of air, then the next sob.
func _cry() -> void:
	var u := fmod(_time, 1.4) / 1.4
	var gulp := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.16, 0.30, u))
	var sob := (1.0 - gulp) * sin(_time * 19.0)
	for s: float in [-1.0, 1.0]:
		var wipe := sin(_time * 5.2 + (0.0 if s > 0.0 else 1.9))
		_to(s, _spot[_n("cheek", s)] + Vector3(s * 0.035 * wipe, 0.030 * wipe, 0.015), Vector3(0.85, -0.6, 0.1), 1.0)
	_bend("shrug", 0.05 + 0.045 * gulp, 18.0)
	_bend("ahead", 0.10)
	_bend("bow", 0.12 - 0.09 * gulp + 0.012 * sob)
	_bend("nod", 0.16 - 0.16 * gulp + 0.02 * sob)
	_bend("nod_turn", 0.12 * sin(_time * 2.3))
	turn.z = 0.010 * sob

## Stamps its feet, shakes its fists, and in the end jumps with rage.
func _angry(visual: CharacterVisual) -> void:
	var rage := _time > 2.55
	var u := clampf((_time - 2.75) / 0.42, 0.0, 1.0)
	if rage:
		lift = 4.0 * u * (1.0 - u) * 0.34
		if _new(100 + int(u > 0.0) + int(u >= 1.0)):
			visual.squash(0.8 if u >= 1.0 else 0.4)
			if u >= 1.0:
				_throw(visual, 4)
	var stamp := _time * 1.75
	var foot := 1.0 if int(stamp) % 2 == 0 else -1.0
	var up := sin(PI * fmod(stamp, 1.0))
	if not rage and _new(int(stamp)):
		visual.squash(0.28)
	var shake := sin(_time * 24.0) * 0.022
	for s: float in [-1.0, 1.0]:
		var at: Vector3 = _spot[_n("hip", s)] + Vector3(s * 0.05, -0.02 + shake * s, 0.10)
		if rage and u < 0.6:
			at = _up(s, 0.25)
		_to(s, at, Vector3(1.0, 0.1, -0.5))
		_bend("foot" + _lr(s), up if s == foot and not rage else 0.0, 30.0, 1.0)
	_bend("shrug", 0.035)
	_bend("lean", -foot * 0.08 * up if not rage else 0.0)
	_bend("bow", 0.10 if not rage or u >= 1.0 else -0.12)
	_bend("nod", 0.06)
	_bend("nod_turn", 0.13 * sin(_time * 11.0), 25.0)

## The head sinks, and now and then jerks up again.
func _sleep() -> void:
	var u := fmod(_time, 4.2) / 4.2
	var sunk := smoothstep(0.0, 0.80, u) * (1.0 - smoothstep(0.88, 0.93, u))
	_bend("bow", 0.06 + 0.10 * sunk, 5.0, 1.0)
	_bend("nod", 0.10 + 0.24 * sunk, 7.0)
	_bend("nod_side", 0.10 + 0.10 * sunk, 4.0, 1.0)
	_bend("lean", 0.03 * sin(_time * 0.9), 5.0, 1.0)

# --- On the bones ----------------------------------------------------------------------------

func pose(life: LookLife) -> void:
	var w := smoothstep(0.0, 1.0, _weight)
	if _set:
		life.bend("chest", Vector3.RIGHT, _now("bow") * w)
		life.bend("head", Vector3.RIGHT, _now("nod") * w)
		life.bend("head", Vector3.BACK, _now("nod_side") * w)
		life.bend("head", Vector3.UP, _now("nod_turn") * w)
		for s: float in [-1.0, 1.0]:
			life.bend("upperleg." + _lr(s), Vector3.BACK, (_now("spread") * s + maxf(_now("hips") * s, 0.0) * s) * w)
			var foot := _now("foot" + _lr(s)) * w
			life.bend("upperleg." + _lr(s), Vector3.RIGHT, -0.95 * foot)
			life.bend("lowerleg." + _lr(s), Vector3.RIGHT, 1.05 * foot)
			_arm(life, s, w)
	for bone in ["head", "hand.l", "hand.r", "lowerarm.l", "lowerarm.r"]:
		_spots[bone] = life.near(bone, Vector3.ZERO)

static func _lr(side: float) -> String: return "l" if side > 0.0 else "r"

## Brings a mitt to its place, around everything that is solid.
func _arm(life: LookLife, side: float, w: float) -> void:
	var hand: Hand = _hands[side]
	var name := _lr(side)
	var mirror := Vector3(side, 1, 1)
	var from_animation := life.palm(name)
	life.nudge("upperarm." + name, Vector3(0, _now("shrug"), _now("ahead")) * w)
	life.straighten(name, w)
	var chest := life.moved("chest")
	var skull := life.moved("head")
	var belly := life.moved("spine")
	var shoulder := life.joint("upperarm." + name)
	var goal := from_animation
	var elbow := life.joint("lowerarm." + name) - shoulder
	if id != "sleep" and not EggEmotes.runs(id):
		var there := chest * hand.at
		there = there.lerp(skull * hand.at, maxf(hand.stuck, 0.0)).lerp(belly * hand.at, maxf(-hand.stuck, 0.0))
		goal = from_animation.lerp(there, w)
		elbow = elbow.normalized().lerp((hand.elbow * mirror).normalized(), w)
	var bend := Vector3.ZERO
	if hand.shown != Vector3.INF:
		goal = hand.shown.move_toward(goal, FASTEST * _delta)
	for again in 6:
		goal = shoulder + (goal - shoulder).limit_length(_reach)
		var out := _push(goal, LookSpace.HAND + (0.035 if id == "sleep" else 0.012), chest, skull, belly)
		if out == Vector3.ZERO:
			break
		var arm := goal - shoulder
		if arm.length() > _reach - 0.02 and out.dot(arm) > 0.0:      # stretched already: slide aside
			var aside := out.slide(arm.normalized())
			out = aside.normalized() * out.length() if aside.length() > 0.004 else Vector3(side, -0.6, 0).normalized() * out.length()
		goal += out * minf(w * 2.0, 1.0)         # sooner than the rest, for a hand that starts inside wide clothes
	goal = shoulder + (goal - shoulder).limit_length(_reach)
	if hand.shown != Vector3.INF:
		goal = hand.shown.move_toward(goal, FASTEST * 1.4 * _delta)
	hand.shown = goal
	# The elbow swings out of the way of wide armour.
	var line := (goal - shoulder).normalized()
	var least := 9.0
	var swivel := 0.0
	for angle: float in SWIVELS:
		bend = _elbow(shoulder, goal, elbow.rotated(line, angle * side))
		var deep := _push(bend.lerp(goal, 0.65), 0.085, chest, skull, belly).length() + 0.4 * _push(bend.lerp(goal, 0.3), 0.09, chest, skull, belly).length()
		if deep + absf(angle) * 0.012 < least:
			least = deep + absf(angle) * 0.012
			swivel = angle
		if angle == 0.0 and deep == 0.0:
			break
	hand.swivel = lerpf(hand.swivel, swivel * w, 1.0 - exp(-18.0 * _delta))
	bend = _elbow(shoulder, goal, elbow.rotated(line, hand.swivel * side))
	if w > 0.0:
		life.reach(name, bend, goal)

## Where the elbow goes when the hand is there.
func _elbow(shoulder: Vector3, goal: Vector3, way: Vector3) -> Vector3:
	var line := goal - shoulder
	var far := clampf(line.length(), _lower - UPPER + 0.01, UPPER + _lower)
	var ahead := line.normalized()
	var along := (UPPER * UPPER - _lower * _lower + far * far) / (2.0 * far)
	var aside := way - ahead * way.dot(ahead)
	return shoulder + ahead * along + aside.normalized() * sqrt(maxf(UPPER * UPPER - along * along, 0.0))

## How far something round has to move to be outside of head and body.
func _push(p: Vector3, size: float, chest: Transform3D, skull: Transform3D, belly: Transform3D) -> Vector3:
	var out := Vector3.ZERO
	var low := belly.affine_inverse() * p
	var frame := belly
	if low.y > LookSpace.HIPS:
		low = chest.affine_inverse() * p
		frame = chest
	for part: Array in [[_space.head, skull, skull.affine_inverse() * p], [_space.body, frame, low]]:
		var deep: float = size - part[0].at(part[2])
		if deep > 0.0:
			out += part[1].basis * (part[0].away(part[2]) * deep)
	return out

# --- Things that fly -------------------------------------------------------------------------

func _near(visual: CharacterVisual, bone: String, off: Vector3) -> Vector3:
	return _spots.get(bone, visual.global_position + Vector3.UP) + visual.global_basis.orthonormalized() * off

func _fly(visual: CharacterVisual, what: String) -> void:
	var s := 1.0 if _count % 2 == 0 else -1.0
	var paint: Color = PAINTS[_count % PAINTS.size()]
	match what:
		"note": EmoteBit.add(visual, "note", _near(visual, "head", Vector3(s * 0.75, 0.75, 0.1)), Vector3(s * 0.45, 0.9, 0), paint, 0.42, 1.2, -0.2)
		"confetti": EmoteBit.add(visual, "confetti", _near(visual, "head", Vector3(randf_range(-0.5, 0.5), 1.1, randf_range(-0.3, 0.3))), Vector3(randf_range(-1.9, 1.9), randf_range(2.2, 3.4), randf_range(-1.2, 1.2)), paint, 0.17, 1.3, 5.0)
		"spark":
			for k in 3:
				EmoteBit.add(visual, "ray", _near(visual, "hand.l", Vector3.ZERO).lerp(_near(visual, "hand.r", Vector3.ZERO), 0.5) + visual.global_basis.z * 0.2 + visual.global_basis.x * (k - 1) * 0.16 + Vector3.UP * 0.12, Vector3((k - 1) * 1.1, 1.3 - absf(k - 1) * 0.4, 0.4), Color("ffd24d"), 0.26, 0.34, 0.0)
		"swish": EmoteBit.add(visual, "swish", _near(visual, "hand.r", Vector3(-0.30 * s, 0.12, 0.1)), Vector3(-0.5 * s, 0.25, 0), Color("fff6df"), 0.36, 0.4, 0.0)
		"star": EmoteBit.add(visual, "star", _near(visual, "lowerarm." + _lr(s), Vector3(s * 0.22, 0.12, 0.15)), Vector3(s * 0.3, 0.3, 0), Color("ffd24d"), 0.46, 0.75, 0.0)
		"drop": EmoteBit.add(visual, "tear", _near(visual, "head", Vector3(s * 0.42, 0.62, 0.32)), Vector3(s * 1.0, 1.0, 0.2), Color("7fd0ff"), 0.17, 0.6, 5.0)
		"tear": EmoteBit.add(visual, "tear", _near(visual, "head", Vector3(s * 0.34, 0.56, 0.38)), Vector3(s * randf_range(1.1, 1.7), randf_range(1.6, 2.4), 0.5), Color("6fc3ff"), 0.24, 0.85, 7.5)
		"steam": EmoteBit.add(visual, "puff", _near(visual, "head", Vector3(s * 0.58, 0.62, 0)), Vector3(s * 1.1, 0.9, 0), Color("fff0e6"), 0.30, 0.6, -0.6)
		"zzz": EmoteBit.add(visual, "zzz", _near(visual, "head", Vector3(0.45, 0.95, 0.1)), Vector3(0.32, 0.55, 0), Color("cfe4ff"), 0.30 + 0.10 * (_count % 3), 1.9, -0.05)
