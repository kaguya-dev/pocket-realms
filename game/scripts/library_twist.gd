extends Node3D
## The Whispering Stacks' own trick: now and then a giant pop-up book falls into a fight. Bump into it and
## it slams open, away from you: whoever is in the way flies. A paper castle then stands along its fold and
## stops everything that is thrown. Bump the ribbon at its end and it slams shut; what stands on the pages
## is pressed like a flower. Both hurt toys a little too, so both are marked. The Great Reading Room has
## none. The host decides; the rest is only a picture.

const FIRST := 7.0                      ## seconds into a fight
const EVERY := Vector2(12.0, 18.0)
const FALL := 1.3
const OPENS := 0.85                     ## seconds of warning
const SHUTS := 1.0
const WAITS := 11.0                     ## for somebody to bump it, closed or open
const REACH := 2.35                     ## how near a closed one counts as bumped
const TAB_REACH := 1.1
const CRUSH := 2.1
const HURT := 6.0                       ## for you, before armour; grows with the enemies' level
const SLAM := 0.2                       ## of a foe's health
const PRESS := 0.3
const DIZZY := 2.2
const PRESSED := 3.2
const PAGE := Vector2(LibraryPopup.WIDE, LibraryPopup.DEEP)

enum Step { NONE, FALLS, WAITS, OPENS, OPEN, SHUTS, GOES }

var world: Node
var _wait := FIRST                      ## host only: counts only during fights
var _step := Step.NONE                  ## host only
var _spot := Vector3.ZERO               ## host only: the middle of the closed book
var _yaw := 0.0
var _until := 0.0                       ## host only: when this step is over
var _free_at := 0.0                     ## it can't be bumped before
var _clear := false                     ## host only: the one who opened it has left the ribbon
var _book: LibraryPopup
var _told := false

## See Warmup: everything that only this world throws, spills or folds.
func warm(stage: Node3D) -> void:
	Warmup.stand_still(stage, [LibraryPopup.new(1.0), LibrarySpikes.new(3.0, 2.0), LibraryBlot.new(1.0, 0.0)])
	for part: Node3D in stage.find_children("*", "Node3D", true, false):
		if part is LibraryPopup:
			part._body.position = Vector3.ZERO
			for hidden in [part._castle, part._ring, part._star]:
				hidden.visible = true
		elif part is LibraryBlot:
			part.visible = true
	for what in [LibraryInkLook.drop(), LibraryWormLook.crumbs()]:
		HauntedKit.put(stage, what, DesertKit.clay())

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over:
		return
	if _step != Step.NONE:
		_watch()
		return
	var foes := _foes_about()
	if foes.is_empty():
		_wait = maxf(_wait, 4.0)       # never right at the start of a fight
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(EVERY.x, EVERY.y) / Rungs.twist()
		_throw(foes)

func _on_the_stage() -> bool:
	var plan: LevelPlan = world.realm.plan
	return world.host_targets().any(func(t): return plan.inside(plan.arena, t.pos))

func _foes_about() -> Array:
	return [] if _on_the_stage() else world.enemies.values().filter(func(e): return not e.is_dead() and e.state != Enemy.State.IDLE)

func _throw(foes: Array) -> void:
	var spot := _pick_spot(foes)
	if spot == Vector3.INF:
		return
	_spot = spot
	_yaw = randf() * TAU
	_go(Step.FALLS, FALL)
	Net.world_event.rpc("twist_book", [spot, _yaw, FALL])

func _go(step: Step, seconds: float) -> void:
	_step = step
	_until = world.now() + seconds
	_free_at = world.now() + 0.4

## Between the players and their foes, on open ground.
func _pick_spot(foes: Array) -> Vector3:
	var players: Array = world.people_targets()
	if players.is_empty():
		return Vector3.INF
	var around: Vector3 = players.pick_random().pos
	if not foes.is_empty():
		around = around.lerp(foes.pick_random().global_position, 0.5)
	for attempt in 30:
		var spot := (around + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 5.0)) * Vector3(1, 0, 1)
		if _is_open(spot, CRUSH) and _ways(spot, 0.0).size() >= 3:
			return spot
	return Vector3.INF

func _is_open(spot: Vector3, room: float) -> bool:
	var island := _island_at(spot, room + 0.3)
	return not island.is_empty() and LevelPlan.is_clear(island, spot - island.center, room * 0.8)

