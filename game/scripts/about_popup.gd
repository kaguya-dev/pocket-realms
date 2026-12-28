class_name AboutPopup
extends LobbyPopup
## Who made this, what is new, whose work is in it, and what to send along with a bug report.

const PAGE := "https://github.com/kaguya-dev/pocket-realms"
const MAKER := "kaguya-dev"
const TABS := [["about", "About"], ["news", "What's new"], ["thanks", "Thanks"], ["licences", "Licences"]]
const NEWS := "res://assets/CHANGELOG.txt"      ## a copy of CHANGELOG.md, made by tools/export
signal trailer_asked                             ## only the title screen has room to show it

const VERSIONS := 2                             ## how many of them are shown
## What is in the game, who made it, under which licence, and where that is written down.
const WORKS := [
	["Adventurers and Skeletons", "Kay Lousberg", "Toys, enemies and weapons were built from these two KayKit packs.", "CC0", ["res://assets/LICENSE-KayKit-Character-Pack-Adventures.txt", "res://assets/LICENSE-KayKit-Character-Pack-Skeletons.txt"]],
	["Medieval Hexagon Pack", "Kay Lousberg", "Trees, rocks, clouds, houses and barrels, from KayKit.", "CC0", ["res://assets/LICENSE-KayKit-Medieval-Hexagon-Pack.txt"]],
	["VSCO 2 CE and VCSL", "Versilian Studios", "Violins, a double bass, a marimba, drums and more: the music is played on these recordings.", "CC0", ["res://assets/LICENSE-Versilian.txt"]],
	["Lilita One", "Juan Montoreano", "The fat letters on signs and buttons.", "SIL OFL 1.1", ["res://assets/fonts/LICENSE-LilitaOne.txt"]],
	["Fredoka", "The Fredoka Project Authors", "The letters you are reading now.", "SIL OFL 1.1", ["res://assets/fonts/LICENSE-Fredoka.txt"]],
	["Godot Engine", "Juan Linietsky, Ariel Manzur and many others", "The engine that winds all of this up.", "MIT", ["res://assets/LICENSE-Godot.txt"]]]

var _tabs: LobbyKit.Chips
var _scroll := ScrollContainer.new()
var _page := LobbyKit.column(12)
var _reading := false        ## a licence is open

func _init() -> void:
	super("About the game", 780)
	theme = LobbyKit.theme()
	_tabs = LobbyKit.Chips.new(TABS, "about", 20, true)
	_tabs.picked.connect(show_page)
	body.add_child(_tabs)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	body.add_child(_scroll)
	var margin := MarginContainer.new()       # room for the focus rings
	LobbyKit.grow(margin)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	LobbyKit.grow(_page)
	margin.add_child(_page)
	_scroll.add_child(margin)
	var done := buttons([["Done", UiKit.TEAL, "ui_back", null]])[0]
	done.size_flags_horizontal = Control.SIZE_FILL
	done.custom_minimum_size.x = 240
	bar.alignment = BoxContainer.ALIGNMENT_END
	show_page("about")

func _fit() -> void:
	if is_inside_tree():
		_fit_list(_scroll, 420.0)
		super()

func show_page(id: String) -> void:
	_reading = false
	LobbyKit.clear(_page)
	_scroll.scroll_vertical = 0
	match id:
		"about": _add_about()
		"news": _add_news()
		"thanks": _add_thanks()
		"licences": _add_licences()

# --- About ---------------------------------------------------------------------------

