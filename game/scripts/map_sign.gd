class_name MapSign
extends PanelContainer
## The paper tag of a stop on the map: its name, the medals of its bosses, its secret and its gears.
## The next locked one says what opens it.

var world_id := ""
var _name := LobbyKit.title("", 16)
var _crown := LobbyGlyph.new("crown", 19, Color("b87a00"))
var _lock := LobbyGlyph.new("lock", 18)
var _facts := LobbyKit.row(4)
var _medals: Medals
var _many := UiKit.label("", UiKit.SMALL)
var _why := UiKit.label("", UiKit.SMALL)
var _picked := false
var _state := []
var spot := 0                  ## which of the places around its globe it hangs at, see WorldMap
var brief := false:            ## from far away only the name
	set(value):
		if value != brief:
			brief = value
			_show()
var again := 0.0               ## seconds until the whole name is tried once more
var tiny := false:             ## and only its number, where names would lie on each other
	set(value):
		if value != tiny:
			tiny = value
			_show()

func _init(id: String) -> void:
	world_id = id
	var stack := LobbyKit.column(-1)
	add_child(stack)
	var line := LobbyKit.row(6)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for part in [Number.new(GameData.WORLDS.find(id) + 1), _lock, _crown, _name]:
		line.add_child(part)
	stack.add_child(line)
	_facts.alignment = BoxContainer.ALIGNMENT_CENTER
	_medals = Medals.new(id)
	for part in [_medals, LobbyGlyph.new("cog", 18, Color("7a5a2c")), _many]:
		_facts.add_child(part)
	stack.add_child(_facts)
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_why)
	_paint()
	LobbyKit.ignore_mouse(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _paint() -> void:
	var style := UiKit.block(LobbyKit.PAPER if _picked else Color("eadcc0"), 11, 6, 5)
	style.content_margin_left = 11
	style.content_margin_right = 11
	if _picked:
		style.border_color = UiKit.TEAL.darkened(0.35)
	add_theme_stylebox_override("panel", style)

## `why`: what is missing, " " for a closed one that isn't next, or "" for an open world. `gears`: how many of how many it needs.
func show_state(picked: bool, why: String, gears := "") -> void:
	_state = [picked, why, gears]
	_show()

func _show() -> void:
	if _state.is_empty():
		return
	var picked: bool = _state[0]
	var why: String = _state[1]
	_name.text = GameData.world(world_id).name
	_name.visible = not tiny
	if picked != _picked:
		_picked = picked
		_name.add_theme_font_size_override("font_size", 22 if picked else 16)
		_paint()
	var locked := why != ""
	var small := brief or tiny
	_lock.visible = locked
	_crown.visible = not locked and is_done(world_id)
	_medals.visible = not locked
	_medals.look_again()
	_facts.visible = not small and (not locked or _state[2] != "")
	_many.text = _state[2] if locked else "%d/%d" % [Profile.progress.gears(world_id), Progress.gears_of(world_id).size()]
	var waits: String = Profile.progress.next_boss(world_id) if Net.is_host() and picked and not locked else ""
	_why.text = why if locked else LobbyKit.t("Next: %s") % LobbyKit.t(GameData.enemies()[waits].name) if waits else ""
	_why.visible = _why.text.strip_edges() != "" and not small
	reset_size.call_deferred()

## Every gear of this world is found.
static func is_done(id: String) -> bool: return Profile.progress.gears(id) == Progress.gears_of(id).size()

## What still has to happen before you can go there, a line for each: the great boss before it, and the gears.
static func missing(id: String) -> String:
	var out: Array = Progress.openers(id).filter(func(w): return not Profile.progress.is_done(w)).map(func(w): return GearsPopup.words(Progress.great_of(w)))
	var more := Progress.gears_needed(id) - Profile.progress.gears()
	if more > 0:
		out.append(LobbyKit.t("%d more gears" if more > 1 else "%d more gear") % more)
	return "\n".join(out)

## The four bosses, the great one larger and with a crown, and the secret room. A tick: done. A ring: who waits now.
## A shadow: still to come.
class Medals extends Control:
	const STEP := 24.0
	var _world := ""

	func _init(id: String) -> void:
		_world = id
		custom_minimum_size = Vector2(STEP * 5.0 + 8.0, 30)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func look_again() -> void: queue_redraw()

	func _draw() -> void:
		var road: Progress = Profile.progress
		var next := road.next_boss(_world)
		var x := STEP / 2.0
		for boss: String in Progress.rungs(_world):
			var great := Progress.is_great(_world, boss)
			var r := 12.5 if great else 9.5
			var at := Vector2(x + (4.0 if great else 0.0), 17.0)
			var won := road.has_beaten(boss)
			if boss == next:
				draw_circle(at, r + 2.5, Color("d6452f"), true, -1, true)
			draw_circle(at, r, UiKit.INK, true, -1, true)
			draw_circle(at, r - 2.0, Color("ffc53d") if won else UiKit.CREAM if boss == next else Color("8d7f86"), true, -1, true)
			if great:
				LobbyGlyph.paint(self, "crown", Rect2(at - Vector2(8, 8.5), Vector2(16, 16)), UiKit.INK if won or boss == next else Color(UiKit.INK, 0.55))
			elif won:
				LobbyGlyph.paint(self, "check", Rect2(at - Vector2(6, 6), Vector2(12, 12)), UiKit.INK)
			elif boss == next:
				LobbyGlyph.paint(self, "skull", Rect2(at - Vector2(6.5, 6.5), Vector2(13, 13)), UiKit.INK)
			x += STEP + (8.0 if great else 0.0)
		var found := road.has_gear(_world, "secret")
		LobbyGlyph.paint(self, "key", Rect2(x - 9.0, 8.0, 18, 18), Color("8a5a00") if found else Color(UiKit.INK, 0.3))

## Which stop of the journey it is, on a button.
class Number extends Control:
	var _many := 0

	func _init(many: int) -> void:
		_many = many
		custom_minimum_size = Vector2(22, 22)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		visible = many > 0

	func _draw() -> void:
		var at := size / 2.0
		draw_circle(at, 11.0, MapWay.PINK, true, -1, true)
		HudArt.text(self, str(_many), at, 15, Color.WHITE, false)
