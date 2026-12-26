class_name HudNews
extends Control
## The one place where a mission speaks: a sign that drops in at the top, one message at a time.
##   say("Rui needs winding up!", Rank.DANGER)
##   found("item", item)            finds that wait together become one tag with a picture of each
## Danger comes at once. What to do next comes as soon as the sign is free. Finds, tips and chatter wait
## until nothing is fought, and what has waited too long is never said.

enum Rank { CHAT, TIP, FIND, GOAL, DANGER }

const PATIENCE := [10.0, 90.0, 60.0, 7.0, 4.0]       ## seconds a message may wait, by rank
const QUIET := 2.0             ## chatter wants this much silence before it
const PICTURES := 5            ## a tag shows no more finds than this
const FAST := 5.5              ## how quickly the sign comes and goes
const LETTERS := [18, 18, 19, 23, 24]

var busy := false              ## something is fought
var held := false              ## something else is being read; only danger may speak
var room := 620.0              ## how wide a sign may be here
var under := 0.0               ## how far to hang below the boss bar
var _queue: Array[Dictionary] = []
var _now := {}                 ## {text, small, rank, stays, age, waited, pictures}
var _in := 0.0                 ## 1 = the sign hangs, 0 = it is out of sight
var _silent := 99.0
var _sign := PanelContainer.new()
var _row := HBoxContainer.new()
var _title := UiKit.label("", 20)
var _small := UiKit.label("", 15)
var _pictures := HBoxContainer.new()
var _plates := {}
var _strings_at := Vector3.INF

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for rank: int in Rank.values():
		var tin := rank >= Rank.GOAL
		_plates[rank] = HudPlate.new(HudPlate.Kind.TIN if tin else HudPlate.Kind.TAG if rank == Rank.FIND else HudPlate.Kind.NOTE,
			Color("d8433f") if rank == Rank.DANGER else HudArt.TIN if tin else UiKit.CREAM, Vector2(28, 6) if tin else Vector2(16, 5))
	_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign.visible = false
	add_child(_sign)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 10)
	_sign.add_child(_row)
	_pictures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pictures.add_theme_constant_override("separation", 3)
	_row.add_child(_pictures)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -4)
	_row.add_child(words)
	for label: Label in [_title, _small]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		words.add_child(label)

static func calm_only() -> bool: return Settings.get_value("hud_show") == "calm"
static func show_all() -> bool: return Settings.get_value("hud_show") == "all"

func is_speaking() -> bool: return not _now.is_empty() or _in > 0.0
func sign_now() -> Control: return _sign

## The words that wait or are being said, for tests.
func waiting() -> Array: return _queue.map(func(m): return m.text)
func said() -> String: return _now.get("text", "")

## Where the space under it begins.
func bottom() -> float: return maxf(_sign.position.y + _sign.size.y, under) if _sign.visible else under

## `still`: asked before it is said and while it is; once false, nobody needs to hear it any more.
func say(text: String, rank := Rank.GOAL, stays := 0.0, still := Callable()) -> void:
	text = tr(text)
	if text == "" or (rank == Rank.CHAT and calm_only()) or _now.get("text", "") == text and _in > 0.0:
		return
	if _queue.any(func(m): return m.text == text):
		return
	_add({"text": text, "small": "", "rank": rank, "stays": stays if stays > 0.0 else clampf(1.5 + text.length() * 0.045, 2.2, 6.0), "pictures": [], "still": still})

## What to do now. A newer goal replaces one that nobody read yet.
func goal(text: String) -> void:
	_queue = _queue.filter(func(m): return not m.get("goal", false))
	if _now.get("goal", false) and _now.text != text:
		_now.age = maxf(_now.age, _now.stays - 0.25)
	say(text)
	if _queue and _queue[-1].text == tr(text):
		_queue[-1].goal = true

## `picture`: what IconView needs, [kind, id, rarity].
func found(picture: Array, title: String, small := "") -> void:
	var one := {"text": tr(title), "small": small, "rank": Rank.FIND, "stays": 2.6, "pictures": [picture], "many": 1}
	for m in _queue:
		if m.rank == Rank.FIND and m.pictures:
			_join(m, one)
			return
	if _now.get("pictures") and _now.rank == Rank.FIND and _now.age < _now.stays:
		_join(_now, one)
		_now.age = minf(_now.age, 0.6)
		_fill()
		return
	_add(one)

func _join(m: Dictionary, one: Dictionary) -> void:
	m.many += 1
	m.pictures.append(one.pictures[0])
	m.pictures.sort_custom(func(a, b): return a[2] > b[2])      # the best first
	m.text = tr("%d new finds") % m.many
	m.small = ""
	m.stays = 3.2

