class_name TouchMenus
extends Node
## Makes every menu work with a finger, without the menus knowing: lists scroll when dragged on their
## buttons, text fields rise above the on-screen keyboard, and holding a finger still shows the hint a
## mouse would get by hovering. Only exists where there is a touchscreen.

const HOLD := 0.45           ## seconds until the hint appears
const STILL := 14.0
var _hint: Label
var _layer := CanvasLayer.new()
var _tag: PanelContainer
var _finger := -1
var _start := Vector2.ZERO
var _held := 0.0
var _lifted: CanvasLayer     # the menu that was moved up for the keyboard
var _check := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	_layer.layer = 80
	add_child(_layer)
	_tag = HudArt.panel(HudPlate.Kind.TAG, UiKit.CREAM, Vector2(14, 7))
	_tag.theme = UiKit.theme()
	_hint = UiKit.label("", 21)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.add_child(_hint)
	_tag.visible = false
	_layer.add_child(_tag)

## A button inside a list normally keeps the finger for itself, and the list never scrolls.
func _on_node_added(node: Node) -> void:
	if not node is Control or node is Range or node is LineEdit or node.mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	var above := node.get_parent()
	while above is Control:
		if above is ScrollContainer:
			node.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		above = above.get_parent()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_hide_hint()
		_finger = event.index if event.pressed and _finger == -1 else -1
		_start = event.position
		_held = 0.0
	elif event is InputEventScreenDrag and event.index == _finger and event.position.distance_to(_start) > STILL:
		_finger = -1
		_hide_hint()

func _process(delta: float) -> void:
	if _finger != -1 and not _tag.visible:
		_held += delta
		if _held > HOLD:
			_show_hint()
	_check -= delta
	if _check <= 0.0:
		_check = 0.1
		_lift_field()
		Handheld.check_margins(get_window())

func _show_hint() -> void:
	var under := get_viewport().gui_get_hovered_control()
	while under and under.tooltip_text == "":
		under = under.get_parent() as Control
	if under == null:
		_finger = -1
		return
	# The button must not go off when the finger lets go after reading.
	under.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
	under.propagate_notification(Control.NOTIFICATION_SCROLL_END)
	_hint.text = under.tooltip_text
	_tag.visible = true
	_tag.reset_size()
	var room := get_viewport().get_visible_rect().size - _tag.size
	_tag.position = (_start - Vector2(_tag.size.x / 2.0, _tag.size.y + 60.0)).clamp(Vector2.ONE * 8.0, room - Vector2.ONE * 8.0)
	UiKit.pop_in(_tag)

func _hide_hint() -> void:
	_tag.visible = false

## Moves the whole menu up while the keyboard would cover the field being typed in.
func _lift_field() -> void:
	var tall := DisplayServer.virtual_keyboard_get_height() / Handheld.units(get_window()) if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0
	var field := get_viewport().gui_get_focus_owner() as LineEdit
	var need := lift_for(field, tall) if field and tall > 0.0 else 0.0
	var layer: CanvasLayer = field.get_canvas_layer_node() if field else null
	if _lifted and is_instance_valid(_lifted) and (_lifted != layer or need == 0.0):
		_lifted.offset.y = 0.0
		_lifted = null
	if layer and need > 0.0:
		_lifted = layer
		layer.offset.y = -need

## How far a field must rise to sit above a keyboard this tall. All in interface units.
func lift_for(field: Control, tall: float) -> float:
	var bottom := field.get_global_rect().end.y + 14.0
	return maxf(bottom - (get_viewport().get_visible_rect().size.y - tall), 0.0)
