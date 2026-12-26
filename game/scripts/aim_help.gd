class_name AimHelp
## Turns a blow or a shot a little toward an enemy that is almost where you point. The setting "aim_help"
## says when: never, only with a gamepad, or always. Fingers have their own way, see TouchControls.

const WITH_STICK := 16.0       ## degrees a shot may turn while the right stick points
const WITH_MOUSE := 8.0
const BLIND := 70.0            ## and while nothing points: the enemy ahead of you
const SWING := 75.0
const THROW := 1.8             ## metres a thrown thing may land further left or right

static func wanted() -> bool:
	return not InputMode.is_touch() and (Settings.get_value("aim_help") == "always" or InputMode.is_pad() and Settings.get_value("aim_help") == "pad")

## `to` goes from the player to where they point. `action` is what they press, or "swing".
static func improve(me: Player, action: String, to: Vector3) -> Vector3:
	if not wanted() or me.hands or me.aim_override != Vector3.ZERO or Net.world == null:
		return to
	if action == "swing":
		return _toward(me, to, float(me.moves[0].range) + 1.2, SWING)
	var pointing := InputMode.is_mouse() or Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down").length() > 0.2
	if action == "attack":
		return _toward(me, to, me.moves[0].range, WITH_MOUSE if InputMode.is_mouse() else WITH_STICK if pointing else BLIND)
	if action.begins_with("ability") and me.abilities[int(action.right(1)) - 1] == "leap":
		return to      # mostly for getting away
	if not pointing:
		return _toward(me, to, 9.0, BLIND)
	var foe := nearest(me.global_position + to, THROW, to)
	return (foe - me.global_position) * Vector3(1, 0, 1) if foe.is_finite() else to

static func _toward(me: Player, to: Vector3, reach: float, most: float) -> Vector3:
	var best := to
	var least := most
	for foe: Enemy in Net.world.enemies.values():
		var way := (foe.global_position - me.global_position) * Vector3(1, 0, 1)
		var turn := rad_to_deg(to.angle_to(way)) if way.length() > 0.1 else INF
		if not foe.is_dead() and way.length() < reach + foe.body_radius and turn < least:
			least = turn
			best = way
	return best

## The closest living enemy to a point, or INF. One that lies the way `ahead` looks counts as a little closer.
static func nearest(from: Vector3, reach: float, ahead: Vector3) -> Vector3:
	var best := Vector3.INF
	var least := INF
	for foe: Enemy in Net.world.enemies.values():
		var to := (foe.global_position - from) * Vector3(1, 0, 1)
		if foe.is_dead() or to.length() > reach:
			continue
		var cost := to.length() * (1.0 + 0.4 * ahead.angle_to(to) / PI) if to.length() > 0.1 else 0.0
		if cost < least:
			least = cost
			best = foe.global_position
	return best