func _add_about() -> void:
	var name := UiKit.sign_text("Pocket Realms", 46, UiKit.GOLD)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(name)
	var facts := GridContainer.new()
	facts.columns = 2
	facts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	facts.add_theme_constant_override("h_separation", 18)
	facts.add_theme_constant_override("v_separation", 4)
	_page.add_child(facts)
	for fact in [["Version", version()], ["Produced by", MAKER], ["Running on", OS.get_name()]]:
		var what := UiKit.label(fact[0], UiKit.BODY, UiKit.MUTED)
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		LobbyKit.grow(what)
		facts.add_child(what)
		facts.add_child(LobbyKit.as_is(LobbyKit.title(fact[1], UiKit.BUTTON)))
	var line := HFlowContainer.new()
	line.alignment = FlowContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("h_separation", 14)
	line.add_theme_constant_override("v_separation", 12)
	_page.add_child(line)
	var web := LobbyKit.SignedButton.new("right", "Open the GitHub page")
	web.tooltip_text = PAGE.trim_prefix("https://")
	web.pressed.connect(func(): OS.shell_open(PAGE))
	var copy := LobbyKit.SignedButton.new("bag", "Copy details for a bug report")
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(details())
		copy.glyph = "check"
		copy.words = "Copied!")
	for b: Button in [web, copy]:
		b.custom_minimum_size.y = LobbyKit.tap(56)
		line.add_child(b)
	_page.add_child(_centered("Something broken? Paste these details into your report:"))
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.block(Color.WHITE, 12, 12, 4))
	sheet.add_child(LobbyKit.as_is(LobbyKit.wrapped(UiKit.label(details(), UiKit.SMALL, UiKit.MUTED))))
	_page.add_child(sheet)

static func version() -> String: return ProjectSettings.get_setting("application/config/version")

## What helps to find a mistake. Nothing about the person: no names, folders or addresses.
static func details() -> String:
	var window := DisplayServer.window_get_size()
	var out := ["Pocket Realms %s (%s), protocol %d" % [version(), "phone" if Handheld.is_phone() else OS.get_name(), Net.PROTOCOL],
		"Graphics: %s, %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), RenderingServer.get_current_rendering_method()],
		"Window: %d x %d" % [window.x, window.y]]
	var chosen := []
	for key in Settings.SHARED:
		var value: Variant = Settings.get_value(key)
		chosen.append("%s %s" % [key, "%.2f" % value if value is float else str(value)])
	out.append("Settings: " + ", ".join(chosen))
	return "\n".join(out)

func _centered(text: String, size_px := UiKit.BODY, color := UiKit.MUTED) -> Label:
	var l := LobbyKit.wrapped(UiKit.label(text, size_px, color))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

# --- What's new ----------------------------------------------------------------------

## The changelog as [kind, text]: "version", "part", "point", "detail" or "words".
static func news() -> Array:
	var out := []
	var versions := 0
	for raw in FileAccess.get_file_as_string(NEWS).split("\n"):
		var text := raw.strip_edges().replace("**", "")
		if text == "" or text.begins_with("# "):
			continue
		if text.begins_with("## "):
			versions += 1
			if versions > VERSIONS:
				break
			out.append(["version", text.trim_prefix("## ")])
		elif raw.begins_with("**") and raw.ends_with("**"):
			out.append(["part", text])
		elif text.begins_with("- "):
			out.append(["detail" if raw.begins_with(" ") else "point", text.trim_prefix("- ")])
		elif out and raw.begins_with(" "):      # goes on from the line before
			out[-1][1] += " " + text
		else:
			out.append(["words", text])
	return out

func _add_news() -> void:
	if trailer_asked.has_connections() and not UpdateFilm.news().is_empty():
		var show_ := LobbyKit.SignedButton.new("star", "Watch the trailer")
		show_.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		show_.pressed.connect(func():
			close()
			trailer_asked.emit())
		_page.add_child(show_)
	for line in news():
		match line[0]:
			"version": _page.add_child(LobbyKit.wrapped(LobbyKit.title(line[1], 26)))
			"part": _page.add_child(LobbyKit.title(line[1], 20, LobbyKit.DARK_OAK.darkened(0.25)))
			"words": _page.add_child(LobbyKit.wrapped(UiKit.label(line[1], UiKit.BODY)))
			_:
				var row := LobbyKit.row(8)
				if line[0] == "detail":
					var gap := Control.new()
					gap.custom_minimum_size.x = 22
					row.add_child(gap)
				var dot := LobbyGlyph.new("star" if line[0] == "point" else "minus", 15, UiKit.CORAL.darkened(0.1))
				dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				dot.custom_minimum_size.y = 24
				row.add_child(dot)
				row.add_child(LobbyKit.wrapped(UiKit.label(line[1], UiKit.BODY)))
				_page.add_child(row)

# --- Thanks and licences -------------------------------------------------------------

