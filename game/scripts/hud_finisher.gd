class_name HudFinisher
extends Control
## The button of the Big Wind-Up beside the ultimate, and the call to join it in the middle. Neither
## exists while you play alone, or while it can't be done.

const SIZE := 76.0
const STEADY := 0.35         ## seconds it must be possible before the button shows, so it doesn't flicker

var world: Node
var sign_box := Control.new()      ## the call, on the frame of the HUD
var _icon := Control.new()
var _key := HudKeycap.new("together", 17)
var _steady := 0.0
var floor_at := 1e6         ## where the shelf with the gadgets begins
var _faces := {}             ## player id -> Portrait
var _call_by := 0
var _press_key := HudKeycap.new("together", 26)

func _init(the_world: Node) -> void:
	world = the_world
	custom_minimum_size = Vector2(SIZE, SIZE + 12)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.size = Vector2.ONE * SIZE
	_icon.draw.connect(_draw_icon)
	add_child(_icon)
	_key.position = Vector2(SIZE / 2.0 - _key.size.x / 2.0, SIZE - 13)
	add_child(_key)
	sign_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_box.visible = false
	sign_box.draw.connect(_draw_call)
	sign_box.add_child(_press_key)

func _process(delta: float) -> void:
	var can: bool = world.players.size() > 1 and world.finisher.offers()
	_steady = minf(_steady + delta, STEADY) if can else 0.0
	var on: bool = can and (_steady >= STEADY or not world.finisher.call_now.is_empty())
	if on and not visible:
		HudArt.bounce(_icon, 1.4)
	visible = on
	if on:
		_icon.queue_redraw()
	_show_call()

func _show_call() -> void:
	var open: Dictionary = world.finisher.call_now
	sign_box.visible = not open.is_empty()
	if open.is_empty():
		_call_by = 0
		return
	if _call_by != open.by:
		_call_by = open.by
		HudArt.bounce(sign_box, 1.15)
	for id in _faces.keys():
		if not world.players.has(id):
			_faces[id].queue_free()
			_faces.erase(id)
	for id: int in world.players:
		if not _faces.has(id):
			_faces[id] = Portrait.new(Net.players[id].loadout, GameData.SLOT_COLORS[Net.players[id].slot], 58.0)
			sign_box.add_child(_faces[id])
	_arrange(open)
	sign_box.queue_redraw()

## Who counts here: those who are in, and those who still could be.
func _guests(open: Dictionary) -> Array:
	return world.players.keys().filter(func(id): return id in open["in"] or (world.players[id].ult >= 1.0 and not world.players[id].is_down()))

func _arrange(open: Dictionary) -> void:
	var guests := _guests(open)
	var wide := maxf(guests.size() * 70.0 + 36.0, 330.0)
	var room := get_viewport_rect().size
	sign_box.size = Vector2(wide, 118)
	sign_box.pivot_offset = sign_box.size / 2.0
	sign_box.position = Vector2((room.x - wide) / 2.0, minf(room.y * 0.62, floor_at - sign_box.size.y - 14.0))
	if InputMode.is_touch():      # between the two thumbs
		sign_box.position.x = clampf((room.x - 110.0) / 2.0 - wide / 2.0, 0.0, room.x - wide)
		if visible: sign_box.position.x = maxf(minf(sign_box.position.x, position.x - wide - 10.0), 0.0)
	for id: int in _faces:
		var face: Portrait = _faces[id]
		face.visible = id in guests
		if face.visible:
			face.position = Vector2(wide / 2.0 + (guests.find(id) - guests.size() / 2.0 + 0.5) * 70.0 - 29.0, 10)
			face.modulate = Color.WHITE if id in open["in"] else Color(0.55, 0.5, 0.62, 0.75)
			face.ring = 1.0 if id in open["in"] else 0.0
	_press_key.visible = world.finisher.offers() and not InputMode.is_touch()

func _draw_call() -> void:
	var open: Dictionary = world.finisher.call_now
	if open.is_empty():
		return
	var ci := sign_box.get_canvas_item()
	var area := Rect2(Vector2.ZERO, sign_box.size)
	HudArt.begin(ci)
	HudArt.enamel(ci, HudArt.rounded(area, 20), Color("4cc3b5"), 5.0, 5.0)
	var in_now: bool = Net.my_id() in open["in"]
	# What is left of the time, as a spring that runs down.
	var left := clampf((open.until - world.now()) / PartyFinisher.CALL, 0.0, 1.0)
	var bar := Rect2(20, 74, area.size.x - 40.0, 10)
	HudArt.fill(ci, HudArt.rounded(bar, 5), UiKit.INK)
	if left > 0.02:
		HudArt.fill(ci, HudArt.rounded(Rect2(bar.position + Vector2(2, 2), Vector2((bar.size.x - 4.0) * left, 6)), 3), UiKit.GOLD)
	var words := tr("Waiting for the others")
	if world.finisher.offers():
		words = tr("Tap the big key to join") if InputMode.is_touch() else tr("Wind up together!")
	elif not in_now:
		words = tr("Come closer to join") if world.local_player() and world.local_player().ult >= 1.0 and not world.local_player().is_down() else tr("Your friends are winding up")
	var middle := Vector2(area.size.x / 2.0, 101)
	if _press_key.visible:
		var words_wide := UiKit.title_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_press_key.position = Vector2(middle.x - (words_wide + _press_key.size.x + 8.0) / 2.0, 86 + (30 - _press_key.size.y) / 2.0)
		middle.x += (_press_key.size.x + 8.0) / 2.0
	HudArt.text(sign_box, words, middle, 18)
	HudArt.end()

## Two hands' worth of key: one big wind-up key with a little ring around it for everybody who is ready.
func _draw_icon() -> void:
	var ci := _icon.get_canvas_item()
	HudArt.begin(ci)
	var c := Vector2(SIZE * 0.5, SIZE * 0.48)
	var called: bool = not world.finisher.call_now.is_empty()
	var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.008 if called else 0.0025))
	HudArt.disc(ci, c, SIZE * (0.49 + 0.02 * breath), UiKit.INK)
	HudArt.disc(ci, c, SIZE * (0.455 + 0.02 * breath), UiKit.GOLD.lerp(Color("fff0b0"), breath * 0.6))
	HudArt.disc(ci, c, SIZE * 0.39, Color("4cc3b5"))
	var turn := Time.get_ticks_msec() * 0.0012
	for layer in 2:
		var grow := 3.0 if layer == 0 else 0.0
		var paint: Color = UiKit.INK if layer == 0 else UiKit.CREAM
		for side: float in [-1.0, 1.0]:
			HudArt.fill(ci, HudArt.arc(c + Vector2.from_angle(turn) * side * SIZE * 0.155, SIZE * 0.105, 7.0 + grow * 2.0, 0.0, TAU), paint)
		HudArt.disc(ci, c, SIZE * 0.055 + grow, paint)
	HudArt.end()
