class_name ShopTic
extends Node3D
## Tic, the shopkeeper: a small wind-up owl of faded felt, the oldest toy in the workshop.
## Sewn here in code. act() plays one of her reactions; everything else she does by herself.

signal glasses_down

const BROWN := Color("94704f")
const DARK := Color("6d4e3a")
const PALE := Color("d9bd93")
const BRASS := Color("c99a3c")
const HEAD_AT := Vector3(0, 1.42, 0.04)

var asleep := false
var drowsy := 0.0               ## 0 awake .. 1 about to fall asleep: the key slows down
var watching := Vector2.ZERO    ## where the pointer is, seen from her, -1..1

var _all := Node3D.new()        # sinks behind the counter
var _head := Node3D.new()
var _glasses := Node3D.new()
var _lids: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _wings: Array[Node3D] = []  # her left (screen right), her right
var _key := Node3D.new()
var _stamp := Node3D.new()
var _time := 0.0
var _blink := 2.0
var _busy: Tween
var _pose := {"sink": 0.0, "nod": 0.0, "tilt": 0.0, "yaw": 0.0, "lid": 0.0, "brow": 0.0, "hop": 0.0, "wing_l": 0.0, "wing_r": 0.0, "slip": 0.0, "squash": 0.0}

func _ready() -> void:
	add_child(_all)
	_body()
	_make_head()
	_make_glasses()
	_make_key()
	_make_stamp()

# --- Sewing ------------------------------------------------------------------------------------------

func _body() -> void:
	var felt := ShopKit.felt(BROWN)
	ShopKit.put(_all, ShopKit.ball(0.72), felt, Vector3(0, 0.72, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.9))
	ShopKit.put(_all, ShopKit.ball(0.56), ShopKit.felt(PALE, 0.0), Vector3(0, 0.66, 0.2), Vector3.ZERO, Vector3(0.94, 1.0, 0.86))
	for row in 3:                                     # sewn feathers
		for i in 3 - row % 2:
			var x := (i - (2 - row % 2) / 2.0) * 0.27
			var y := 0.92 - row * 0.2
			var z := 0.2 + 0.48 * sqrt(maxf(1.0 - pow(x / 0.53, 2.0) - pow((y - 0.66) / 0.56, 2.0), 0.02)) + 0.008
			ShopKit.stitches(_all, [Vector3(x - 0.06, y + 0.04, z - 0.006), Vector3(x, y - 0.03, z), Vector3(x + 0.06, y + 0.04, z - 0.006)], DARK, 0.055)
	# A mended elbow of another cloth.
	var patch := ShopKit.put(_all, ShopKit.ball(0.17), ShopKit.felt(Color("7d8f8a"), 0.012), Vector3(-0.47, 0.42, 0.42), Vector3(0.25, -0.75, 0.2), Vector3(1.0, 0.9, 0.3))
	for a in 6:
		ShopKit.stitches(patch, [Vector3.UP.rotated(Vector3.BACK, a * TAU / 6.0) * 0.12 + Vector3(0, 0, 0.12), Vector3.UP.rotated(Vector3.BACK, a * TAU / 6.0) * 0.2 + Vector3(0, 0, 0.02)], PALE, 0.07)
	for side: float in [1.0, -1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.62, 1.02, 0.02)
		_all.add_child(wing)
		for i in 3:                                   # three layers of cloth
			ShopKit.put(wing, ShopKit.ball(0.34 - i * 0.03), ShopKit.felt(DARK.lerp(BROWN, i * 0.3), 0.018), Vector3(side * (0.05 + i * 0.012), -0.36 + i * 0.11, 0.05 * i), Vector3(0, 0, side * 0.12), Vector3(0.36, 1.08 - i * 0.12, 0.8))
		_wings.append(wing)
		var foot := ShopKit.felt(Color("d08a3e"), 0.016)
		for toe in 3:
			ShopKit.put(_all, ShopKit.ball(0.09), foot, Vector3(side * 0.26 + (toe - 1) * 0.1, 0.06, 0.5 + (0.04 if toe == 1 else 0.0)), Vector3.ZERO, Vector3(0.8, 0.65, 1.35))

