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
## "side": -1.0 puts the card on the left half and 1.0 on the right, beside whoever it is about.
## "keep": a FilmBody that must stay whole in the picture, between the bars and beside the words; the camera
## makes room for it, see FilmFrame. {"keep": FilmBody.new([boss], true)} is a close-up of the face.
## "inside": [middle, metres] the camera doesn't go further away than this; it opens its lens instead.
## "ease": false moves at one speed instead of starting and stopping softly.
## Set right after play(): `hold` for a press that must last (people hammer the attack button when a
## fight ends), `vote` if the whole party watches and decides, `hint` for other words in the corner.

signal done(skipped: bool)

const TAGS := 1 << 19         ## the layer of signs that hang in the game's world; no film shows them
const BAR := 0.11             ## each black bar, as a share of the screen's height
const IN := 0.35
const PATIENCE := 0.5         ## seconds before a press skips, so a fight's last click doesn't
const SKIPS := ["attack", "dodge", "pause", "ui_accept", "ui_cancel"]

static var running: Cinema    ## the one on screen, or null

var can_skip := true
var skip_asked := Callable()  ## if set, a press calls this instead of ending the film
var vote: SkipVote:           ## if set, a press is a vote, and the vote has its own sign in the corner
	set(value):
		vote = value
		skip_asked = value.press
		hint = "Hold to skip"
var hold := 0.0               ## seconds a press must last to skip; 0 = a tap will do
var waits := false           ## stands still while the window is in the background, see StoryScenes.alone
var hint := "Press to skip"   ## "" for none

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
var _frame := FilmFrame.new()
var view: Array               ## where the film would like its camera, before anybody needed more room
var step := 0.0               ## how long the last frame took, in the film's own time
var shown := -1               ## the shot in the picture
var cuts := 0
var _drawn := Control.new()
var _card := Label.new()
var _under := Label.new()
var _line := Label.new()
var _hint := Label.new()
var _held := -1.0             ## how long the press has lasted, or -1
var _held_by := ""            ## the action that is held, "touch" for a finger
var _shake := 0.0
var _away := false            ## the player is looking at another window
var _paused := false
var dim := 0.0               ## 0..1, how much of the light in the picture is gone
var to_results := false      ## the results come next, so the HUD must not flash up in between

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
	_camera.cull_mask &= ~TAGS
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
	_next()

func _next() -> void:
	_shot += 1
	_time = 0.0
	if _shot >= _shots.size():
		finish(false)
		return
	var shot: Dictionary = _shots[_shot]
	if shot.has("from") or shot.has("follow"):
		_frame.cut()
	_from = shot.get("from", _to)
	_to = shot.get("to", _from)
	var card: Array = shot.get("card", [])
	_card.text = tr(card[0]) if card else ""
	_under.text = tr(card[1]) if card.size() > 1 else ""
	var said: Array = shot.get("say", [])
	_line.text = "" if said.is_empty() else tr(said[1]) if said[0] == "" else "%s: %s" % [tr(said[0]), tr(said[1])]
	if shot.has("do"):
		shot.do.call()

## Whoever comes back sees the rest, and the click that brought them back skips nothing.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT: _away = true
		NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_IN: _come_back()

func _come_back() -> void:
	if _away:
		_away = false
		_all = 0.0
		_held = -1.0

## Alone nothing else needs to go on meanwhile; with a party only the film waits.
func _pause(on: bool) -> void:
	if on == _paused:
		return
	_paused = on
	if not on or not Net.active:
		get_tree().paused = on

func _process(delta: float) -> void:
	_pause(waits and _away and not _ending)
	if _paused:
		return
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
		_aim(_to, delta)
	else:
		if not shot.get("ease", true):
			soft = k
		var look: Vector3 = _from[1].lerp(_to[1], soft)
		_aim([_from[0].lerp(_to[0], soft) if shot.has("from") else look + _around(_from[0] - _from[1], _to[0] - _to[1], soft), look, lerpf(_from[2], _to[2], soft)], delta)
	_tremble(delta)
	_count_hold(delta)
	if _ending:
		return
	var come := smoothstep(0.0, 0.25, _time)
	_card.modulate.a = come
	_under.modulate.a = smoothstep(0.15, 0.4, _time)
	_line.modulate.a = come
	_hint.text = tr(hint) if can_skip and not (vote and vote.is_shared()) else ""
	_hint.modulate.a = smoothstep(PATIENCE, PATIENCE + 0.5, _all)
	if k >= 1.0:
		_next()

## From wherever the game's camera was: around what it looks at. The straight way could lead through a boss.
static func _around(a: Vector3, b: Vector3, k: float) -> Vector3:
	var turn := lerp_angle(atan2(a.x, a.z), atan2(b.x, b.z), k)
	var out := lerpf(Vector2(a.x, a.z).length(), Vector2(b.x, b.z).length(), k)
	return Vector3(sin(turn) * out, lerpf(a.y, b.y, k), cos(turn) * out)

