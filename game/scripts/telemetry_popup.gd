class_name TelemetryPopup
extends LobbyPopup
## Everything about the play data (see telemetry.gd). With `asks` it is the question of the first start: two equal
## buttons, and no way round them. From the settings it switches, shows, sends and deletes.

const IN_IT := "In it: your missions, where you fall, what you use and press, which menus you open, your settings, what kind of device this is and how fast the game runs. Also the day and the hour."
const NEVER := "Never in it: your name, your toys' names, your friends, addresses, or anything you type."

## For private test versions, see TelemetryAlpha.
const ALPHA := "This test version writes down how you play and takes pictures of the game by itself. All of it stays on this device, in one file; the game never sends it."
const ALPHA_IN_IT := "In it: your missions and fights blow by blow, what you use and press, your answers after a mission, your settings, what kind of device this is, how fast the game runs, the day and the hour. And up to 60 pictures a mission."
const ALPHA_NAMES := "The pictures show what is on the screen, so they can show the names of your toys and friends, and in the lobby this device's address in your network. The rest holds no names."

var asks := false
var _mark: LobbyKit.SignedButton      ## the REC mark
var _state := _line("")
var _switch: LobbyKit.SignedButton
var _out: Array[Button] = []
var _delete: LobbyKit.SignedButton
var _sure := false

## The line in the settings that leads here. `open_over` puts a sign on top of them.
static func line(open_over: Callable) -> Button:
	var b := LobbyKit.SignedButton.new("pencil", "Play data for the maker")
	b.custom_minimum_size.y = LobbyKit.tap(52)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): open_over.call(TelemetryPopup.new()))
	return b

## The plain words in the title screen of a private test version.
static func menu_line() -> Control:
	var slip := LobbyKit.paper(LobbyKit.PAPER, 10)
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := _line("", UiKit.SMALL)
	words.custom_minimum_size.x = 400
	var say := func(): words.text = "Test version: it writes down how you play and takes pictures by itself, names on the screen included. It all stays on this device. Switch it off: Settings, Game, Play data for the maker." if Telemetry.agreed() else "Test version: writing down how you play is switched off. Switch it on: Settings, Game, Play data for the maker."
	say.call()
	Settings.changed.connect(say)
	slip.tree_exiting.connect(func(): Settings.changed.disconnect(say))
	slip.add_child(words)
	slip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	slip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return slip

func _init(first_time := false) -> void:
	asks = first_time
	super("Help make the game better?" if asks else "Play data for the maker", 620)
	theme = LobbyKit.theme()
	if asks:
		_explain("May the game write down how you play? It goes into one small file on this device. The game never sends it: if you want to help, you send it to the maker yourself.")
		body.add_child(_line("You can change your mind at any time: Settings, Game.", UiKit.BODY, UiKit.MUTED))
		buttons([["No, thanks", UiKit.SAND, "ui_click", func(): Settings.set_value("playtest", "off")], ["Yes, write it down", UiKit.SAND, "ui_click", func(): Settings.set_value("playtest", "on")]])
		return
	_state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_state)
	var grid := HFlowContainer.new()      # above the words, so a phone shows all of it
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)
	_switch = _button(grid, "check", "", func(): Settings.set_value("playtest", "off" if Telemetry.agreed() else "on"))
	if Handheld.is_phone():
		_out = [_button(grid, "right", "Share: WhatsApp, Discord...", _send), _button(grid, "bag", "Save a copy", _save_copy)]
	else:
		_out = [_button(grid, "eye", "Show the file", _show)]
	_delete = _button(grid, "cross", "", _on_delete)
	if Telemetry.alpha:
		_mark = _button(grid, "eye", "", func():
			Telemetry.alpha.hide_mark(not Telemetry.alpha.mark_hidden())
			_refresh())
		for text in [ALPHA, ALPHA_NAMES, ALPHA_IN_IT]:
			body.add_child(_line(text, UiKit.BODY, UiKit.INK if text == ALPHA else UiKit.MUTED))
	else:
		_explain("How you play, in one small file on this device. The game never sends it. When the maker asks for it, you send it yourself.")
	buttons([["Done", UiKit.TEAL, "ui_back", null]])
	_refresh()

func _explain(first: String) -> void:
	body.add_child(_line(first))
	for text in [IN_IT, NEVER]:
		body.add_child(_line(text, UiKit.BODY, UiKit.MUTED))

func _enter_tree() -> void: Settings.changed.connect(_refresh)
func _exit_tree() -> void: Settings.changed.disconnect(_refresh)