func _make_head() -> void:
	_head.position = HEAD_AT
	_all.add_child(_head)
	var felt := ShopKit.felt(BROWN)
	ShopKit.put(_head, ShopKit.ball(0.62), felt, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(1.14, 0.88, 0.94))
	for side: float in [1.0, -1.0]:
		# Ears of folded cloth, one of them a little limp.
		var ear := ShopKit.put(_head, ShopKit.rod(0.015, 0.2, 0.46), ShopKit.felt(DARK, 0.018), Vector3(side * 0.47, 0.71 if side > 0.0 else 0.68, -0.02), Vector3(0.1, 0, -side * (0.42 if side > 0.0 else 0.85)), Vector3(1.0, 1.0, 0.55))
		ShopKit.put(ear, ShopKit.rod(0.01, 0.12, 0.3), ShopKit.felt(PALE, 0.0), Vector3(0, -0.04, 0.09), Vector3(-0.1, 0, 0), Vector3(1, 1, 0.5))
		ShopKit.put(_head, ShopKit.ball(0.34), ShopKit.felt(PALE, 0.014), Vector3(side * 0.255, 0.2, 0.42), Vector3(0, side * 0.3, 0), Vector3(1.0, 1.0, 0.42))
		_make_eye(Vector3(side * 0.265, 0.21, 0.575), side)
		var brow := Node3D.new()
		brow.position = Vector3(side * 0.27, 0.47, 0.55)
		_head.add_child(brow)
		ShopKit.put(brow, ShopKit.pill(0.06, 0.4), ShopKit.felt(DARK, 0.014), Vector3.ZERO, Vector3(0, side * 0.35, PI / 2.0), Vector3(1.0, 1.0, 0.7))
		_brows.append(brow)
	var beak := ShopKit.put(_head, ShopKit.rod(0.115, 0.0, 0.26), ShopKit.felt(Color("dd9a45"), 0.016), Vector3(0, 0.03, 0.62), Vector3(-0.35, 0, 0), Vector3(1.0, 1.0, 0.8))
	ShopKit.put(beak, ShopKit.ball(0.115), ShopKit.felt(Color("dd9a45"), 0.016), Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(1, 0.6, 1))

## A coat button held by a cross of thread.
func _make_eye(at: Vector3, side: float) -> void:
	var eye := Node3D.new()
	eye.position = at
	eye.rotation.y = side * 0.16
	_head.add_child(eye)
	var flat := Vector3(PI / 2.0, 0, 0)
	ShopKit.put(eye, ShopKit.rod(0.165, 0.18, 0.06), ShopKit.hard(Color("37293f"), 0.012), Vector3.ZERO, flat)
	ShopKit.put(eye, ShopKit.ring(0.142, 0.026), ShopKit.hard(Color("5b4766"), 0.0), Vector3(0, 0, 0.03), flat)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		ShopKit.put(eye, ShopKit.ball(0.024), ShopKit.hard(Color("1c1322"), 0.0), Vector3(cos(a), sin(a), 0) * 0.058 + Vector3(0, 0, 0.031))
	for turn: float in [PI / 4.0, -PI / 4.0]:
		ShopKit.put(eye, ShopKit.pill(0.012, 0.12), ShopKit.hard(Color("e8d3a4"), 0.0), Vector3(0, 0, 0.038), Vector3(0, 0, turn))
	ShopKit.put(eye, ShopKit.ball(0.026), ShopKit.hard(Color.WHITE, 0.0, 0.6), Vector3(-0.07, 0.085, 0.04), Vector3.ZERO, Vector3(1.3, 0.8, 0.4))
	var lid := Node3D.new()                           # comes down from the top of the button
	lid.position = Vector3(0, 0.2, 0.0)
	eye.add_child(lid)
	ShopKit.put(lid, ShopKit.ball(0.2), ShopKit.felt(BROWN, 0.0), Vector3(0, -0.2, 0.01), Vector3.ZERO, Vector3(1.0, 1.0, 0.42))
	ShopKit.stitches(lid, [Vector3(-0.13, -0.33, 0.068), Vector3(0, -0.375, 0.06), Vector3(0.13, -0.33, 0.068)], DARK, 0.06)
	_lids.append(lid)

func _make_glasses() -> void:
	_head.add_child(_glasses)
	var wire := ShopKit.hard(BRASS, 0.009)
	var flat := Vector3(PI / 2.0, 0, 0)
	for side: float in [1.0, -1.0]:
		ShopKit.put(_glasses, ShopKit.ring(0.215 if side > 0.0 else 0.2, 0.017), wire, Vector3(side * 0.262, 0, 0), flat)
		var glass := ShopKit.put(_glasses, ShopKit.rod(0.205, 0.205, 0.004), _lens(), Vector3(side * 0.262, 0, 0), flat)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var arm := ShopKit.put(_glasses, ShopKit.pill(0.013, 0.42), wire, Vector3(side * 0.53, 0.02, -0.17))
		arm.rotation = Vector3(PI / 2.0, 0, 0)
	ShopKit.put(_glasses, ShopKit.pill(0.015, 0.12), wire, Vector3(0, 0.03, 0.01), Vector3(0, 0, PI / 2.0))

static func _lens() -> Material:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.95, 1.0, 0.13)
	return m

