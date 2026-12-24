class_name Cinema
extends CanvasLayer
## A short film inside the game: black bars, a camera of its own, name cards and spoken lines.
## Only looks, on this PC by itself. Whoever starts it decides what the game does meanwhile.
##   var film := Cinema.play(world, [
##       {"from": [Vector3(0, 6, 12), Vector3(0, 1, 0), 40.0], "to": [Vector3(0, 3, 7), Vector3(0, 2, 0), 32.0], "time": 2.0},
##       {"time": 1.6, "card": ["Clawdia", "She never lets go"], "say": ["Tic", "Oh dear."], "do": func(): boss.roar()}])
##   var skipped: bool = await film.done
## A shot without "from" goes on from where the last one ended; without "to" it stands still.
## [place, what it looks at, field of view]. "follow": a Callable that returns such a view for k = 0..1.

signal done(skipped: bool)

const BAR := 0.11             ## each black bar, as a share of the screen's height
const IN := 0.35
const PATIENCE := 0.5         ## seconds before a press skips, so a fight's last click doesn't
const SKIPS := ["attack", "dodge", "pause", "ui_accept", "ui_cancel"]

static var running: Cinema    ## the one on screen, or null

var can_skip := true          ## guests in a party may have to wait for the host, see `skip_asked`
var skip_asked := Callable()  ## if set, a press calls this instead of ending the film

var _shots: Array
var _hud: CanvasLayer         ## the mission's display steps aside
var _camera := Camera3D.new()
var _before: Camera3D
var _shot := -1
var _time := 0.0              ## of this shot, in real seconds
var _all := 0.0
var _from: Array
var _to: Array
var _bars := 0.0
var _ending := false
var _drawn := Control.new()
var _card := Label.new()
var _under := Label.new()
var _line := Label.new()
var _hint := Label.new()

static func play(host: Node, shots: Array) -> Cinema:
	if is_instance_valid(running):
		running.finish(true)
	var film := Cinema.new()
	film._shots = shots
	running = film
	host.add_child(film)
	return film

## "full", "short" or "off", from the settings. Films that tell nothing new should ask first.
static func wanted() -> String: return Settings.get_value("scenes")

static func is_on() -> bool: return is_instance_valid(running) and not running._ending

func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_before = get_viewport().get_camera_3d()
	if _before:
		_from = [_before.global_position, _before.global_position - _before.global_basis.z * 10.0, _before.fov]
	else:
		_from = [Vector3(0, 5, 10), Vector3.ZERO, 40.0]
	_to = _from
	add_child(_camera)
	_camera.far = 300.0
	_aim(_from)
	_camera.make_current()
	if Net.world and Net.world.hud and Net.world.hud.visible:
		_hud = Net.world.hud
		_hud.visible = false
	_drawn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawn.draw.connect(_draw_bars)
	add_child(_drawn)
	for one: Array in [[_card, 64, UiKit.title_font(), Color("ffd257")], [_under, 26, UiKit.text_font(), UiKit.CREAM], [_line, Settings.subtitle_size(26), UiKit.text_font(), Color.WHITE], [_hint, 18, UiKit.text_font(), Color(1, 1, 1, 0.75)]]:
		var label: Label = one[0]
		label.add_theme_font_size_override("font_size", one[1])
		label.add_theme_font_override("font", one[2])
		label.add_theme_color_override("font_color", one[3])
		label.add_theme_color_override("font_outline_color", UiKit.INK)
		label.add_theme_constant_override("outline_size", 14 if label == _card else 8)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_drawn.add_child(label)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.text = tr("Press to skip") if can_skip else ""
	_next()

func _next() -> void:
	_shot += 1
	_time = 0.0
	if _shot >= _shots.size():
		finish(false)
		return
	var shot: Dictionary = _shots[_shot]
	_from = shot.get("from", _to)
	_to = shot.get("to", _from)
	var card: Array = shot.get("card", [])
	_card.text = tr(card[0]) if card else ""
	_under.text = tr(card[1]) if card.size() > 1 else ""
	var said: Array = shot.get("say", [])
	_line.text = "" if said.is_empty() else tr(said[1]) if said[0] == "" else "%s: %s" % [tr(said[0]), tr(said[1])]
	if shot.has("do"):
		shot.do.call()

func _process(delta: float) -> void:
	delta = minf(delta / Engine.time_scale, 0.1)      # slow motion slows the world, not the film
	_all += delta
	_bars = move_toward(_bars, 0.0 if _ending else 1.0, delta / IN)
	_place_words()
	_drawn.queue_redraw()
	if _ending:
		if _bars <= 0.0:
			queue_free()
		return
	_time += delta
	var shot: Dictionary = _shots[_shot]
	var k := clampf(_time / maxf(shot.get("time", 2.0), 0.01), 0.0, 1.0)
	var soft := smoothstep(0.0, 1.0, k)
	if shot.has("follow"):
		_to = shot.follow.call(k)
		_aim(_to)
	else:
		_aim([_from[0].lerp(_to[0], soft), _from[1].lerp(_to[1], soft), lerpf(_from[2], _to[2], soft)])
	var come := smoothstep(0.0, 0.25, _time)
	_card.modulate.a = come
	_under.modulate.a = smoothstep(0.15, 0.4, _time)
	_line.modulate.a = come
	_hint.modulate.a = smoothstep(PATIENCE, PATIENCE + 0.5, _all)
	if k >= 1.0:
		_next()

func _aim(view: Array) -> void:
	_camera.global_position = view[0]
	if view[0].distance_to(view[1]) > 0.01:
		_camera.look_at(view[1])
	_camera.fov = view[2]
	RenderingServer.global_shader_parameter_set("bend_center", view[1])

func _input(event: InputEvent) -> void:
	if _ending or _all < PATIENCE or event.is_echo():
		return
	if SKIPS.any(func(a): return InputMap.has_action(a) and event.is_action_pressed(a)) or (event is InputEventScreenTouch and event.pressed):
		get_viewport().set_input_as_handled()
		if skip_asked.is_valid():
			skip_asked.call()
		elif can_skip:
			finish(true)

## Gives the picture back to the game. Safe to call twice.
func finish(skipped: bool) -> void:
	if _ending:
		return
	_ending = true
	for label: Label in [_card, _under, _line, _hint]:
		label.text = ""
	if is_instance_valid(_before) and _before.is_inside_tree():
		_before.make_current()
	if is_instance_valid(_hud):
		_hud.visible = true
	if running == self:
		running = null
	done.emit(skipped)

## The world may go away in the middle of a film.
func _exit_tree() -> void:
	if not _ending:
		finish(true)

func _place_words() -> void:
	var size := _drawn.size
	var wide := minf(size.x * 0.86, 1100.0)
	var left := (size.x - wide) / 2.0
	var bar := size.y * BAR
	_put(_card, Rect2(left, size.y * 0.62, wide, 80))
	_put(_under, Rect2(left, size.y * 0.62 + 78, wide, 36))
	var tall := Settings.subtitle_size(70)
	_put(_line, Rect2(left, size.y - bar - 8 - tall, wide, tall))
	_put(_hint, Rect2(size.x - 324, size.y - bar / 2.0 - 13, 300, 26))

func _put(label: Label, spot: Rect2) -> void:
	label.position = spot.position
	label.size = spot.size

func _draw_bars() -> void:
	var size := _drawn.size
	var bar := size.y * BAR * smoothstep(0.0, 1.0, _bars)
	_drawn.draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
	_drawn.draw_rect(Rect2(0, size.y - bar, size.x, bar), Color.BLACK)
