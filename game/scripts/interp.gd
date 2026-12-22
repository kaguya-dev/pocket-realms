class_name Interp
## Smooths a networked transform by showing it slightly in the past.

const DELAY_MS := 90.0
const SNAP_DISTANCE := 6.0
var _rows: Array = []   # [time_ms, position, yaw]

func push(pos: Vector3, yaw: float) -> void:
	if not _rows.is_empty() and _rows[-1][1].distance_to(pos) > SNAP_DISTANCE:
		_rows.clear()   # teleported: don't glide across the map
	_rows.append([float(Time.get_ticks_msec()), pos, yaw])
	if _rows.size() > 20:
		_rows.pop_front()

func apply(node: Node3D, facing: Node3D) -> void:
	if _rows.is_empty():
		return
	var t := Time.get_ticks_msec() - DELAY_MS
	while _rows.size() > 2 and _rows[1][0] <= t:
		_rows.pop_front()
	var a: Array = _rows[0]
	var b: Array = _rows[mini(1, _rows.size() - 1)]
	var w := clampf((t - a[0]) / maxf(b[0] - a[0], 1.0), 0.0, 1.0)
	node.global_position = a[1].lerp(b[1], w)
	facing.rotation.y = lerp_angle(a[2], b[2], w)