func _make_key() -> void:
	_key.position = Vector3(0.6, 1.0, -0.34)          # her back, seen past her shoulder
	_key.rotation.y = PI * 0.33
	_all.add_child(_key)
	var spin := Toy.wind_up_key(BRASS)
	spin.name = "Spin"
	spin.rotation.y = PI
	spin.scale = Vector3.ONE * 1.45
	spin.position.z = 0.45
	for part: MeshInstance3D in spin.get_children():
		part.material_override = ShopKit.hard(BRASS, 0.016)
	_key.add_child(spin)

func _make_stamp() -> void:
	_wings[1].add_child(_stamp)
	_stamp.position = Vector3(-0.1, -0.78, 0.12)
	ShopKit.put(_stamp, ShopKit.ball(0.1), ShopKit.hard(Color("c0503f"), 0.014), Vector3(0, 0.12, 0))
	ShopKit.put(_stamp, ShopKit.rod(0.05, 0.12, 0.18), ShopKit.hard(Color("c0503f"), 0.014))
	ShopKit.put(_stamp, ShopKit.rod(0.15, 0.15, 0.06), ShopKit.hard(Color("4a2f52"), 0.014), Vector3(0, -0.1, 0))
	_stamp.visible = false

# --- Moving --------------------------------------------------------------------------------------------

func _to(tw: Tween, what: String, goal: float, time: float, how := Tween.TRANS_SINE) -> PropertyTweener:
	return tw.tween_property(self, "_pose:" + what, goal, time).set_trans(how).set_ease(Tween.EASE_OUT if how != Tween.TRANS_SINE else Tween.EASE_IN_OUT)

## A fresh reaction, from whatever pose she was in.
func _start() -> Tween:
	if _busy:
		_busy.kill()
	_stamp.visible = false
	_busy = create_tween()
	return _busy

func _rest(tw: Tween, time := 0.45) -> void:
	tw.tween_interval(0.01)
	for what in _pose:
		_to(tw.parallel(), what, 0.0, time)

func act(what: String) -> void:
	if not is_inside_tree():
		return
	var was_asleep := asleep
	asleep = false
	var tw := _start()
	match what:
		"buy": _do_stamp(tw)
		"poor":        # over the glasses, for a long moment
			_to(tw, "nod", 0.34, 0.35)
			_to(tw.parallel(), "slip", 0.12, 0.35)
			_to(tw.parallel(), "brow", 1.0, 0.25)
			_to(tw.parallel(), "lid", 0.22, 0.3)
			tw.tween_interval(1.7)
			_rest(tw)
		"hide":
			_to(tw, "squash", 0.18, 0.1)
			_to(tw, "sink", -2.1, 0.22)
			_to(tw.parallel(), "squash", 0.0, 0.2)
		"peek":
			_pose.sink = -2.1
			_to(tw, "sink", -1.12, 0.5, Tween.TRANS_BACK)
			_to(tw, "yaw", 0.35, 0.3)
			_to(tw, "yaw", -0.3, 0.45)
			tw.tween_interval(0.25)
			_rest(tw, 0.5)
		"rare": _do_glasses(tw)
		"wake":
			_pose.lid = 0.0
			_to(tw, "hop", 0.5, 0.13, Tween.TRANS_QUAD)
			_to(tw.parallel(), "wing_l", 1.5, 0.12)
			_to(tw.parallel(), "wing_r", 1.5, 0.12)
			_to(tw.parallel(), "brow", -1.0, 0.1)
			_to(tw.parallel(), "nod", -0.15, 0.1)
			_to(tw, "hop", 0.0, 0.16, Tween.TRANS_BOUNCE)
			tw.tween_interval(0.35)
			_rest(tw)
		"look":        # the head goes over to one side, as owls do
			_to(tw, "tilt", 0.55 if randf() < 0.5 else -0.55, 0.4, Tween.TRANS_BACK)
			_to(tw.parallel(), "brow", -0.4, 0.3)
			tw.tween_interval(1.1)
			_rest(tw)
		"fix":         # pushes the glasses up, which never helps
			_to(tw, "wing_l", 2.35, 0.35)
			_to(tw.parallel(), "nod", 0.08, 0.3)
			_to(tw, "slip", -0.04, 0.16)
			_to(tw, "slip", 0.0, 0.2)
			_rest(tw, 0.4)
		_:
			_to(tw, "nod", 0.1, 0.18)
			_to(tw, "nod", 0.0, 0.25)
			if was_asleep:
				_rest(tw)

