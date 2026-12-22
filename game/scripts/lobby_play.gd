class_name LobbyPlay
extends LobbyPage
## Mission card: how hard, who is ready, and the big start button.

const WORDS := ["Gentle toys. Lovely for a first trip.", "A fair fight with a few surprises.", "Bring a build you trust.",
	"Stick together, or else.", "Every spring wound far too tight."]

var _rows: Array[Button] = []
var _host_part := LobbyKit.column(7)
var _guest_part := LobbyKit.column(6)
var _guest_word: Label
var _hint: Label
var _big: Button
var _warned := false

func build_page() -> void:
	var stack := LobbyKit.column(10)
	tray.add_child(stack)
	var note := LobbyKit.paper(LobbyKit.PAPER, 12)
	stack.add_child(note)
	var lines := LobbyKit.column(0)
	note.add_child(lines)
	lines.add_child(LobbyKit.title("The Floating Forest", 28))
	lines.add_child(LobbyKit.trimmed(UiKit.label("Find and beat The Grand Winder.", 17, UiKit.MUTED)))

	stack.add_child(_host_part)
	for i in GameData.DIFFICULTIES.size():
		var b := LobbyKit.button("", UiKit.SAND, 22)
		b.custom_minimum_size.y = 48
		b.pressed.connect(func(): lobby.choose_difficulty(i))
		var line := LobbyKit.row(3)
		line.add_child(LobbyKit.title(GameData.DIFFICULTIES[i], 22))
		line.add_child(LobbyKit.space())
		var tip := UiKit.label("Fits you", 16, LobbyKit.GOOD.darkened(0.35))
		tip.name = "Tip"
		line.add_child(tip)
		var gap := Control.new()
		gap.custom_minimum_size.x = 6
		line.add_child(gap)
		for k in 5:
			line.add_child(LobbyGlyph.new("star", 18, UiKit.INK if k <= i else Color(UiKit.INK, 0.18)))
		LobbyKit.fill(b, line, Vector4(16, 4, 14, 9))
		_host_part.add_child(b)
		_rows.append(b)

	stack.add_child(_guest_part)
	var told := LobbyKit.paper(Color("ffe39a"), 16)
	_guest_part.add_child(told)
	var words := LobbyKit.column(2)
	told.add_child(words)
	_guest_word = LobbyKit.wrapped(LobbyKit.title("", 26))
	words.add_child(_guest_word)

	_hint = LobbyKit.wrapped(UiKit.label("", 18, UiKit.CREAM))
	_hint.custom_minimum_size.y = 48
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_hint)
	_hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_big = LobbyKit.button("Start", UiKit.CORAL, 40)
	_big.custom_minimum_size.y = 80
	_big.pressed.connect(_pressed)
	stack.add_child(_big)

func opened() -> void: _warned = false

func first_focus() -> Control: return _big

func _pressed() -> void:
	if not Net.is_host():
		Net.set_ready(not lobby.mine().get("ready", false))
	elif lobby.not_ready().is_empty() or _warned:
		lobby.start()
	else:
		_warned = true
		refresh()
		LobbyKit.wiggle(_big)

func refresh() -> void:
	var host := Net.is_host()
	var chosen: int = lobby.difficulty
	_host_part.visible = host
	_guest_part.visible = not host
	for i in _rows.size():
		LobbyKit.recolor(_rows[i], UiKit.GOLD if i == chosen else UiKit.SAND)
		_rows[i].find_child("Tip", true, false).visible = i == lobby.fitting_difficulty()
	_hint.text = LobbyKit.t(WORDS[chosen]) + "\n" + LobbyKit.t("Enemies are about level %d.") % (1 + chosen * 3)
	_hint.add_theme_color_override("font_color", UiKit.CREAM)
	var waiting: Array = lobby.not_ready()
	if waiting.is_empty():
		_warned = false
	if host:
		_big.text = "Start anyway" if _warned else "Start"
		_big.set_meta("sfx", "ui_start" if waiting.is_empty() or _warned else "ui_error")
		if _warned:
			_hint.add_theme_color_override("font_color", UiKit.GOLD)
			_hint.text = LobbyKit.t("%s isn't ready yet.") % waiting[0] if waiting.size() == 1 else LobbyKit.t("%d friends aren't ready yet.") % waiting.size()
	else:
		_guest_word.text = LobbyKit.t("%s picked %s") % [lobby.host_name(), LobbyKit.t(GameData.DIFFICULTIES[chosen])]
		var ready: bool = lobby.mine().get("ready", false)
		_big.text = "Ready!" if ready else "I'm ready"
		LobbyKit.recolor(_big, UiKit.TEAL if ready else UiKit.CORAL)
		_big.set_meta("sfx", "ui_back" if ready else "ui_ready")
		_hint.text += "\n" + LobbyKit.t("Waiting for the host to start.") if ready else ""
