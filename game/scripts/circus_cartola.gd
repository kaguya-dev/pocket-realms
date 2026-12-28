extends CircusBoss
## Dona Cartola, who owns the hat that the whole circus came out of. Every act has a rule of its own, called out before it counts:
##   first act   follow the hat: three giant hats change places, then two of them burst. Only beside hers is it safe.
##   second act  not a step: while the drum is silent, whoever walks is hit. Hitting back is allowed.
##   third act   only the golden stars count: everything else on the floor burns.
##   last act    the audience decides: stars again, and tomatoes come down where the last ones were, with all other rules in between.
## Between the rules she cracks her whip, once around the ring, and sends out clowns. In the end she forgets a rule herself.

const HATS := 3
const FAR := 7.6                 ## the hats stand so far from the middle
const BURST := 7.4               ## and burst so far
const SWAP := 0.62
const STILL_WARN := 1.9
const STILL_FOR := 1.7
const STEP := 1.1                ## metres that don't count as a step, for slow lines and for blows that carry you
const STAR := 2.5
const CRACK := 72.0
const RULES := ["FOLLOW THE HAT!", "NOT ONE STEP!", "ONLY THE GOLD COUNTS!", "THE AUDIENCE DECIDES!"]
const HOW := ["New rule: two hats burst. Stay beside the one she is in!", "New rule: when the drum stops, don't move. You may still strike!",
	"New rule: only the golden stars are safe!", "Last act: all rules at once. Off the old stars, onto the new ones!"]

var _stood := {}                 ## host: player -> where they were when the drum stopped
var _watching := false
var _hidden := false             ## host: she is in one of the hats

static func warm(stage: Node3D) -> void:
	CircusBoss.warm(stage)
	Warmup.stand_still(stage, [CircusGold.new([Vector3.ZERO], 2.0, 1.0, 4.0), CircusHats.new([[0, 1]], 0.0, 4.0, 1.0, 0.5, 1.0), CircusStill.new(1.0, 1.0, 5.0)])
	HauntedKit.put(stage, HauntedKit.once("c_rabbit", CircusCartolaLook.rabbit), DesertKit.clay())
	for text in RULES: Fx.pop_text(stage, stage.global_position, str(TranslationServer.translate(text)), Color.WHITE, 130)