func _do_stamp(tw: Tween) -> void:
	_stamp.visible = true
	_to(tw, "wing_r", 1.25, 0.22, Tween.TRANS_BACK)
	_to(tw.parallel(), "yaw", -0.3, 0.2)
	_to(tw.parallel(), "nod", 0.12, 0.2)
	_to(tw, "wing_r", 0.35, 0.09, Tween.TRANS_QUAD)
	_to(tw.parallel(), "squash", 0.12, 0.09)
	tw.tween_callback(func(): stamped.emit())
	_to(tw, "squash", 0.0, 0.2)
	tw.tween_interval(0.15)
	tw.tween_callback(func(): _stamp.visible = false)
	# And a proud hoot: chest out, chin up.
	_to(tw, "wing_r", 0.0, 0.2)
	_to(tw.parallel(), "nod", -0.22, 0.25)
	_to(tw.parallel(), "yaw", 0.0, 0.25)
	_to(tw.parallel(), "squash", -0.1, 0.25)
	_to(tw.parallel(), "lid", 0.75, 0.25)
	tw.tween_interval(0.7)
	_rest(tw)

signal stamped

func _do_glasses(tw: Tween) -> void:
	_to(tw, "hop", 0.22, 0.12, Tween.TRANS_QUAD)
	_to(tw.parallel(), "brow", -1.0, 0.1)
	_to(tw, "hop", 0.0, 0.14, Tween.TRANS_BOUNCE)
	_to(tw, "nod", 0.2, 0.15)
	_to(tw, "slip", 1.0, 0.42, Tween.TRANS_BOUNCE)
	tw.tween_callback(func(): glasses_down.emit())
	_to(tw.parallel(), "lid", 0.35, 0.3)              # squinting without them
	_to(tw, "yaw", 0.3, 0.3)
	_to(tw, "yaw", -0.3, 0.4)
	tw.tween_interval(0.5)
	_to(tw, "wing_l", 1.9, 0.3)
	_to(tw.parallel(), "slip", 0.0, 0.35)
	_to(tw.parallel(), "lid", 0.0, 0.3)
	_to(tw.parallel(), "yaw", 0.0, 0.3)
	_rest(tw)

func fall_asleep() -> void:
	if asleep:
		return
	asleep = true
	var tw := _start()
	_to(tw, "lid", 0.6, 1.2)
	_to(tw.parallel(), "nod", 0.2, 1.2)
	_to(tw, "lid", 0.3, 0.3)
	_to(tw, "lid", 1.0, 1.4)
	_to(tw.parallel(), "nod", 0.42, 1.6)
	_to(tw.parallel(), "tilt", 0.18, 1.6)
	_to(tw.parallel(), "slip", 0.1, 1.6)
	_to(tw.parallel(), "squash", 0.06, 1.6)

func is_busy() -> bool: return _busy != null and _busy.is_running()

func head_spot() -> Vector3: return _head.global_position + Vector3(0, 0.78, 0)

func _process(delta: float) -> void:
	_time += delta
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(2.2, 5.5)
	var p := _pose
	var breath := sin(_time * (0.9 if asleep else 1.7)) * (0.022 if asleep else 0.012)
	_all.position.y = p.sink + p.hop
	var s: float = p.squash - breath
	_all.scale = Vector3(1.0 + s * 0.5, 1.0 - s, 1.0 + s * 0.5)
	var calm := 0.0 if asleep else 1.0
	_head.rotation = Vector3(p.nod - watching.y * 0.10 * calm + breath, p.yaw + watching.x * 0.32 * calm, p.tilt)
	var shut := maxf(p.lid, maxf(drowsy * 0.55, 1.0 if _blink < 0.13 else 0.0))
	for lid in _lids:
		lid.scale.y = maxf(shut, 0.02)
		lid.visible = shut > 0.03
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		# Grumpy by nature: the brows always lean in a little.
		_brows[i].rotation.z = side * (0.28 + p.brow * 0.24)
		_brows[i].position.y = 0.475 - p.brow * 0.045
		var out := -0.32 if i == 1 and _stamp.visible else 0.35       # a stamp lands in front of her
		_wings[i].rotation.z = side * (0.06 + p["wing_l" if i == 0 else "wing_r"] * out - breath)
		_wings[i].rotation.x = -p["wing_l" if i == 0 else "wing_r"]
	# Crooked on the beak; all the way down, they lie on the counter.
	_glasses.position = Vector3(0.01, 0.19, 0.665).lerp(_on_counter() if p.slip > 0.2 else Vector3(0.06, -0.5, 1.0), p.slip)
	_glasses.rotation = Vector3(-0.06 - p.slip * 0.75, p.slip * 0.3, 0.1 - p.slip * 0.12)
	var wind := 0.10 if asleep else lerpf(1.0, 0.12, drowsy)
	if asleep:                                        # it catches now and then
		wind *= maxf(0.0, sin(_time * 0.9)) * 2.0
	_key.get_node("Spin").rotate_object_local(Vector3.BACK, delta * 1.9 * wind)

## Where dropped glasses land, in front of her money, seen from what they hang on.
func _on_counter() -> Vector3:
	var hangs: Node3D = _glasses.get_parent()
	return hangs.global_transform.affine_inverse() * (get_parent() as Node3D).to_global(Vector3(-4.3, ShopStall.COUNTER + 0.24, 1.85))