func _island_at(spot: Vector3, room := 0.0) -> Dictionary:
	var plan: LevelPlan = world.realm.plan
	for index in plan.islands.size():
		if plan.inside(index, spot, room):
			return plan.islands[index]
	return {}

## The directions it has room to open toward, the one nearest to `yaw` first.
func _ways(spot: Vector3, yaw: float) -> Array:
	var out := []
	for off: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.7, -1.7, 2.3, -2.3, PI]:
		if _is_open(spot + LevelPlan.toward(yaw + off) * PAGE.y, 1.5) and _is_open(spot - LevelPlan.toward(yaw + off) * LibraryPopup.TAB, 0.4):
			out.append(yaw + off)
	return out

## Its cover falls toward -Z, seen from the book.
func _way() -> Vector3: return -LevelPlan.toward(_yaw)

func _watch() -> void:
	var over: bool = world.now() >= _until
	match _step:
		Step.FALLS:
			if over:
				Net.world_event.rpc("boom", [_spot, CRUSH, "land"])
				world.host_hurt_area(_spot, CRUSH, _hurt(), 8.0)
				_go(Step.WAITS, WAITS)
		Step.WAITS:
			var who := _bumper(_spot, REACH)
			if over:
				_leave()
			elif who != Vector3.INF:
				_open(who)
		Step.OPENS:
			if over:
				_slam()
				_go(Step.OPEN, WAITS)
				_free_at = world.now() + 0.3
				_clear = false
		Step.OPEN:
			_stop_shots()
			var touched := _bumper(_spot - _way() * LibraryPopup.TAB, TAB_REACH) != Vector3.INF
			if not touched and world.now() >= _free_at:
				_clear = true
			if over or (touched and _clear):
				_go(Step.SHUTS, SHUTS)
				Net.world_event.rpc("twist_shut", [SHUTS])
		Step.SHUTS:
			if over:
				_press()
				_go(Step.GOES, 1.2)
		Step.GOES:
			if over:
				_leave()

func _leave() -> void:
	_step = Step.NONE
	Net.world_event.rpc("twist_gone", [])

## Where the toy is that touches it, INF if there is none.
func _bumper(at: Vector3, reach: float) -> Vector3:
	if world.now() >= _free_at:
		for t in world.people_targets():
			if ((t.pos - at) * Vector3(1, 0, 1)).length() < reach and absf(t.pos.y - at.y) < 1.6:
				return t.pos
	return Vector3.INF

func _hurt() -> float: return HURT * (1.0 + 0.11 * (world.level - 1))

func _open(who: Vector3) -> void:
	var away := (_spot - who) * Vector3(1, 0, 1)
	var ways := _ways(_spot, atan2(away.x, away.z) if away.length() > 0.05 else randf() * TAU)
	if ways.is_empty():
		_leave()
		return
	_yaw = wrapf(ways[0] + PI, -PI, PI)
	_go(Step.OPENS, OPENS)
	Net.world_event.rpc("twist_open", [_yaw, OPENS])

## Everybody on the half that the cover falls on.
func _slam() -> void:
	var middle := _spot + _way() * PAGE.y
	for t in world.host_targets():
		if _is_on(t.pos, middle, PAGE.y * 0.5):
			world.host_hurt_player(t.id, _hurt(), t.pos - _way(), 9.0)
	var thrown := []
	for foe: Enemy in _foes_on(middle, PAGE.y * 0.5):
		thrown.append(foe.id)
		world.host_strike(foe, foe.max_hp * SLAM, 0, _way() * 7.0, true, false, true, "phys")
		_hold(foe, DIZZY)
	Net.world_event.rpc("twist_slam", [thrown, false])

## And everybody on either page when it shuts.
func _press() -> void:
	var fold := _spot + _way() * PAGE.y * 0.5
	for t in world.host_targets():
		if _is_on(t.pos, fold, PAGE.y):
			world.host_hurt_player(t.id, _hurt() * 1.2, fold, 9.0)
	var caught := []
	for foe: Enemy in _foes_on(fold, PAGE.y):
		caught.append(foe.id)
		world.host_strike(foe, foe.max_hp * PRESS, 0, Vector3.ZERO, true, false, true, "phys")
		_hold(foe, PRESSED)
	Net.world_event.rpc("twist_slam", [caught, true])

