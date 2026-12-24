class_name Iris
extends CanvasLayer
## Cartoon circle wipe between screens. It closes over the old one, stays shut while the new one loads
## (with the name of the place and a tip, if there is something to wait for), and opens again.
##   Iris.travel(tree, "res://scenes/lobby.tscn")     instead of change_scene_to_file
##   Iris.open_on(scene, what_to_wait_for, "Name")    in _ready of every screen
##   Iris.melt(node)                                  right before a change inside one screen: the old picture fades

const SHUT := 0.3              ## seconds
const TIP_STAYS := 3.2         ## a tip can be read this long, even when loading was quick

static var _now: Iris          ## the one on the screen

var _rect := ColorRect.new()
var _mat := ShaderMaterial.new()
var _open := 1.2
var _going := ""               ## the scene it is about to enter
var _turn := 0                 ## counts openings, so an old one doesn't finish after a new one began
var _tween: Tween
var _sign: Label
var _tip: Control
var _tip_since := 0

static func travel(tree: SceneTree, path: String, sign := "", tip := false) -> void:
	if DisplayServer.get_name() == "headless":
		tree.change_scene_to_file(path)
		return
	var iris := _get_one(tree.root)
	var under_way := iris._going != ""
	iris._going = path
	iris._turn += 1
	if not under_way:
		iris._shut(tree, sign, tip)

## `first` may be something to wait for behind the closed iris. `sign` is the name of the place:
## it is there while things load and stays for a moment.
static func open_on(scene: Node, first := Callable(), sign := "") -> void:
	var iris := _get_one(scene)
	if iris._going != "":
		return      # already on the way to somewhere else
	iris._turn += 1
	var turn := iris._turn
	iris._stop()
	iris._set_open(0.0)
	if sign != "":
		iris._show_sign(sign)
	if first.is_valid():
		await first.call()
		if not is_instance_valid(iris) or iris._turn != turn:
			return
	iris._reveal()

static func melt(node: Node) -> void:
	if DisplayServer.get_name() == "headless" or not node.is_inside_tree():
		return
	var picture := TextureRect.new()
	picture.texture = ImageTexture.create_from_image(node.get_viewport().get_texture().get_image())
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 49
	layer.add_child(picture)
	node.get_tree().root.add_child.call_deferred(layer)
	layer.ready.connect(func():
		var tw := layer.create_tween()
		tw.tween_property(picture, "modulate:a", 0.0, 0.28).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(layer.queue_free))

static func _get_one(parent: Node) -> Iris:
	if is_instance_valid(_now) and not _now.is_queued_for_deletion():
		if parent is Window and _now.get_parent() != parent:
			_now.reparent(parent)      # it must live longer than the screen it opened on
		return _now
	_now = Iris.new()
	parent.add_child(_now)
	return _now

func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect.color = UiKit.INK
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = preload("res://shaders/iris.gdshader")
	_rect.material = _mat
	add_child(_rect)
	_set_open(1.2)

func _ready() -> void:
	_rect.resized.connect(_fit)
	_fit()

func _fit() -> void: _mat.set_shader_parameter("aspect", _rect.size.x / maxf(_rect.size.y, 1.0))

func _set_open(part: float) -> void:
	_open = part
	_mat.set_shader_parameter("open", part)

## Half the diagonal of the screen, where the height is 1.
func _wide_open() -> float: return Vector2(_rect.size.x / maxf(_rect.size.y, 1.0), 1.0).length() / 2.0 + 0.05

func _stop() -> void:
	if _tween:
		_tween.kill()

func _fresh_tween() -> Tween:
	_stop()
	_tween = create_tween().set_ignore_time_scale(true)
	return _tween

func _shut(tree: SceneTree, sign: String, tip: bool) -> void:
	# The old screen stands still, so nothing can happen there any more.
	if tree.current_scene:
		tree.current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	_leave_words(0.1)
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := _fresh_tween()
	tw.tween_method(_set_open, minf(_open, _wide_open()), 0.0, SHUT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if sign != "":
		_show_sign(sign)
	if tip:
		_show_tip()
	for i in 2:      # loading stops the picture, so what it says must be on the screen by then
		await tree.process_frame
	var path := _going
	_going = ""
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var turn := _turn
	tree.change_scene_to_file(path)
	await tree.scene_changed
	await tree.process_frame
	if _turn == turn:      # a screen without an iris of its own
		_reveal()

func _reveal() -> void:
	var tw := _fresh_tween()
	tw.tween_interval(0.1)
	tw.tween_method(_set_open, 0.0, _wide_open(), 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if _sign:
		tw.tween_interval(0.9)
		tw.tween_property(_sign, "modulate:a", 0.0, 0.5)
	if _tip:
		var left := TIP_STAYS - (Time.get_ticks_msec() - _tip_since) / 1000.0 - (2.25 if _sign else 0.85)
		tw.tween_interval(maxf(left, 0.01))
		tw.tween_property(_tip, "modulate:a", 0.0, 0.3)
	tw.tween_callback(queue_free)

func _leave_words(seconds: float) -> void:
	for words: Control in [_sign, _tip]:
		if words:
			var tw := words.create_tween()
			tw.tween_property(words, "modulate:a", 0.0, seconds)
			tw.tween_callback(words.queue_free)
	_sign = null
	_tip = null

func _show_sign(text: String) -> void:
	if _sign:
		_sign.text = text
		return
	_sign = _add_sign(self, text)

static func _add_sign(layer: CanvasLayer, text: String) -> Label:
	var words := UiKit.sign_text(text, 52, UiKit.GOLD)
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.anchor_top = 0.4      # below the toy in the middle: the signs to read stand above it
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(words)
	return words

func _show_tip() -> void:
	_tip = Tips.note(Tips.pick(Net.mission.get("world", "")), minf(_rect.size.x - 48.0, 560.0))
	_tip_since = Time.get_ticks_msec()
	add_child(_tip)