static func _line(text: String, size_px := 20, color := UiKit.INK) -> Label:
	return LobbyKit.wrapped(UiKit.label(text, size_px, color))

func _button(to: Control, glyph: String, text: String, does: Callable) -> LobbyKit.SignedButton:
	var b := LobbyKit.SignedButton.new(glyph, text)
	b.custom_minimum_size.y = LobbyKit.tap(56)
	b.pressed.connect(does)
	to.add_child(b)
	return b

func _refresh() -> void:
	if asks:
		return
	var on: bool = Telemetry.agreed()
	var file := _file()
	var words := LobbyKit.t("It is on." if on else "It is off.")
	if file:
		words += " " + LobbyKit.t("The file has %s.") % String.humanize_size(TelemetryFile.size_of(file))
	else:
		words += " " + LobbyKit.t("There is no file.")
	_state.text = words
	_switch.words = "Switch it off" if on else "Switch it on"
	_switch.glyph = "cross" if on else "check"
	if _mark:
		_mark.words = "Show the REC mark" if Telemetry.alpha.mark_hidden() else "Hide the REC mark"
	_delete.words = "Really delete it?" if _sure else "Delete my data"
	for b in _out + [_delete]:
		LobbyKit.enable(b, file != "")

func _file() -> String: return Telemetry.path if Telemetry.is_on() else TelemetryFile.find()

func _on_delete() -> void:
	if _sure:
		Telemetry.forget()
	_sure = not _sure
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not asks:
			close()

# --- Out of the game -----------------------------------------------------------------

## The folder, with the file picked out.
func _show() -> void:
	Telemetry.finish()
	var file := ProjectSettings.globalize_path(_file())
	if OS.get_name() == "Linux":      # Godot can only open the folder there; file managers know this wish
		WorkerThreadPool.add_task(func():
			var address := "file://" + "/".join(Array(file.split("/")).map(func(part): return part.uri_encode()))
			if OS.execute("dbus-send", ["--session", "--print-reply", "--reply-timeout=4000", "--dest=org.freedesktop.FileManager1", "/org/freedesktop/FileManager1",
					"org.freedesktop.FileManager1.ShowItems", "array:string:" + address, "string:"]) != 0:
				OS.shell_show_in_file_manager.call_deferred(file))
	else:
		OS.shell_show_in_file_manager(file)
	_refresh()

## Android's own "share" sheet: mail, chat, drive. Nobody can reach the game's folder there, so the file is lent
## to the chosen app through the provider every Godot game brings along.
func _send() -> void:
	Telemetry.finish()
	var runtime := Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	var activity: Object = runtime.getActivity() if runtime else null
	if activity == null:
		_save_copy()
		return
	var Intent := JavaClassWrapper.wrap("android.content.Intent")
	var file: Object = JavaClassWrapper.wrap("java.io.File").File(ProjectSettings.globalize_path(_file()))
	var address: Object = JavaClassWrapper.wrap("androidx.core.content.FileProvider").getUriForFile(activity, str(activity.getPackageName()) + ".fileprovider", file)
	if address == null or JavaClassWrapper.get_exception() != null:
		_save_copy()
		return
	var wish: Object = Intent.Intent()
	wish.setAction("android.intent.action.SEND")
	wish.setType("application/octet-stream")
	wish.putExtra("android.intent.extra.STREAM", address)
	wish.addFlags(1)      # FLAG_GRANT_READ_URI_PERMISSION: this one file, for the app that is picked
	# Always the whole list of apps, also when one was once picked "for good".
	activity.startActivity(Intent.createChooser(wish, tr("Share your play data")))
	if JavaClassWrapper.get_exception() != null:
		_save_copy()

## The system's "save as" dialog.
func _save_copy() -> void:
	Telemetry.finish()
	var from := _file()
	var done := func(good: bool, chosen: PackedStringArray, _filter: int):
		if not good or chosen.is_empty():
			return
		var out := FileAccess.open(chosen[0], FileAccess.WRITE)
		var saved := out != null and out.store_buffer(FileAccess.get_file_as_bytes(from))
		if out:
			out.close()
		if is_inside_tree():
			_state.text = LobbyKit.t("Saved." if saved else "That didn't work. Please try another folder.")
	if DisplayServer.file_dialog_show(tr("Save a copy"), "", from.get_file(), false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, ["application/octet-stream"], done) != OK:
		_state.text = LobbyKit.t("That didn't work. Please try another folder.")