func _hold(foe: Enemy, seconds: float) -> void:
	if not foe.is_dead():
		foe.tied_until = maxf(foe.tied_until, world.now() + seconds)

func _foes_on(middle: Vector3, half: float) -> Array:
	return world.enemies.values().filter(func(e): return not e.is_dead() and _is_on(e.global_position, middle, half, e.body_radius * 0.5))

func _is_on(at: Vector3, middle: Vector3, half: float, more := 0.1) -> bool:
	var to := ((at - middle) * Vector3(1, 0, 1)).rotated(Vector3.UP, -_yaw)
	return absf(to.x) < PAGE.x * 0.5 + more and absf(to.z) < half + more and absf(at.y - middle.y) < 1.8

## What flies against the castle stays there. Lobbed things go over it.
func _stop_shots() -> void:
	var fold := _spot + _way() * PAGE.y * 0.5
	for shot in world._shots.values():
		if shot._lob == 0.0 and shot.is_foes() and _is_on(shot.global_position * Vector3(1, 0, 1), fold, 0.45, 0.0):
			shot.host_stop()

## Someone who arrives in the middle of it must see it too.
func host_greet(id: int) -> void:
	if _step == Step.NONE or _step == Step.GOES:
		return
	var left := maxf(_until - world.now(), 0.05)
	Net.world_event.rpc_id(id, "twist_book", [_spot, _yaw, left if _step == Step.FALLS else 0.0])
	if _step in [Step.OPENS, Step.OPEN, Step.SHUTS]:
		Net.world_event.rpc_id(id, "twist_open", [_yaw, left if _step == Step.OPENS else 0.0])
	if _step == Step.SHUTS:
		Net.world_event.rpc_id(id, "twist_shut", [left])

# --- Everyone --------------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"twist_book": _drop(d[0], d[1], d[2])
		"twist_open":
			if is_instance_valid(_book):
				_book.open(d[0], d[1])
				_warn(LibraryPopup.DEEP * 1.5, LibraryPopup.DEEP, d[0], d[1])
		"twist_shut":
			if is_instance_valid(_book):
				_book.shut(d[0])
				_warn(LibraryPopup.DEEP * 1.5, LibraryPopup.DEEP * 2.0, _book.rotation.y, d[0], LibraryPopup.THICK * 0.5)
		"twist_slam": _show_slam(d[0], d[1])
		"twist_gone":
			if is_instance_valid(_book):
				_book.finish()
			_book = null

func _drop(spot: Vector3, yaw: float, fall: float) -> void:
	if not _told:
		_told = true
		world.hud.toast(tr("A giant pop-up book! Bump it and it slams open. Bump its ribbon and it slams shut."))
	if is_instance_valid(_book):
		_book.queue_free()
	_book = LibraryPopup.new(fall)
	_book.position = spot
	_book.rotation.y = yaw
	add_child(_book)
	if fall > 0.3:
		FoeFx.add(world, 0, FoeMark.new("circle", CRUSH, 0.0, fall), spot)

## A lane from the far page back toward the ribbon. It lies on the pages once they are open.
func _warn(far: float, length: float, yaw: float, seconds: float, up := 0.0) -> void:
	if seconds > 0.2:
		FoeFx.add(world, 0, FoeMark.new("lane", length, LibraryPopup.WIDE, seconds), _book.global_position - LevelPlan.toward(yaw) * far + Vector3.UP * up, yaw)

func _show_slam(caught: Array, flat: bool) -> void:
	if is_instance_valid(_book):
		Sound.play("tile_flip", _book.global_position)
		world.camera.shake(0.15)
	for id: int in caught:
		if not world.enemies.has(id):
			continue
		var foe: Enemy = world.enemies[id]
		var size: Vector3 = foe.visual.scale
		var tw := foe.visual.create_tween()
		if flat:
			tw.tween_property(foe.visual, "scale", size * Vector3(1.35, 0.16, 1.35), 0.06)
			tw.tween_interval(PRESSED * 0.5)
			tw.tween_property(foe.visual, "scale", size, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(foe.visual, "position:y", 1.2 if foe.body_radius > 0.6 else 2.2, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(foe.visual, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if not foe.is_dead():
			FoeLook.dizzy(foe, PRESSED if flat else DIZZY, 2.45 * float(foe.look.size))
