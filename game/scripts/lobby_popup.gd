class_name LobbyPopup
extends Control
## A wooden sign that covers the screen until you close it. Used by the menu and the lobby.

signal closed

var body := LobbyKit.column(14)      ## put your content here; it scrolls when the screen is too short
var bar := LobbyKit.row(12)          ## the buttons under it
var card: PanelContainer
var tabbed := false                  ## its tabs say enough, so a short screen can do without the heading
var _window := ScrollContainer.new()
var _bars := 0                       # how often its scroll bar came
var _bars_at := Vector2.ZERO         # on which size of screen
var _behind: Control
var _had_focus: Control

func _init(heading: String, width := 460.0, color := LobbyKit.OAK) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(UiKit.INK, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	Handheld.keep_safe(middle)
	card = LobbyKit.board(color, 18)
	middle.add_child(card)
	var stack := LobbyKit.column(12)
	card.add_child(stack)
	if heading != "":
		var sign := UiKit.sign_text(heading, 34)
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(sign)
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 12)
	sheet.custom_minimum_size.x = width
	stack.add_child(sheet)
	var inside := LobbyKit.column(14)
	sheet.add_child(inside)
	_window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_window.follow_focus = true
	inside.add_child(_window)
	LobbyKit.grow(body)
	_window.add_child(LobbyKit.inset(body, 8, 8))
	inside.add_child(LobbyKit.inset(bar, 8, 0))
	bar.visible = false
	bar.visibility_changed.connect(func(): bar.get_parent().visible = bar.visible)
	bar.get_parent().visible = false
	body.minimum_size_changed.connect(_fit)
	card.minimum_size_changed.connect(_fit)
	resized.connect(_fit)

## As tall as its content, or as the screen allows.
func _fit() -> void:
	if not is_inside_tree():
		return
	if tabbed:
		card.get_child(0).get_child(0).visible = size.y > 640.0
	var need := (body.get_parent() as Control).get_combined_minimum_size().y
	var rest := card.get_combined_minimum_size().y - _window.get_combined_minimum_size().y
	var tall := minf(need, maxf(size.y - rest - 16.0, 80.0))
	# A bar that comes and goes makes the words beside it wrap anew, and that brings or takes the bar again, for
	# ever. Words that haven't been wrapped yet bring it once by mistake, so after the third time it stays.
	if _bars_at != size:
		_bars_at = size
		_bars = 0
	var had := _window.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	var scrolls := tall < need - 0.5 or had and _bars > 2
	if scrolls and not had:
		_bars += 1
	var mode := ScrollContainer.SCROLL_MODE_SHOW_ALWAYS if scrolls else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	if _window.vertical_scroll_mode != mode:
		_window.vertical_scroll_mode = mode
	_window.clip_contents = scrolls      # rays and focus rings may reach outside when all of it fits
	if not is_equal_approx(_window.custom_minimum_size.y, tall):
		_window.custom_minimum_size.y = tall

## For a sign with tabs: its list takes the height the screen has left, so nothing jumps between pages.
func _fit_list(list: ScrollContainer, most: float) -> void:
	card.get_child(0).get_child(0).visible = size.y > 640.0       # the tabs say enough on a short screen
	var others := card.get_combined_minimum_size().y - _window.get_combined_minimum_size().y
	others += (body.get_parent() as Control).get_combined_minimum_size().y - list.get_combined_minimum_size().y
	var tall := clampf(size.y - others - 24.0, 120.0, most)
	if not is_equal_approx(list.custom_minimum_size.y, tall):
		list.custom_minimum_size.y = tall

## Opens over `behind`, which can't be focused until the popup closes.
func open(root: Control, behind: Control) -> void:
	if not root.is_inside_tree():      # the lobby is being left
		queue_free()
		return
	_behind = behind
	_had_focus = root.get_viewport().gui_get_focus_owner()
	_behind.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	root.add_child(self)
	_fit()
	UiKit.pop_in(card)

func close() -> void:
	if is_queued_for_deletion():
		return
	_behind.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	if is_instance_valid(_had_focus) and _had_focus.is_visible_in_tree():
		_had_focus.grab_focus(true)
	closed.emit()
	queue_free()

## Buttons side by side: [[text, color, sound, action], ...], in any order. The coral or teal one goes
## to the right. The focus starts on it, unless it is coral: then on the safe answer.
## Returns the buttons in the order of the list.
func buttons(list: Array) -> Array[Button]:
	var made: Array[Button] = []
	var risky := list.any(func(entry): return entry[1] == UiKit.CORAL)
	var main: Button
	bar.visible = true
	for entry in list:
		var color: Color = UiKit.SAND if risky and entry[1] == UiKit.TEAL else entry[1]
		var b := LobbyKit.button(entry[0], color, 24, entry[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = LobbyKit.tap(58)
		if color in [UiKit.CORAL, UiKit.TEAL]:
			main = b
		b.pressed.connect(func():
			close()
			if entry[3] is Callable:
				entry[3].call())
		bar.add_child(b)
		made.append(b)
	if main:
		bar.move_child(main, -1)
	var first: Button = bar.get_child(0) if risky or main == null else main
	if first.is_node_ready():
		first.grab_focus.call_deferred(true)
	else:
		first.ready.connect(first.grab_focus.bind(true), CONNECT_DEFERRED)      # not a lambda: the popup may be gone by then
	return made

static func settings() -> LobbyPopup: return SettingsPopup.new()
