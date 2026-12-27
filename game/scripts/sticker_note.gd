class_name StickerNote
extends Control
## A small paper slip at the edge of the screen: a new sticker. It takes its time, waits until a fight
## is over, takes no clicks and makes no sound of its own beyond a soft tick.
##   add_child(StickerNote.new(func(): return true))      may it speak right now?

const STAY := 4.2

var _may: Callable
var _room := Callable()      ## in the lobby: how wide the bench is. There it lies low on the right of it, clear of every name
var _slip: Control
var _wait := 1.0

func _init(may: Callable, room := Callable()) -> void:
	_may = may
	_room = room
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 4

func _process(delta: float) -> void:
	_wait -= delta
	if is_instance_valid(_slip):
		_slip.visible = _may.call()      # never over a window that just opened
	if _wait > 0.0 or Stickers.news.is_empty() or is_instance_valid(_slip) or not _may.call():
		return
	_wait = 0.4
	_show(Stickers.news.pop_front())

func _show(id: String) -> void:
	var info: Dictionary = Stickers.all()[id]
	_slip = HudArt.panel(HudPlate.Kind.TAG, UiKit.CREAM, Vector2(10, 5))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	_slip.add_child(row)
	var picture := StickerArt.new(id, 54)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -3)
	words.add_child(UiKit.label("New sticker", UiKit.SMALL, UiKit.INK.lightened(0.25)))
	words.add_child(UiKit.label(info.name, 19))
	row.add_child(words)
	add_child(_slip)
	_slip.set_meta("over", true)      # it leaves by itself
	_slip.reset_size()
	# Low in the middle: over the feet of your toy, clear of thumbs, belt and hearts.
	var home := Vector2((size.x - _slip.size.x) / 2.0, size.y * 0.75 - _slip.size.y)
	if _room.is_valid():
		home = Vector2(maxf(_room.call() - _slip.size.x - 8.0, 8.0), size.y - _slip.size.y - 38.0)
	_slip.position = home + Vector2(0, 26)
	_slip.modulate.a = 0.0
	Sound.play("ui_equip")
	var tw := _slip.create_tween()
	tw.tween_property(_slip, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(_slip, "position", home, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(STAY)
	tw.tween_property(_slip, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_slip.queue_free)
