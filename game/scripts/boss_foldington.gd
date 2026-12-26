extends LibraryKeeper
## Lord Foldington, a castle out of a pop-up book. He folds up, a few closed books drop onto the floor, and
## all of them spring open; he is in one. And he puts up scenery: rows of paper that stand up one after
## the other, then more rows right where it was safe.

const POP := 3.2
const POP_WAIT := 1.7
const ROW := 2.5                    ## how thick a row of scenery is,
const ROWS_APART := 5.2             ## and from one row to the next

var _folded := false                ## host: he is in one of the books

func _init() -> void:
	super()
	rubble = "tile_flip"

## He opens like a page instead of coming from above.
func _come_in() -> void:
	_deep_tween.kill()
	_deep = 0.0
	_lie_flat()
	var book := BossPopBook.new(1.45, true)
	FoeFx.add(world, id, book, home)
	_tip = create_tween()
	_tip.tween_interval(1.4)
	_tip.tween_callback(_unfold)

func on_show(what: String, d: Array) -> void:
	match what:
		"fold": _fold(0.28)
		"unfold": _unfold()
		"books":
			for i in d[0].size():
				FoeFx.add(world, id, BossPopBook.new(d[1], i == d[2]), d[0][i], GameCamera.YAW)
		"rows":
			FoeFx.add(world, id, BossScenery.new(d[2], ROW, d[3], d[4]), d[0], d[1])
		_: super(what, d)

func _lie_flat() -> void:
	visual.set_meta("film_size", Vector3.ONE * float(look.size))      # the camera knows how big it unfolds
	visual.scale = Vector3(1.0, 0.03, 1.0) * float(look.size)
	visual.visible = false

func _fold(seconds: float) -> void:
	if _tip:
		_tip.kill()
	Sound.play(rubble, global_position)
	_tip = create_tween()
	_tip.tween_property(visual, "scale", Vector3(1.08, 0.03, 1.08) * float(look.size), seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tip.tween_callback(_lie_flat)

func _unfold() -> void:
	if _tip:
		_tip.kill()
	visual.visible = true
	Sound.play(rubble, global_position)
	Fx.dust(world, global_position, grit, 18, 0.7)
	_tip = create_tween()
	_tip.tween_property(visual, "scale", Vector3.ONE * float(look.size), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## He folds in the middle.
func _show_tired(seconds: float) -> void:
	if _tip:
		_tip.kill()
	_tip = create_tween()
	_tip.tween_property(visual, "scale", Vector3(1.12, 0.42, 1.12) * float(look.size), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	FoeLook.dizzy(self, seconds, 3.4)

func _show_awake() -> void: _unfold()

func _show_death() -> void:
	if not visual.visible or visual.scale.y < 1.0:
		_unfold()
	super()

## The show is over: what is left folds itself into a plane.
func _send_driver_home() -> void:
	var plane := Node3D.new()
	add_child(plane)
	HauntedKit.put(plane, BossFoldingtonLook.plane(), DesertKit.clay(0.03))
	var front := BossBits.toward(GameCamera.YAW)
	var side := Vector3.UP.cross(front)
	plane.rotation.y = GameCamera.YAW
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 1.6, tr("Curtain!"), Color.WHITE, 92)
	var tw := plane.create_tween()
	tw.tween_property(plane, "position", Vector3.UP * 2.6, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(plane, "rotation", Vector3(0.1, GameCamera.YAW + PI / 2.0, 0.4), 0.6)
	tw.tween_method(func(t: float):
		plane.position = Vector3.UP * (2.6 + sin(t * 9.0) * 0.5 + t * 1.6) + (side * 7.5 + front * 1.0) * t * t
		plane.rotation.z = 0.4 * cos(t * 9.0), 0.0, 1.0, 1.7)
	tw.tween_property(plane, "scale", Vector3.ONE * 0.03, 0.2)

# --- Host: moves -----------------------------------------------------------------------------

func _drop_plan() -> void:
	super()
	if _folded:
		_folded = false
		_tell("unfold")

func _do_unfold() -> void:
	var steps := []
	var each := 0.5 + POP_WAIT + 1.0
	for i in 2 + int(phase == 2):
		steps.append([i * each + 0.001, _fold_up])
		steps.append([i * each + 0.5, _drop_books])
	steps.append([steps[-1][0] + POP_WAIT + 1.3, _finish_move.bind(0.6)])
	_start_plan(steps)

func _fold_up() -> void:
	_folded = true
	_show_state(State.WINDUP)
	_tell("ghost", [true])
	_tell("fold")
	_cry("foe_windup")

func _drop_books() -> void:
	var spots := []
	for t in world.host_targets().slice(0, 3):
		_add_book(spots, _clamped(t.pos, POP + 0.3))
	for i in 24:
		if spots.size() < 3 + phase:
			_add_book(spots, home + BossBits.toward(randf() * TAU) * sqrt(randf()) * (ARENA - POP - 0.4))
	for spot in spots:
		_mark("circle", spot, 0.0, POP, 0.0, POP_WAIT)
	var real := randi() % spots.size()
	_tell("books", [spots, POP_WAIT, real])
	_also(POP_WAIT, func():
		_folded = false
		global_position = spots[real] + Vector3.UP * 0.05
		_target = {}
		_choose_target()
		_look_at_target()
		_show_state(State.ATTACK)
		_tell("ghost", [false])
		_tell("unfold")
		Net.world_event.rpc("boom", [spots[real], POP, "land"])
		for t in world.host_targets():
			for spot in spots:
				if ((t.pos - spot) * Vector3(1, 0, 1)).length() <= POP:
					world.host_hurt_player(t.id, damage * 0.9, spot, 10.0)
					break)

func _add_book(spots: Array, spot: Vector3) -> void:
	if spots.all(func(other): return other.distance_to(spot) > POP * 2.0 + 1.4):
		spots.append(spot)

## The rows come toward you, a moment after each other. The second set stands where the first did not.
func _do_scenery() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.2])
	_cry("boss_roar")
	var yaw := randf() * TAU
	var steps := []
	var each := 2.2 - 0.15 * phase
	for i in 2 + phase:
		if i and i % 2 == 0:
			yaw += PI / 2.0
		steps.append([0.2 + i * each, _put_up.bind(yaw, 0.5 * (i % 2), i)])
	steps.append([steps[-1][0] + 3.1, _finish_move.bind(0.6)])
	_start_plan(steps)

func _put_up(yaw: float, shift: float, set_number: int) -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	for i in 5:
		var line := BossBits.chord(home, ARENA - 0.5, yaw, (i - 2 + shift) * ROWS_APART)
		if line[1] < 5.0:
			continue
		var at := i * 0.13 + 0.001
		_also(at, func():
			_mark("lane", line[0], yaw, line[1], ROW, 1.45)
			_tell("rows", [line[0], yaw, line[1], (set_number + i) % 3, 1.45]))
		_also(at + 1.45, func():
			_show_state(State.ATTACK)
			_hurt_lanes([[line[0], yaw, line[1]]], ROW, damage * 0.8, 6.0))