func _add_thanks() -> void:
	_page.add_child(_centered("This game stands on the shoulders of kind people who share what they make.", 20, UiKit.INK))
	for work in WORKS:
		var words := LobbyKit.column(-2)
		words.add_child(LobbyKit.wrapped(LobbyKit.as_is(LobbyKit.title("%s: %s" % [work[1] if work[1] != "The Fredoka Project Authors" else LobbyKit.t(work[1]), work[0]], UiKit.BUTTON))))
		words.add_child(LobbyKit.wrapped(UiKit.label(work[2], UiKit.BODY, UiKit.MUTED)))
		_page.add_child(words)
	_page.add_child(_centered("And you, for winding up the key.", 20, UiKit.INK))

func _add_licences() -> void:
	_page.add_child(_centered("Press one to read it."))
	for work in WORKS:
		_page.add_child(_licence_button(work[0], "%s, %s" % [work[1], work[3]], func(): return "\n\n".join(work[4].map(func(file): return _tidy(FileAccess.get_file_as_string(file))))))
	_page.add_child(_licence_button("Parts inside Godot", "The engine brings the work of others along", _parts_of_godot))

func _licence_button(name: String, small: String, text: Callable) -> Button:
	var b := LobbyKit.button("", UiKit.SAND)
	b.custom_minimum_size.y = LobbyKit.tap(64)
	var words := LobbyKit.column(-3)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(LobbyKit.trimmed(LobbyKit.title(name, UiKit.BUTTON)))
	words.add_child(LobbyKit.trimmed(UiKit.label(small, UiKit.SMALL, UiKit.MUTED)))
	LobbyKit.fill(b, words, Vector4(16, 3, 16, 9))
	b.pressed.connect(func(): _read(name, text.call()))
	return b

func _read(name: String, text: String) -> void:
	_reading = true
	LobbyKit.clear(_page)
	_scroll.scroll_vertical = 0
	var back := LobbyKit.SignedButton.new("back", "All licences", UiKit.SAND, UiKit.BUTTON, "ui_back")
	back.custom_minimum_size.y = LobbyKit.tap(48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(_back_to_list)
	_page.add_child(back)
	_page.add_child(LobbyKit.title(name, 26))
	_page.add_child(LobbyKit.as_is(LobbyKit.wrapped(UiKit.label(text, UiKit.SMALL))))
	back.grab_focus.call_deferred(not InputMode.is_pad())

func _back_to_list() -> void:
	show_page("licences")
	(_tabs.buttons.licences as Button).grab_focus(not InputMode.is_pad())

static func _tidy(text: String) -> String:
	return "\n".join(Array(text.split("\n")).map(func(line): return line.strip_edges())).strip_edges()

## The names Godot wants to be told, with their licences, and then those licences.
static func _parts_of_godot() -> String:
	var out := []
	for part in Engine.get_copyright_info():
		var by := []
		var under := []
		for piece in part.parts:
			for who in piece.copyright:
				if not who in by:
					by.append(who)
			if not piece.license in under:
				under.append(piece.license)
		out.append("%s (%s)\n%s" % [part.name, ", ".join(under), "; ".join(by)])
	for name in Engine.get_license_info():
		out.append("--- %s ---\n%s" % [name, _tidy(Engine.get_license_info()[name])])
	return "\n\n".join(out)

# --- Input ---------------------------------------------------------------------------

## Words can't be chosen, so up and down turn the page before they move on to the next button.
func _input(event: InputEvent) -> void:
	var by := int(event.is_action_pressed("ui_down", true)) - int(event.is_action_pressed("ui_up", true))
	if by == 0 or not (_reading or _tabs.chosen in ["news", "thanks"]):
		return
	var before := _scroll.scroll_vertical
	_scroll.scroll_vertical += by * 70
	if _scroll.scroll_vertical != before:
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _reading:
			_back_to_list()
		else:
			close()
		return
	var by := 0
	if event is InputEventJoypadButton and event.pressed:
		by = int(event.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(event.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif event is InputEventKey and event.pressed and not event.echo:
		by = int(event.physical_keycode == KEY_E) - int(event.physical_keycode == KEY_Q)
	if by != 0:
		get_viewport().set_input_as_handled()
		_tabs.step(by)
		(_tabs.buttons[_tabs.chosen] as Button).grab_focus()
