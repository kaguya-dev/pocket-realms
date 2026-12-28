class_name StartOver
extends LobbyPopup
## Empties the whole account after a typed word, and the way back: the saves that were put aside. Both only from
## the title screen, see Profile.start_over().

const SHOWN := 4             ## old saves on the list, the newest first

## The lines at the end of the settings. `open_over` puts a sign on top of them.
static func lines(open_over: Callable) -> Array[Button]:
	var out: Array[Button] = []
	if Net.active:
		return out
	if Profile.has_character():
		out.append(_line("turn", "Start all over", func(): open_over.call(StartOver.new())))
	if not Profile.old_saves().is_empty():
		out.append(_line("back", "Bring back my old save", func(): open_over.call(Back.new())))
	return out

static func _line(glyph: String, words: String, press: Callable) -> Button:
	var b := LobbyKit.SignedButton.new(glyph, words)
	b.custom_minimum_size.y = LobbyKit.tap(52)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(press)
	return b

## The title screen shows somebody else now.
static func _again(tree: SceneTree) -> void: Iris.travel(tree, "res://scenes/menu.tscn")

static func _say(text: String, ink := UiKit.INK) -> Label:
	var l := LobbyKit.wrapped(UiKit.label(text, UiKit.BODY, ink))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

var box := LineEdit.new()
var _go: Button

func _init() -> void:
	super("Start all over?", 560)
	theme = LobbyKit.theme()
	body.add_child(_say("All your toys, coins, things, worlds and stickers go, as on the very first day."))
	body.add_child(_say("A copy is kept. \"Bring back my old save\" in the settings undoes it.", UiKit.MUTED))
	body.add_child(LobbyKit.as_is(_say(LobbyKit.t("Type %s to go on.") % word())))
	box.max_length = 12
	box.custom_minimum_size = Vector2(240, LobbyKit.tap(56))
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_theme_font_override("font", UiKit.title_font())
	box.add_theme_font_size_override("font_size", 26)
	box.text_changed.connect(func(_t): LobbyKit.enable(_go, typed()))
	body.add_child(box)
	_go = buttons([["Keep everything", UiKit.SAND, "ui_back", null], ["Start all over", UiKit.CORAL, "ui_back", _start]])[1]
	LobbyKit.enable(_go, false)

static func word() -> String: return LobbyKit.t("FRESH")

func typed() -> bool: return box.text.strip_edges().to_upper() == word()

func _start() -> void:
	if not typed():
		return
	var tree := Profile.get_tree()
	Net.last_message = "A fresh start. Your old save is kept." if Profile.start_over() else "Nothing was changed: the copy of your save couldn't be made."
	_again(tree)

## Which of the old saves? Whoever they belong to says more than a date.
class Back extends LobbyPopup:
	func _init(saves := Profile.old_saves()) -> void:
		super("Bring back my old save", 560)
		theme = LobbyKit.theme()
		body.add_child(StartOver._say("What you have now is put aside the same way, so nothing is lost."))
		for old: Dictionary in saves.slice(0, SHOWN):
			body.add_child(_old(old))
		buttons([["Not now", UiKit.SAND, "ui_back", null]])

	func _old(old: Dictionary) -> Button:
		var b := LobbyKit.button("", UiKit.GOLD, UiKit.BODY)
		b.custom_minimum_size.y = LobbyKit.tap(66)
		LobbyKit.grow(b)
		var line := LobbyKit.row(10)
		for toy in old.toys.slice(0, 5):
			line.add_child(LobbyKit.centered(IconView.new("class", toy[1] if GameData.classes().has(toy[1]) else "guard", 38)))
		var words := LobbyKit.column(-2)
		LobbyKit.grow(words)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		var best: Array = old.toys.reduce(func(a, c): return c if c[2] > a[2] else a)
		words.add_child(LobbyKit.trimmed(LobbyKit.as_is(LobbyKit.title(LobbyKit.t("%s, level %d") % [best[0], best[2]], 21))))
		var day := Time.get_datetime_dict_from_unix_time(int(old.when) + int(Time.get_time_zone_from_system().bias) * 60)
		words.add_child(LobbyKit.as_is(UiKit.label(LobbyKit.t("Put aside on {day}/{month} at {time}").format({"day": "%02d" % day.day, "month": "%02d" % day.month, "time": "%02d:%02d" % [day.hour, day.minute]}), UiKit.SMALL)))
		line.add_child(words)
		LobbyKit.fill(b, line, Vector4(12, 4, 12, 9))
		b.pressed.connect(func():
			var tree := get_tree()
			Net.last_message = "Your old save is back." if Profile.undo_start_over(old.path) else "That save couldn't be read. Nothing was changed."
			close()
			StartOver._again(tree))
		return b
