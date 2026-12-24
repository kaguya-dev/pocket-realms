class_name Emotes
extends RefCounted
## One toy showing an emote: the pose, the face and the little things that fly around it.
## Only looks, on every PC by itself. Anything the toy really does ends it: see CharacterVisual.
##   Net.submit_emote.rpc_id(1, 0)  ->  everybody's EmoteWheel hears Net.emoted  ->  visual.show_emote("dance")

## id: name, seconds, face (LookLife.FACES), what flies, seconds between two of those, animation underneath
const KINDS := {
	"dance": ["Dance", 7.6, "joy", "note", 0.42, "Idle"],
	"wave": ["Wave", 3.0, "joy", "swish", 0.31, "Idle"],
	"cheer": ["Cheer", 3.6, "joy", "confetti", 0.09, "Idle"],
	"clap": ["Clap", 3.4, "joy", "spark", 0.36, "Idle"],
	"flex": ["Flex", 4.8, "proud", "star", 0.6, "Idle"],
	"laugh": ["Laugh", 3.8, "laugh", "drop", 0.34, "Idle"],
	"cry": ["Cry", 4.6, "cry", "tear", 0.11, "Idle"],
	"angry": ["Angry", 3.8, "angry", "steam", 0.17, "Idle"],
	"sleep": ["Sleep", 9.0, "asleep", "zzz", 0.85, "Sit_Floor_Idle"],
	"power": ["Full Wind", 5.4, "effort", "", 0.1, "Idle"],      # these three: see EggEmotes
	"ribbons": ["Ribbons", 4.8, "joy", "star", 0.34, "Idle"],
	"toast": ["Late Again", 7.0, "worried", "", 1.0, "Idle"]}
const WAIT := 0.6               ## seconds between two emotes of one player
const PAINTS := [Color("ff7eb0"), Color("ffc53d"), Color("2bb8ae"), Color("6fc3ff")]

var id := ""
var face := ""
var below := "Idle"             ## the animation the pose is added to
var lift := 0.0                 ## how high the whole toy is off the ground
var turn := Vector3.ZERO        ## and how it leans and spins
var over := false
var extras: Node3D             ## things that came with it, see EggEmotes
var updraft := 0.0             ## lifts hair and cloth
var ran := 0.0                 ## seconds it was carried about

var _time := 0.0
var _long := 1.0
var _weight := 0.0
var _next := 0.18
var _count := 0
var _walked := 0.0
var _spots := {}                ## bone -> where the pose put it; afterwards the skeleton only remembers the animation

func _init(which: String) -> void:
	id = which
	var kind: Array = KINDS[id]
	_long = kind[1]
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
	_time += delta
	# Somebody who keeps walking isn't dancing, whatever order the messages came in.
	_walked = _walked + delta if visual.waddle > 0.5 and not EggEmotes.runs(id) else 0.0
	if _walked > 0.25:
		stop()
	_weight = move_toward(_weight, 0.0 if ending() else 1.0, delta * (9.0 if ending() else 5.0))
	lift = 0.0
	turn = Vector3.ZERO
	match id:
		"dance":
			lift = absf(sin(_time * 6.6)) * 0.13
			turn.z = sin(_time * 3.3) * 0.13
			turn.y = sin(_time * 3.3) * 0.35 + TAU * (smoothstep(3.0, 3.9, _time) + smoothstep(6.4, 7.3, _time))
		"cheer":
			lift = absf(sin(_time * 6.0)) * 0.48
		"laugh":
			lift = absf(sin(_time * 13.0)) * 0.05
			turn.z = sin(_time * 2.4) * 0.07
		"angry":
			lift = maxf(sin(_time * 11.0), 0.0) * 0.05
			turn.z = sin(_time * 5.5) * 0.08
		"cry":
			turn.z = sin(_time * 17.0) * 0.012
		"flex":
			turn.y = _side() * 0.12
			lift = maxf(sin(_time * TAU / 1.2), 0.0) * 0.03
		"wave":
			turn.z = 0.06
	EggEmotes.move(self, visual, delta)
	updraft *= _weight
	lift *= _weight
	turn *= _weight
	_next -= delta
	if _next <= 0.0 and not ending():
		_next = KINDS[id][4]
		if KINDS[id][3] != "" and visual.life.seen() and randf() <= Settings.get_value("effects") + 0.25:
			_fly(visual, KINDS[id][3])
		_count += 1
	return _weight > 0.0 or not ending()

## Swings softly between -1 and 1, a pose at a time.
func _side() -> float:
	var beat := _time / 1.2
	var now := 1.0 if int(beat) % 2 == 0 else -1.0
	return lerpf(-now, now, smoothstep(0.0, 0.22, fmod(beat, 1.0))) if beat > 1.0 else now

# --- Poses -------------------------------------------------------------------------------
# Directions are the toy's own: x to its left, y up, z forward.

func pose(life: LookLife) -> void:
	_strike(life)
	for bone in ["head", "hand.l", "hand.r", "lowerarm.l", "lowerarm.r"]:
		_spots[bone] = life.near(bone, Vector3.ZERO)