## Down with an open umbrella, slowly, because everybody should have the time to look.
func _come_in() -> void:
	_deep = -HIGH
	visual.position.y = HIGH
	_deep_tween.kill()
	_deep_tween = create_tween()
	_deep_tween.tween_property(self, "_deep", -4.5, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_deep_tween.tween_property(self, "_deep", 0.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_deep_tween.tween_callback(visual.squash.bind(1.2))
	visual.rotation.y = GameCamera.YAW - TAU
	create_tween().tween_property(visual, "rotation:y", GameCamera.YAW, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _driver() -> Array: return [HauntedKit.once("c_rabbit", CircusCartolaLook.rabbit), "She pulled me out. I pulled back."]

# --- Everyone --------------------------------------------------------------------------------

func on_show(what: String, d: Array) -> void:
	match what:
		"rule": _show_rule(d[0])
		"called": Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.4, tr(RULES[d[0]]), CircusKit.GOLD, 130)
		"hats": FoeFx.add(world, id, CircusHats.new(d[0], d[1], FAR, d[2], SWAP, d[3]), home)
		"vanish":
			visual.squash(1.4)
			Fx.dust(world, global_position, CircusKit.GOLD, 18, 0.5)
			_sink_to(BURIED + 3.0, 0.25)
		"tada":
			_sink_to(0.0, 0.3, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
			visual.once("Cheer", 1.2)
			Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 8.0, CircusKit.GOLD)
		"still": FoeFx.add(world, id, CircusStill.new(d[0], d[1], arena - 0.4), home)
		"caught":
			if world.players.has(d[0]): Fx.pop_text(world, world.bent(world.players[d[0]].global_position) + Vector3.UP * 0.8, "You moved!", Color("ff9ab0"), 84)
		"gold": FoeFx.add(world, id, CircusGold.new(d[0], STAR, d[1], arena - 0.4), home)
		"whip": Fx.slash(self, d[0], arena * 0.8, CRACK, d[1] < 0.0, 0.0, true)
		_: super(what, d)

func _show_phase(number: int) -> void:
	super(number)
	_show_rule(number)

func _show_rule(number: int) -> void:
	world.hud.toast(tr(HOW[clampi(number, 0, 3)]), 6.0)

## Her heap of props is only for the end: nobody should know which hat she is in.
func _process(delta: float) -> void:
	super(delta)
	if state != State.DEAD: _heap.visible = false

# --- Host ------------------------------------------------------------------------------------

func _begin() -> void:
	super()
	if phase == 0: _tell("rule", [0])

## Out of the hat first, whatever interrupts her.
func _drop_plan() -> void:
	_watching = false
	if _hidden:
		_hidden = false
		_safe = false
		if hp > 0.0: _tell("tada")
	super()

func _call(rule: int) -> void:
	_tell("act", ["Taunt", 1.0])
	_cry("boss_roar")
	_tell("called", [rule])

## Three hats, she jumps into one, and they change places. Then the marks show which ones burst: two circles that leave
## room beside hers and nowhere else.
func _do_hats() -> void:
	_show_state(State.WINDUP)
	_call(0)
	var turn := randf() * TAU
	var swaps := []
	for i in 2 + phase + int(finale):
		var one := randi() % HATS
		swaps.append([one, (one + 1 + randi() % (HATS - 1)) % HATS])
	var shuffled := 1.5 + swaps.size() * SWAP
	var wait := 1.9 - 0.1 * phase
	var at := CircusHats.ends(swaps)
	_tell("hats", [swaps, turn, 1.5, wait])
	var hers := home + CircusHats.place(turn, 0, FAR)
	_start_plan([
		[0.4, func():
			_tell("ghost", [true])
			_motion = (hers - global_position) * Vector3(1, 0, 1) / 0.6],
		[1.0, func():
			_motion = Vector3.ZERO
			_hidden = true
			_safe = true
			_tell("vanish")],
		[shuffled, func():
			global_position = home + CircusHats.place(turn, at[0], FAR) + Vector3.UP * 0.05
			for k in range(1, HATS): _mark("circle", home + CircusHats.place(turn, at[k], FAR), 0.0, BURST, 0.0, wait)],
		[shuffled + wait, func():
			_show_state(State.ATTACK)
			for k in range(1, HATS): Net.world_event.rpc("boom", [home + CircusHats.place(turn, at[k], FAR), BURST, "boss_slam"])
			for t in world.host_targets():
				if range(1, HATS).any(func(k): return ((t.pos - home - CircusHats.place(turn, at[k], FAR)) * Vector3(1, 0, 1)).length() < BURST):
					world.host_hurt_player(t.id, damage * 0.9, home, 8.0)],
		[shuffled + wait + 0.25, func():
			_hidden = false
			_safe = false
			_tell("ghost", [false])
			_tell("tada")
			_show_state(State.STAGGER)],
		[shuffled + wait + 2.0, _finish_move.bind(0.4)],
	])

## The drum rolls, and stops. Whoever is somewhere else by the time it starts again was seen.
func _do_still() -> void:
	_show_state(State.WINDUP)
	_call(1)
	var rounds := 2 + int(phase == 2)
	var each := STILL_WARN + STILL_FOR + 0.9
	var steps := []
	for i in rounds:
		steps.append([0.4 + i * each, _drum])
	steps.append([0.4 + rounds * each + 0.2, _finish_move.bind(0.5)])
	_start_plan(steps)

func _drum() -> void:
	_show_state(State.WINDUP)
	_tell("still", [STILL_WARN, STILL_FOR])
	_also(STILL_WARN + 0.35, func():        # a slow line may bring the last step late
		_stood = {}
		for t in world.host_targets(): _stood[t.id] = t.pos
		_watching = true)
	_also(STILL_WARN + STILL_FOR, func(): _watching = false)

func _physics_process(delta: float) -> void:
	super(delta)
	if not Net.is_host() or not _watching or state == State.DEAD:
		return
	for t in world.host_targets():
		if _stood.has(t.id) and ((t.pos - _stood[t.id]) * Vector3(1, 0, 1)).length() > STEP:
			_stood.erase(t.id)             # once is enough
			_tell("caught", [t.id])
			world.host_hurt_player(t.id, damage * 0.9, t.pos, 0.0)

## Stars light up, everything else doesn't count. There is always one within reach.
func _do_gold() -> void:
	_show_state(State.WINDUP)
	_call(2)
	var steps := []
	var wait := 2.5 - 0.15 * phase
	for i in 2 + phase:
		steps.append([0.4 + i * (wait + 0.6), _light_stars.bind(wait)])
	steps.append([steps[-1][0] + wait + 0.9, _finish_move.bind(0.5)])
	_start_plan(steps)

func _light_stars(wait: float) -> void:
	_burn_but(star_spots(world.host_targets().map(func(t): return t.pos), home, arena, wait, global_position * Vector3(1, 0, 1)), wait)

## Everybody who isn't on one of these when the time is up.
func _burn_but(spots: Array, wait: float) -> void:
	_show_state(State.WINDUP)
	_tell("gold", [spots, wait])
	_cry("foe_windup")
	_also(wait, func():
		_show_state(State.ATTACK)
		_cry("boss_slam")
		for t in world.host_targets():
			if spots.all(func(s): return ((t.pos - s) * Vector3(1, 0, 1)).length() > STAR + 0.2) and ((t.pos - home) * Vector3(1, 0, 1)).length() < arena:
				world.host_hurt_player(t.id, damage * 0.85, home, 5.0))

## Two stars, one more for every two friends; each of the first ones a short run away from somebody, and not behind her.
static func star_spots(people: Array, middle: Vector3, wide: float, wait: float, she := Vector3.INF) -> Array:
	var out := []
	people = people.duplicate()
	people.shuffle()
	var run := minf(6.0 * (wait - 0.9), 9.0)
	for at: Vector3 in people + [middle, middle]:
		if out.size() >= 2 + people.size() / 2 and not people.has(at): break
		if out.any(func(s): return ((s - at) * Vector3(1, 0, 1)).length() < run): continue
		for attempt in 20:
			var spot := middle + ((at + BossBits.toward(randf() * TAU) * randf_range(run * 0.45, run) - middle) * Vector3(1, 0, 1)).limit_length(wide - STAR - 0.8)
			if she.is_finite() and Geometry3D.get_closest_point_to_segment(she, at * Vector3(1, 0, 1), spot).distance_to(she) < 2.3: continue
			if (spot - middle).length() > 4.6 and out.all(func(s): return s.distance_to(spot) > STAR * 2.0 + 1.0):
				out.append(spot)
				break
	return out if not out.is_empty() else [middle + BossBits.toward(randf() * TAU) * 6.0]

## The last act: stars, and where they were a moment ago the audience throws what it has. Nobody rests on their laurels.
func _do_encore() -> void:
	_show_state(State.WINDUP)
	_call(3)
	var steps := []
	var old := [[]]
	for i in 5:
		steps.append([0.4 + i * 2.9, func():
			for spot: Vector3 in old[0]:
				_mark("circle", spot, 0.0, STAR + 0.3, 0.0, 1.9)
				_tell("toss", ["tomato", CircusStand.from(world.realm.plan, world.realm.plan.islands[world.realm.plan.arena], randf()), spot, 1.9, 2.6])
			var gone: Array = old[0]
			_also(1.9, func():
				for spot: Vector3 in gone:
					Net.world_event.rpc("boom", [spot, STAR + 0.3, "land"])
					world.host_hurt_area(spot, STAR + 0.3, damage * 0.6, 5.0))
			old[0] = _new_stars(old[0], 2.4)])
	steps.append([steps[-1][0] + 3.2, _finish_move.bind(0.6)])
	_start_plan(steps)

## None of them on an old one.
func _new_stars(old: Array, wait: float) -> Array:
	var spots := []
	for attempt in 12:
		spots = star_spots(world.host_targets().map(func(t): return t.pos), home, arena, wait, global_position * Vector3(1, 0, 1))
		if spots.all(func(s): return old.all(func(o): return s.distance_to(o) > STAR * 2.0 + 0.9)): break
	spots = spots.filter(func(s): return old.all(func(o): return s.distance_to(o) > STAR * 2.0 + 0.9))
	if spots.is_empty():        # the far side of the ring is always free
		spots = [home - (old[0] - home).limit_length(arena - STAR - 1.0) if not old.is_empty() else home + Vector3(0, 0, 7)]
	_burn_but(spots, wait)
	return spots

## Crack, crack, crack: once around the ring. Follow the whip, or be behind her.
func _do_whip() -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	var yaw := randf() * TAU if _target.is_empty() else BossBits.yaw_of(_to_target())
	var way := 1.0 if randf() < 0.5 else -1.0
	var each := 0.62 - 0.05 * phase
	var many := 6 + phase
	var steps := []
	for i in many:
		steps.append([0.001 + i * each, _crack.bind(yaw + way * i * deg_to_rad(CRACK), 1.25, way)])
	steps.append([many * each + 1.3, _finish_move.bind(0.6)])
	_start_plan(steps)

func _crack(yaw: float, wait: float, way: float) -> void:
	_mark("fan", global_position, yaw, arena, CRACK, wait)
	_also(wait, func():
		visual.rotation.y = yaw
		_show_state(State.ATTACK)
		_tell("whip", [yaw, way])
		_hurt_fan(yaw, arena, CRACK, damage * 0.8, 7.0))
