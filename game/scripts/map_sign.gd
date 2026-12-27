class_name MapSign
extends PanelContainer
## The paper tag of a stop on the map: its name, and what you have done and found there so far.
## A locked one says what opens it.

var world_id := ""
var _name := LobbyKit.title("", 16)
var _crown := LobbyGlyph.new("crown", 19, Color("b87a00"))
var _lock := LobbyGlyph.new("lock", 18)
var _facts := LobbyKit.row(4)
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

## `why`: what is missing, or "" for an open world.
func show_state(picked: bool, why: String) -> void:
	_state = [picked, why]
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
	_lock.visible = locked
	_why.visible = why.strip_edges() != "" and not brief and not tiny
	_why.text = why
	_facts.visible = not locked and not brief and not tiny
	_crown.visible = not locked and is_done(world_id)
	if not locked:
		LobbyKit.clear(_facts)
		for fact in facts(world_id):
			_facts.add_child(LobbyGlyph.new(fact[0], 16, Color(fact[3]) if fact[1] > 0 else Color(UiKit.INK, 0.35)))
			var many := UiKit.label("%d/%d" % [fact[1], fact[2]], UiKit.SMALL, UiKit.INK if fact[1] > 0 else UiKit.MUTED)
			_facts.add_child(many)
	reset_size.call_deferred()

## [[sign, how many, of how many, colour]]: hardest win, bosses beaten, stickers.
static func facts(id: String) -> Array:
	var bosses := GameData.bosses(id)
	var out := [["star", int(Profile.account.beaten.get(id, 0)), GameData.DIFFICULTIES.size(), "c07a00"],
		["cup", bosses.filter(func(b): return int(Profile.account.medals.get(b, 0)) > 0).size(), bosses.size(), "a85a1f"]]
	if ResourceLoader.exists("res://scripts/stickers.gd"):      # the album comes from another part of this update
		var album: GDScript = load("res://scripts/stickers.gd")
		if id in album.pages():
			out.append(["sticker", album.found_on(id), album.on_page(id).size(), "a03f74"])
	return out

static func is_done(id: String) -> bool: return facts(id).all(func(f): return f[1] >= f[2])

## One line: what still has to happen before you can go there.
static func missing(id: String) -> String:
	var by: String = GameData.world(id).get("unlock", "")
	var left := Progress.openers(id).filter(func(w): return not w in Profile.account.secrets if by == "secrets" else int(Profile.account.beaten.get(w, 0)) == 0)
	if left.size() == 1:
		return LobbyKit.t("One secret left to find: %s" if by == "secrets" else "One boss left to beat: %s") % LobbyKit.t(GameData.world(left[0]).name)
	return LobbyKit.t("Find the secrets of %d more worlds" if by == "secrets" else "Beat the bosses of %d more worlds") % left.size()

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
