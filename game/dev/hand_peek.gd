extends Node
## Development only: somebody who thinks slowly plays the real game from the title screen, with real keys and
## a real mouse. The whole game stands still until the next moves arrive, and answers with one picture.
##   LIMIT=5400 tools/peek --fixed-fps 30 res://dev/hand_peek.tscn -- --autopilot= --port=N --dir=/abs/dir --diary=/abs/dir/diary.jsonl [--portuguese] [--class=tinker --level=8]
##   tools/sim/hand /abs/dir "hold w,d 0.8; click 480 300"     one turn; see there for all moves
## Pictures are 960x540, and so are the places of the pointer.
## With --text it answers in words (view_N.txt) instead: the same things a person sees on the screen, nothing
## else. That needs no graphics card, so it also runs with tools/run --headless. More moves then:
##   go north 0.8      fight 1.0 (nearest foe)      flee 0.6 (away from the danger or the nearest foe)
##   goal 1.5 (walk to the goal)      press Start (the button with these words)

const WIDE := 960.0
const LONGEST := 4.0           ## seconds one turn may take

var _dir := ""
var _turn := 0
var _place := Vector2.ZERO    ## of the pointer, in the window; without a screen nobody else knows
var _text := false
var _before := {}              ## what was true a turn ago, to say what changed
var _heard: Array[String] = []

func _ready() -> void:
	var cls := ""
	var level := 1
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--dir="): _dir = value
		elif arg == "--text": _text = true
		elif arg.begins_with("--class="): cls = value
		elif arg.begins_with("--level="): level = int(value)
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--portuguese" in OS.get_cmdline_user_args():
		Settings.set_value("language", "pt_BR")
	if cls == "":
		Profile.account.characters[0] = null
	else:
		Profile.data = Profile.fresh(cls, "Pip")
		Profile.data.level = level
		Profile.account.characters[0] = Profile.data
	Profile.account.scenes = []
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _pass(3.0)
	while true:
		await _show()
		for move in _next_moves():
			await _do(move)

## Stops everything until somebody has decided.
func _next_moves() -> PackedStringArray:
	var file := _dir + "/in_%d.txt" % _turn
	while not FileAccess.file_exists(file):
		OS.delay_msec(20)
	return FileAccess.get_file_as_string(file).strip_edges().split(";", false)