func _aim(to: Array, delta := 0.0) -> void:
	view = to
	shown = _shot
	step = delta
	cuts += int(_frame.is_cut())
	var seen := view
	if _shot >= 0 and _shot < _shots.size():
		var shot: Dictionary = _shots[_shot]
		var body: FilmBody = shot.get("keep")
		seen = _frame.follow(view, body.now() if body and body.is_there() else [], free_area(_drawn.size, shot), _drawn.size, delta, shot.get("inside", []))
	_camera.global_position = seen[0]
	if seen[0].distance_to(seen[1]) > 0.01:
		_camera.look_at(seen[1])
	_camera.fov = seen[2]
	RenderingServer.global_shader_parameter_set("bend_center", view[1])

## A jolt of the film's own camera.
func shake(amount: float) -> void: _shake = maxf(_shake, amount)

func _tremble(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 1.4)
	_camera.h_offset = randf_range(-1, 1) * _shake
	_camera.v_offset = randf_range(-1, 1) * _shake

func _input(event: InputEvent) -> void:
	_come_back()      # some desktops forget to say that the window is in front again
	if _ending or event is InputEventMouseMotion or event is InputEventJoypadMotion or event is InputEventScreenDrag:
		return
	var screen := get_viewport()      # the last vote may end more than the film
	if vote and vote.hears(event):
		_held = -1.0
		screen.set_input_as_handled()
		return
	var by := "touch" if event is InputEventScreenTouch else ""
	for action in SKIPS:
		if InputMap.has_action(action) and event.is_action(action):
			by = action
	if not event.is_pressed():      # letting go is everybody's business, or a button stays stuck
		if by == _held_by:
			_held = -1.0
		return
	get_viewport().set_input_as_handled()      # nothing behind the film hears it
	if by != "" and _all >= PATIENCE and not event.is_echo():
		_held = 0.0
		_held_by = by
		_count_hold(0.0)

func _count_hold(delta: float) -> void:
	if _held < 0.0:
		return
	_held += delta
	if _held < hold:
		return
	_held = -1.0
	if skip_asked.is_valid():
		skip_asked.call()
	elif can_skip:
		finish(true)

## Gives the picture back to the game. Safe to call twice.
func finish(skipped: bool) -> void:
	if _ending:
		return
	_ending = true
	_pause(false)
	for label: Label in [_card, _under, _line, _hint]:
		label.text = ""
	if is_instance_valid(_before) and _before.is_inside_tree():
		_before.make_current()
	if is_instance_valid(_hud):
		if to_results: _hud.clear_away()
		_hud.visible = true
	if running == self:
		running = null
	done.emit(skipped)

## The world may go away in the middle of a film.
func _exit_tree() -> void:
	if not _ending:
		finish(true)

## What neither the bars nor the words of this shot cover, on a screen of this size.
func free_area(size: Vector2, shot: Dictionary) -> Rect2:
	var bar := size.y * BAR
	var out := Rect2(0, bar, size.x, size.y - 2.0 * bar)
	if shot.has("say"):
		out.size.y -= 8.0 + Settings.subtitle_size(70)
	if shot.has("card"):
		var side: float = shot.get("side", 0.0)
		if side == 0.0:
			out.end.y = minf(out.end.y, size.y * 0.68)
		else:
			out = Rect2(size.x * 0.48 if side < 0.0 else 0.0, out.position.y, size.x * 0.52, out.size.y)
	return out

func _place_words() -> void:
	var size := _drawn.size
	var wide := minf(size.x * 0.86, 1100.0)
	var left := (size.x - wide) / 2.0
	var bar := size.y * BAR
	var side: float = _shots[mini(_shot, _shots.size() - 1)].get("side", 0.0) if _shots else 0.0
	if side == 0.0:
		_put(_card, Rect2(left, size.y * 0.68, wide, 80))
		_put(_under, Rect2(left, size.y * 0.68 + 78, wide, 36))
	else:      # a long name breaks into two lines and grows upwards
		var half := size.x * 0.42
		var from := size.x * (0.05 if side < 0.0 else 0.53)
		_put(_card, Rect2(from, size.y * 0.5 - 170, half, 170))
		_put(_under, Rect2(from, size.y * 0.5 + 8, half, 90))
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if side == 0.0 else VERTICAL_ALIGNMENT_BOTTOM
	var tall := Settings.subtitle_size(70)
	_put(_line, Rect2(left, size.y - bar - 8 - tall, wide, tall))
	_put(_hint, Rect2(size.x - 424, size.y - bar / 2.0 - 13, 400, 26))

func _put(label: Label, spot: Rect2) -> void:
	label.position = spot.position
	label.size = spot.size

func _draw_bars() -> void:
	var size := _drawn.size
	var bar := size.y * BAR * smoothstep(0.0, 1.0, _bars)
	if dim > 0.0 and not _ending:
		_drawn.draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.12, dim))
	_drawn.draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
	_drawn.draw_rect(Rect2(0, size.y - bar, size.x, bar), Color.BLACK)
	if _held > 0.0 and hold > 0.0:      # fills up under the hint
		var part := clampf(_held / hold, 0.0, 1.0)
		_drawn.draw_rect(Rect2(size.x - 24 - 140 * part, size.y - 9, 140 * part, 4), UiKit.GOLD)
