class_name BossHush
extends Node3D
## The hush: the whole hall is in danger, except behind the big books that stand up in a ring. Only a
## picture; the host asks hides() who is safe.

const SCREENS := 4
const HALF := 0.38                ## of the angle one book covers
const NEAR := 5.9                 ## from here on you are behind it
const STAND := 5.2
const FAR := 15.3                 ## the floor of a great boss

var _turn := 0.0
var _wait := 1.0
var _age := 0.0
var _done := false
var _heat := FoeMark.filling(Color(FoeMark.DANGER, 0.0))
var _marks := Node3D.new()
var _books: Array[Node3D] = []

func _init(turn: float, wait: float) -> void:
	_turn = turn
	_wait = maxf(wait, 0.1)

static func hides(middle: Vector3, turn: float, at: Vector3, more := 0.0) -> bool:
	var to := (at - middle) * Vector3(1, 0, 1)
	if to.length() < NEAR - 0.3 + more:
		return false
	for i in SCREENS:
		var off := absf(angle_difference(turn + i * TAU / SCREENS, atan2(to.x, to.z)))
		if off < HALF and sin(HALF - off) * to.length() > more - 0.1:
			return true
	return false

func covers(at: Vector3) -> bool: return not _done and not hides(global_position, _turn, at, 0.45)

func _ready() -> void:
	add_child(_marks)
	rotation.y = _turn             # all four sides are alike, so the picture is made once
	_show(HauntedKit.once("lb_hush_floor", _floor), FoeMark.paint(), 0.06)
	_show(HauntedKit.once("lb_hush_heat", _hot), _heat, 0.08)
	for i in SCREENS:
		var book := HauntedKit.put(self, HauntedKit.once("lb_screen", _screen), BossPaper.clay(), BossBits.toward(i * TAU / SCREENS) * STAND)
		book.rotation.y = i * TAU / SCREENS
		book.scale = Vector3(1, 0.04, 1)
		create_tween().tween_property(book, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_books.append(book)

func _show(mesh: Mesh, mat: Material, high: float) -> void:
	var node := HauntedKit.put(_marks, mesh, mat, Vector3.UP * high, false)
	node.extra_cull_margin = 3.0

## A piece of a ring, cut small because the world curves under it.
static func _slice(st: SurfaceTool, from: float, to: float, near: float, far: float, color: Color) -> void:
	var across := maxi(ceili((to - from) / 0.11), 1)
	var along := ceili((far - near) / 1.2)
	for i in across:
		var a := BossBits.toward(lerpf(from, to, float(i) / across))
		var b := BossBits.toward(lerpf(from, to, float(i + 1) / across))
		for k in along:
			var r := lerpf(near, far, float(k) / along)
			var s := lerpf(near, far, float(k + 1) / along)
			FoeMark.quad(st, a * r, b * r, a * s, b * s, color)

static func _hot() -> Mesh: return _all(Color.WHITE)

static func _all(color: Color) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SCREENS:
		var a := i * TAU / SCREENS
		_slice(st, a - HALF, a + HALF, 0.0, NEAR, color)
		_slice(st, a + HALF, a + TAU / SCREENS - HALF, 0.0, FAR, color)
	return st.commit()

## The danger in red, the shade behind the books in lamplight, and a line around it.
static func _floor() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SCREENS:
		var a := i * TAU / SCREENS
		_slice(st, a - HALF, a + HALF, 0.0, NEAR, Color("ff4460", 0.5))
		_slice(st, a + HALF, a + TAU / SCREENS - HALF, 0.0, FAR, Color("ff4460", 0.5))
		_slice(st, a - HALF, a + HALF, NEAR, FAR, Color("fff2a0", 0.14))
		_slice(st, a - HALF, a + HALF, NEAR - 0.2, NEAR, Color("fff0d2"))
		_slice(st, a - HALF, a + HALF, NEAR, NEAR + 0.13, Fx.INK)
		for side: float in [-1.0, 1.0]:
			var out := BossBits.toward(a + side * HALF)
			var beside := out.cross(Vector3.UP) * -side
			for k in 8:
				var r := lerpf(NEAR, FAR, k / 8.0)
				var s := lerpf(NEAR, FAR, (k + 1) / 8.0)
				for line in [[-0.13, 0.0, Fx.INK], [0.0, 0.2, Color("fff0d2")]]:
					FoeMark.quad(st, out * r + beside * line[0], out * r + beside * line[1], out * s + beside * line[0], out * s + beside * line[1], line[2])
	return st.commit()

## An open book standing on its lower edge, its cover toward the middle.
static func _screen() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		var turn := Vector3(0, side * 0.24, 0)
		var at := Vector3(side * 1.02, 1.1, -0.22)
		kit.box(Vector3(2.06, 2.2, 0.12), BossPaper.GREEN, at, turn).box(Vector3(1.9, 2.04, 0.2), BossPaper.PAPER, at + Vector3(0, 0.02, 0.14), turn)
		for i in 6:      # lines nobody has the time to read
			kit.box(Vector3(1.4 - 0.5 * float(i == 5), 0.07, 0.03), BossPaper.OCHRE.darkened(0.1), at + Vector3(0, 0.72 - i * 0.27, 0.25), turn)
		kit.box(Vector3(1.5, 1.6, 0.03), BossPaper.GREEN.lightened(0.14), at + Vector3(0, 0, -0.07), turn)
		for corner: float in [-1.0, 1.0]:
			kit.ball(0.15, BossPaper.BRASS, at + Basis.from_euler(turn) * Vector3(side * 0.92, corner * 0.98, -0.04), Vector3(1, 1, 0.6))
	kit.tube(0.15, 0.15, 2.24, BossPaper.GREEN.darkened(0.15), Vector3(0, 1.1, -0.04)).box(Vector3(0.16, 1.5, 0.03), BossPaper.BRASS, Vector3(0, 1.75, 0.26), Vector3(0.05, 0, 0))
	return kit.mesh()

func _process(delta: float) -> void:
	if _done:
		return
	_age += delta
	var t := clampf(_age / _wait, 0.0, 1.0)
	_heat.set_shader_parameter("tint", Color(FoeMark.DANGER.lerp(FoeMark.HOT, smoothstep(0.78, 0.95, t)), 0.72 * t))
	if _age >= _wait:
		_leave(0.4)

func _leave(wait: float) -> void:
	_done = true
	_marks.visible = false
	var tw := create_tween()
	tw.tween_interval(wait)
	for book in _books:
		tw.parallel().tween_property(book, "scale", Vector3(1, 0.03, 1), 0.22).set_delay(wait)
	tw.tween_callback(queue_free)

func clear() -> void:
	if not _done:
		_leave(0.0)