func _add(m: Dictionary) -> void:
	m.merge({"age": 0.0, "waited": 0.0})
	_queue.append(m)

func _may(m: Dictionary) -> bool:
	if m.rank == Rank.DANGER: return true
	if held: return false
	if m.rank == Rank.GOAL or show_all(): return true
	return not busy and (m.rank != Rank.CHAT or _silent > QUIET)

func _true(m: Dictionary) -> bool: return not m.get("still", Callable()).is_valid() or m.still.call()

func _next() -> int:
	var best := -1
	for i in _queue.size():
		if _may(_queue[i]) and (best == -1 or _queue[i].rank > _queue[best].rank):
			best = i
	return best

func _process(delta: float) -> void:
	for m in _queue: m.waited += delta
	if _queue:
		_queue = _queue.filter(func(m): return m.waited < PATIENCE[m.rank] and _true(m))
	var next := _next() if _queue else -1
	if not _now.is_empty():
		_now.age += delta
		var pressed: bool = next != -1 and _queue[next].rank > _now.rank and _queue[next].rank >= Rank.GOAL
		var unwelcome: bool = not _may(_now)
		if not _true(_now):
			_now = {}
		elif _now.age >= _now.stays or pressed or unwelcome:
			if (pressed or unwelcome) and _now.age < _now.stays * 0.5 and _now.rank != Rank.CHAT:      # hardly anybody read it: again later
				_now.age = 0.0
				_queue.append(_now)
			_now = {}
	if _now.is_empty():
		_in = maxf(_in - delta * FAST, 0.0)
		_silent += delta
		if _in <= 0.0 and next != -1 and next < _queue.size():
			_now = _queue[next]
			_queue.remove_at(next)
			_silent = 0.0
			_fill()
	else:
		_in = minf(_in + delta * FAST * 0.5, 1.0)
	_sign.visible = _in > 0.0
	if _sign.visible:
		_place()
	elif _strings_at != Vector3.INF:
		_strings_at = Vector3.INF
		queue_redraw()

func _fill() -> void:
	var rank: int = _now.rank
	var tin := rank >= Rank.GOAL
	_sign.add_theme_stylebox_override("panel", _plates[rank])
	_title.text = _now.text
	_title.add_theme_font_override("font", UiKit.title_font() if tin or _now.pictures else UiKit.text_font())
	_title.add_theme_color_override("font_color", UiKit.CREAM if tin else UiKit.INK)
	_title.add_theme_color_override("font_outline_color", UiKit.INK)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _now.pictures else HORIZONTAL_ALIGNMENT_CENTER
	_small.text = _now.small
	_small.visible = _now.small != ""
	LobbyKit.clear(_pictures)
	_pictures.visible = not _now.pictures.is_empty()
	for picture: Array in _now.pictures.slice(0, PICTURES):
		_pictures.add_child(IconView.new(picture[0], picture[1], 42, picture[2]))
	# One line, smaller if it must be; only a long tip gets a second one.
	var letters: int = LETTERS[rank]
	var font := _title.get_theme_font("font")
	var width := func() -> float: return font.get_string_size(_now.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + letters * 0.36
	var most := room - 76.0 - mini(_now.pictures.size(), PICTURES) * 45.0
	while width.call() > most and letters > UiKit.SMALL: letters -= 1
	_title.add_theme_font_size_override("font_size", letters)
	_title.add_theme_constant_override("outline_size", int(letters * 0.36) if tin else 0)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if width.call() > most else TextServer.AUTOWRAP_OFF
	_title.custom_minimum_size.x = minf(width.call(), most) if width.call() > most else 0.0
	_sign.reset_size()

func _place() -> void:
	var rest := under + (12.0 if under > 0.0 else 14.0)
	var t := _in - 1.0
	var y := lerpf(-_sign.size.y - 24.0, rest, 1.0 + 2.2 * t * t * t + 1.2 * t * t)      # a little too far, and back
	_sign.position = Vector2(-_sign.size.x / 2.0, y).round()
	var strings := Vector3(_sign.size.x, _sign.position.y, under)
	if strings != _strings_at:
		_strings_at = strings
		queue_redraw()

func _draw() -> void:
	var top := under - 8.0 if under > 0.0 else -10.0
	if not _sign.visible or _sign.position.y < top or _now.get("rank", 0) < Rank.GOAL:
		return
	var ci := get_canvas_item()
	HudArt.begin(ci)
	for side: float in [-0.36, 0.36]:
		var x := side * _sign.size.x
		HudArt.bar(ci, Vector2(x, top), Vector2(x, _sign.position.y), 5.0, UiKit.INK)
		HudArt.bar(ci, Vector2(x, top), Vector2(x, _sign.position.y), 2.0, UiKit.SAND)
	HudArt.end()