func _strike(life: LookLife) -> void:
	var w := smoothstep(0.0, 1.0, _weight)
	var t := _time
	EggEmotes.strike(self, life, w)
	match id:
		"dance":
			var beat := sin(t * 3.3)
			for s: float in [-1.0, 1.0]:
				var up := smoothstep(-0.35, 0.35, beat * s)      # one hand points at the sky, the other at the floor
				_arm(life, s, Vector3(0.85, 0.55, 0.15).lerp(Vector3(0.75, -0.65, 0.3), 1.0 - up), Vector3(0.45, 0.95, 0.1).lerp(Vector3(0.25, -0.75, 0.5), 1.0 - up), w)
				life.bend("upperleg." + _lr(s), Vector3.BACK, 0.38 * s * maxf(sin(t * 3.3) * s, 0.0) * w)
			life.bend("chest", Vector3.UP, sin(t * 6.6) * 0.16 * w)
			life.bend("head", Vector3.BACK, -beat * 0.16 * w)
		"wave":
			var swing := sin(t * 10.0)
			_arm(life, -1.0, Vector3(0.95, 0.30, 0.40), Vector3(0.35 + 0.65 * swing, 0.85, 0.35), w)
			_arm(life, 1.0, Vector3(0.75, -0.65, 0.1), Vector3(-0.3, -0.8, 0.45), w)
			life.bend("head", Vector3.BACK, (0.13 + 0.03 * swing) * w)
		"cheer":
			var pump := absf(sin(t * 6.0))
			for s: float in [-1.0, 1.0]:
				_arm(life, s, Vector3(0.85, 0.25 + 0.55 * pump, 0.15), Vector3(0.40, 0.95, 0.1), w)
				life.bend("upperleg." + _lr(s), Vector3.BACK, 0.30 * s * pump * w)
			life.bend("head", Vector3.RIGHT, -0.12 * pump * w)
		"clap":
			var open := absf(cos(t * PI / KINDS.clap[4]))
			for s: float in [-1.0, 1.0]:
				_arm(life, s, Vector3(0.40 + 0.30 * open, -0.25, 0.85), Vector3(-0.62 + 0.95 * open, 0.30, 0.75), w)
			life.bend("head", Vector3.RIGHT, 0.06 * open * w)
		"flex":
			var side := _side()
			for s: float in [-1.0, 1.0]:
				# Both arms up, then both fists together in front.
				var up := smoothstep(-0.6, 0.6, side)
				var pump := 0.12 * sin(t * 12.0)
				_arm(life, s, Vector3(0.97, 0.12, 0.35).lerp(Vector3(0.85, -0.30, 0.55), 1.0 - up), Vector3(0.12 - pump, 0.95, 0.25).lerp(Vector3(-0.80, -0.25 + pump, 0.60), 1.0 - up), w)
			life.bend("chest", Vector3.RIGHT, -0.10 * side * w)
			life.bend("head", Vector3.UP, sin(t * 2.6) * 0.22 * w)
		"laugh":
			var shake := sin(t * 26.0)
			_arm(life, 1.0, Vector3(0.60, -0.60, 0.55), Vector3(-0.75, -0.10, 0.65), w)
			_arm(life, -1.0, Vector3(0.60, -0.60, 0.55), Vector3(-0.60, -0.35, 0.70), w)
			var rock := 0.5 + 0.5 * sin(t * 2.4)
			life.bend("chest", Vector3.RIGHT, (-0.24 * rock + 0.14 * (1.0 - rock) + shake * 0.025) * w)
			life.bend("head", Vector3.RIGHT, (-0.30 * rock + shake * 0.035) * w)
		"cry":
			var rub := sin(t * 9.0)
			for s: float in [-1.0, 1.0]:
				_arm(life, s, Vector3(0.62, 0.05 + 0.05 * rub * s, 0.80), Vector3(-0.30, 0.90, 0.42), w)
			life.bend("chest", Vector3.RIGHT, 0.12 * w)
			life.bend("head", Vector3.RIGHT, (0.10 + 0.03 * sin(t * 17.0)) * w)
			life.bend("head", Vector3.UP, sin(t * 3.0) * 0.16 * w)
		"angry":
			var stomp := sin(t * 5.5)
			for s: float in [-1.0, 1.0]:
				_arm(life, s, Vector3(0.80, -0.50, -0.10), Vector3(0.25, -0.75 + 0.3 * sin(t * 22.0), 0.55), w)
				life.bend("upperleg." + _lr(s), Vector3.RIGHT, -0.95 * maxf(stomp * s, 0.0) * w)
				life.bend("lowerleg." + _lr(s), Vector3.RIGHT, 1.05 * maxf(stomp * s, 0.0) * w)
			life.bend("chest", Vector3.RIGHT, 0.05 * w)
			life.bend("head", Vector3.UP, sin(t * 11.0) * 0.13 * w)
		"sleep":
			var nod := 0.5 - 0.5 * cos(t * 1.7)
			life.bend("chest", Vector3.RIGHT, (0.10 + 0.05 * nod) * w)
			life.bend("head", Vector3.RIGHT, (0.16 + 0.14 * nod) * w)
			life.bend("head", Vector3.BACK, 0.17 * w)

static func _lr(side: float) -> String: return "l" if side > 0.0 else "r"

## Points both halves of an arm. x is away from the body, whichever arm it is.
func _arm(life: LookLife, side: float, upper: Vector3, lower: Vector3, w: float) -> void:
	var mirror := Vector3(side, 1, 1)
	life.point("upperarm." + _lr(side), "lowerarm." + _lr(side), upper * mirror, w)
	life.point("lowerarm." + _lr(side), "hand." + _lr(side), lower * mirror, w)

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