func _show() -> void:
	if _text:
		await get_tree().process_frame
		_turn += 1
		FileAccess.open(_dir + "/view_%d.txt" % _turn, FileAccess.WRITE).store_string(_tell())
		FileAccess.open(_dir + "/ready_%d" % _turn, FileAccess.WRITE).store_string("ok")
		return
	await RenderingServer.frame_post_draw
	_turn += 1
	var picture := get_viewport().get_texture().get_image()
	picture.resize(int(WIDE), int(WIDE * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
	picture.save_jpg(_dir + "/view_%d.jpg" % _turn, 0.82)
	FileAccess.open(_dir + "/ready_%d" % _turn, FileAccess.WRITE).store_string("ok")

func _pass(seconds: float) -> void:
	for i in maxi(roundi(seconds * 30.0), 1):
		await get_tree().process_frame

func _do(move: String) -> void:
	var words := move.strip_edges().split(" ", false)
	if words.is_empty():
		return
	match words[0].to_lower():
		"go": if words.size() > 1: await _walk(func(): return WAYS.get(words[1].to_lower(), Vector2.ZERO), _long(words, 2, 0.6))
		"goal": await _walk(func():
			var goal: Variant = Net.world.mission.state.get("goal") if Net.world else null
			return _toward(_next_step(goal)) if goal is Vector3 else Vector2.ZERO, _long(words, 1, 1.0))
		"fight": await _fight(_long(words, 1, 0.8))
		"flee": await _walk(_flee_way, _long(words, 1, 0.6))
		"press": await _press_button(move.strip_edges().substr(6).strip_edges())
		"wait": await _pass(minf(float(words[1]) if words.size() > 1 else 1.0, LONGEST))
		"point": if words.size() > 2: await _point(Vector2(float(words[1]), float(words[2])))
		"click", "rclick":
			if words.size() > 2:
				await _point(Vector2(float(words[1]), float(words[2])))
			var button := MOUSE_BUTTON_RIGHT if words[0].to_lower() == "rclick" else MOUSE_BUTTON_LEFT
			_mouse(button, true)
			await _pass(0.07)
			_mouse(button, false)
			await _pass(0.1)
		"tap":
			for name in words.slice(1):
				_press(name, true)
				await _pass(0.07)
				_press(name, false)
				await _pass(0.07)
		"hold":
			var names := words[1].split(",", false) if words.size() > 1 else PackedStringArray()
			for name in names: _press(name, true)
			await _pass(minf(float(words[2]) if words.size() > 2 else 0.5, LONGEST))
			for name in names: _press(name, false)
			await _pass(0.04)
		"type":
			for letter in move.strip_edges().substr(5):
				_key(OS.find_keycode_from_string(letter.to_upper()), true, letter.unicode_at(0))
				_key(OS.find_keycode_from_string(letter.to_upper()), false)
				await _pass(0.04)
		_: print("HAND what is '%s'?" % move)

func _point(at: Vector2) -> void:
	var place := at * get_window().size.x / WIDE
	Input.warp_mouse(place)
	_place = place
	var e := InputEventMouseMotion.new()
	e.position = place
	e.global_position = place
	Input.parse_input_event(e)
	await _pass(0.07)

func _mouse(button: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = _place
	e.global_position = e.position
	e.button_mask = (1 << (button - 1)) as MouseButtonMask if down else 0 as MouseButtonMask
	Input.parse_input_event(e)

func _press(name: String, down: bool) -> void:
	match name.to_lower():
		"mouse": _mouse(MOUSE_BUTTON_LEFT, down)
		"rmouse": _mouse(MOUSE_BUTTON_RIGHT, down)
		"esc": _key(KEY_ESCAPE, down)
		_: _key(OS.find_keycode_from_string(name.capitalize()), down)

func _key(code: Key, down: bool, letter := 0) -> void:
	if code == KEY_NONE and letter == 0:
		return
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = letter
	e.pressed = down
	Input.parse_input_event(e)

# --- In words ------------------------------------------------------------------------------------------

const WAYS := {"north": Vector2(0, -1), "south": Vector2(0, 1), "east": Vector2(1, 0), "west": Vector2(-1, 0),
	"northeast": Vector2(0.7, -0.7), "northwest": Vector2(-0.7, -0.7), "southeast": Vector2(0.7, 0.7), "southwest": Vector2(-0.7, 0.7)}
const SEES := 16.0             ## metres; about what fits on the screen

func _long(words: PackedStringArray, at: int, usual: float) -> float:
	return minf(float(words[at]) if words.size() > at else usual, LONGEST)

func _me() -> Player: return Net.world.local_player() if Net.world and Net.world.realm else null

# A person sees bridges and edges, so this player is told, and keeps to the path when walking to the goal.

func _island_at(spot: Vector3) -> int:
	var plan: LevelPlan = Net.world.realm.plan
	for i in plan.islands.size():
		if plan.inside(i, spot, -0.3):
			return i
	return -1

func _edges() -> Array:
	var me := _me().global_position
	if _island_at(me) < 0:
		return ["on both sides of this bridge"]
	var out := []
	for way in WAYS:
		var to: Vector3 = Vector3(WAYS[way].x, 0, WAYS[way].y).normalized().rotated(Vector3.UP, GameCamera.YAW)
		for far in [1.0, 2.0, 3.0]:
			var spot: Vector3 = me + to * far
			if _island_at(spot) < 0 and not _on_bridge(spot):
				out.append("%d m %s" % [far, way])
				break
	return out

func _on_bridge(spot: Vector3) -> bool:
	return Net.world.realm.plan.bridges.any(func(b): return Geometry3D.get_closest_point_to_segment(spot * Vector3(1, 0, 1), b.from * Vector3(1, 0, 1), b.to * Vector3(1, 0, 1)).distance_to(spot * Vector3(1, 0, 1)) < LevelPlan.BRIDGE_HALF)

## The next place on the way: this island's bridge toward the goal, its far end, or the goal itself.
func _next_step(goal: Vector3) -> Vector3:
	var plan: LevelPlan = Net.world.realm.plan
	var me := _me().global_position
	var here := _island_at(me)
	var there := _island_at(goal)
	if there < 0:      # the goal lies on a bridge or a gate
		there = range(plan.islands.size()).reduce(func(a, b): return a if plan.islands[a].center.distance_to(goal) < plan.islands[b].center.distance_to(goal) else b)
	if here == there:
		return goal
	var away := {there: 0}      # how many bridges from each island to the goal
	for round_ in plan.islands.size():
		for b in plan.bridges:
			for pair in [[b.a, b.b], [b.b, b.a]]:
				if away.has(pair[0]) and not away.has(pair[1]):
					away[pair[1]] = away[pair[0]] + 1
	for b in plan.bridges:
		var onward: bool = away.get(b.a, 99) > away.get(b.b, 99)
		var near: Vector3 = b.from if onward else b.to
		var far: Vector3 = b.to if onward else b.from
		if here < 0 and _on_bridge(me) and Geometry3D.get_closest_point_to_segment(me * Vector3(1, 0, 1), near * Vector3(1, 0, 1), far * Vector3(1, 0, 1)).distance_to(me * Vector3(1, 0, 1)) < LevelPlan.BRIDGE_HALF:
			return far + (far - near).normalized() * 1.5
		if here == (b.a if onward else b.b) and away.get(b.b if onward else b.a, 99) == away.get(here, 99) - 1:
			return near if Vector2(me.x - near.x, me.z - near.z).length() > 0.9 else far
	return goal

## On the screen: x to the right, y down. North is up the screen.
func _toward(spot: Vector3) -> Vector2:
	var to := (spot - _me().global_position).rotated(Vector3.UP, -GameCamera.YAW)
	return Vector2(to.x, to.z)

func _where(spot: Vector3) -> String:
	var to := _toward(spot)
	if to.length() < 0.6:
		return "right here"
	var names := ["east", "southeast", "south", "southwest", "west", "northwest", "north", "northeast"]
	return "%.0f m %s" % [maxf(to.length(), 1.0), names[posmod(roundi(to.angle() / (PI / 4)), 8)]]

## Holds the direction keys, looking again every few frames where to go.
func _walk(way: Callable, seconds: float) -> void:
	for i in maxi(roundi(seconds * 30.0), 1):
		if _me():
			_lean(way.call())
		await get_tree().process_frame
	_lean(Vector2.ZERO)

func _lean(to: Vector2) -> void:
	to = to.normalized() if to.length() > 0.5 else Vector2.ZERO
	for pair in [["move_right", to.x], ["move_left", -to.x], ["move_down", to.y], ["move_up", -to.y]]:
		if pair[1] > 0.05: Input.action_press(pair[0], pair[1])
		else: Input.action_release(pair[0])

func _foes() -> Array:
	var me := _me()
	var out: Array = Net.world.enemies.values().filter(func(foe): return not foe.is_dead() and foe.global_position.distance_to(me.global_position) < SEES)
	out.sort_custom(func(a, b): return a.global_position.distance_to(me.global_position) < b.global_position.distance_to(me.global_position))
	return out

## Goes to the nearest foe and strikes, as somebody would who points at it and hammers the button.
func _fight(seconds: float) -> void:
	for i in maxi(roundi(seconds * 30.0), 1):
		var me := _me()
		var foes := _foes() if me else []
		if foes.is_empty() or me.is_down():
			break
		var to: Vector3 = (foes[0].global_position - me.global_position) * Vector3(1, 0, 1)
		var reach: float = 7.0 if me.moves[0].has("bolt") or Charge.is_bow(me.weapon) else 1.4 + foes[0].body_radius
		me.aim_override = to
		_lean(_toward(foes[0].global_position) if to.length() > reach else Vector2.ZERO)
		var turn := i % (34 if Charge.is_bow(me.weapon) else 10)
		if to.length() < reach + 1.5 and turn == 0: Autopilot.hold("attack", true)
		elif turn == (28 if Charge.is_bow(me.weapon) else 3): Autopilot.hold("attack", false)
		await get_tree().process_frame
	Autopilot.hold("attack", false)
	_lean(Vector2.ZERO)

func _marks() -> Array:
	return get_tree().get_nodes_in_group("foe_things").map(func(n): return n._mark if n is FoeMarble else n).filter(func(n): return n is FoeMark and is_instance_valid(n) and not n._done)

func _flee_way() -> Vector2:
	var at := _me().global_position
	for mark: FoeMark in _marks():
		if Diary.covers(mark, at):
			var p := mark.to_local(at)
			return _toward(at + mark.global_basis.x * (1.0 if p.x >= 0.0 else -1.0) * 2.0) if mark._shape == "lane" else -_toward(mark.global_position)
	var foes := _foes()
	return -_toward(foes[0].global_position) if foes else Vector2.ZERO

func _press_button(words: String) -> void:
	var all := _buttons()
	var exact := all.filter(func(b): return words.to_lower() in Array(b[0].to_lower().split(" / ")))      # "Play" is not "Playing as..."
	for one in exact + all:
		if one[0].to_lower().begins_with(words.to_lower().get_slice(" / ", 0)) and not one[2]:
			await _point(one[1])
			_mouse(MOUSE_BUTTON_LEFT, true)
			await _pass(0.07)
			_mouse(MOUSE_BUTTON_LEFT, false)
			await _pass(0.6)
			return
	_heard.append("There is no button \"%s\" that can be pressed." % words)

# What stands on the screen, read from what is drawn there.

func _tell() -> String:
	var out: Array[String] = ["Turn %d." % _turn]
	var now := {}
	var me := _me()
	if Cinema.is_on():
		out.append("A film is playing. It says: %s" % " / ".join([Cinema.running._card.text, Cinema.running._under.text, Cinema.running._line.text].filter(func(t): return t != "")))
	if me:
		now = {"hearts": roundi(me.hp), "coins": Profile.data.gold, "level": Profile.data.level}
		out.append("You are %s. Health %d of %d. Level %d. Coins %d." % ["WOUND DOWN (you can't move)" if me.is_down() else "standing", me.hp, me.max_hp, Profile.data.level, Profile.data.gold])
		out.append("Ultimate (R): %s. Gadgets: Q %s, E %s. Belt 1-4: %s." % ["READY" if me.ult >= 1.0 else "%d%% full" % (me.ult * 100), _wait_words(me.ability_wait[0]), _wait_words(me.ability_wait[1]), ", ".join(Profile.data.consumables.keys().map(func(id): return "%d %s" % [Profile.count(id), GameData.consumables()[id].name]))])
		for mark: FoeMark in _marks():
			var on := Diary.covers(mark, me.global_position)
			if on or mark.global_position.distance_to(me.global_position) < 9.0:
				out.append("%s a red %s on the ground %s." % ["DANGER, YOU STAND ON" if on else "Near you,", {"circle": "circle", "fan": "fan", "lane": "strip with arrows"}.get(mark._shape, "shape"), "" if on else _where(mark.global_position)])
		var ends := _edges()
		if ends:
			out.append("The ground ends: %s. Beyond it you fall and get hurt." % ", ".join(ends))
		var fell := int(Net.world.tally.of(Net.my_id(), "cliff"))
		if fell > int(_before.get("falls", fell)):
			out.append("YOU FELL OFF THE EDGE and were put back, hurt.")
		now.falls = fell
		var foes := _foes()
		for foe: Enemy in foes.slice(0, 8):
			out.append("Foe: %s, %s, health %d%%." % [_kind_name(foe), _where(foe.global_position), 100.0 * foe.hp / foe.max_hp])
		if foes.size() > 8:
			out.append("And %d more foes." % (foes.size() - 8))
		if foes.is_empty():
			out.append("No foes in sight.")
		var goal: Variant = Net.world.mission.state.get("goal")
		if goal is Vector3:
			out.append("The arrow points to the goal: %s." % _where(goal))
	var said := _words(get_tree().root)
	out.append("Written on the screen: " + " | ".join(said.slice(0, 40)))
	var buttons := _buttons()
	if buttons:
		out.append("Buttons: " + " | ".join(buttons.slice(0, 40).map(func(b): return "%s%s" % [b[0], " (switched off)" if b[2] else ""])))
	for key in now:
		if _before.has(key) and _before[key] != now[key]:
			out.append("Since last turn: %s %+d." % [key, now[key] - _before[key]])
	_before = now
	out.append_array(_heard)
	_heard.clear()
	return "\n".join(out)

func _wait_words(seconds: float) -> String: return "ready" if seconds <= 0.0 else "%d s" % ceili(seconds)

func _kind_name(foe: Enemy) -> String:
	return tr(foe.data.get("name", foe.kind)) + (" (BOSS)" if foe.kind == Net.world.realm.plan.world.boss else "")

func _on_screen(node: Control) -> bool:
	return node.is_visible_in_tree() and node.modulate.a > 0.2 and get_viewport().get_visible_rect().has_point(node.get_global_transform_with_canvas() * (node.size / 2))

func _words(node: Node, out: Array = []) -> Array:
	if node is CanvasItem and not node.is_visible_in_tree() or node is Button:
		return out
	if node is Label and node.text.strip_edges() != "" and node.text.length() > 1 and _on_screen(node) and not tr(node.text) in out:
		out.append(tr(node.text).replace("\n", " "))
	for child in node.get_children():
		_words(child, out)
	return out

## [words, place in the picture, switched off]. What lies on top comes first, and what it covers is left out.
func _buttons() -> Array:
	var out := []
	_collect(get_tree().root, out)
	return out

func _collect(node: Node, out: Array) -> void:
	if node is CanvasItem and not node.is_visible_in_tree():
		return
	if node is BaseButton and _on_screen(node):
		var words: Array = [tr(node.text)] if node is Button and node.text != "" else []
		_inside(node, words)
		var at: Vector2 = get_viewport().get_screen_transform() * node.get_global_transform_with_canvas() * (node.size / 2)
		var name := " / ".join(words) if words else tr(node.tooltip_text)
		if name != "" and node.focus_behavior_recursive != Control.FOCUS_BEHAVIOR_DISABLED:
			out.append([name.replace("\n", " "), at * WIDE / get_window().size.x, node.disabled])
	for child in node.get_children():
		_collect(child, out)

func _inside(node: Node, words: Array) -> void:
	for child in node.get_children():
		if child is Label and child.visible and child.text != "":
			words.append(tr(child.text))
		_inside(child, words)
