class_name HudTray
extends Control
## What you can press, on one little shelf: the belt, then the two gadgets with the ultimate between them,
## a head taller. With a gamepad the belt lies like the d-pad that uses it.

const GAP := 7.0
const APART := 20.0            ## between the belt and the gadgets
const FOOT := 12.0             ## how far the keys hang below their buttons
const RISE := 11.0             ## how much higher the ultimate stands

var _belt: Array[HudBeltSlot] = []
var _gadgets: Array[HudGadget] = []
var _ultimate: HudUltimate
var _together: HudFinisher
var _shelf := Rect2()
var _cross := Rect2()          ## the board under the d-pad's four

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func take(belt: Array[HudBeltSlot], gadgets: Array[HudGadget], ultimate: HudUltimate, together: HudFinisher) -> void:
	_belt = belt
	_gadgets = gadgets
	_ultimate = ultimate
	_together = together
	_together.visibility_changed.connect(arrange)
	arrange()

## Everything rests: nothing winds up and the ultimate isn't waiting to be used.
func is_idle() -> bool:
	return _gadgets.all(func(g): return g.is_ready()) and not _ultimate.is_ready() and not _together.visible

func arrange() -> void:
	if _belt.is_empty() or _ultimate.get_parent() != self:
		return
	var floor_at := HudUltimate.SIZE + RISE - 2.0
	var x := 14.0
	var slots := _belt.filter(func(s): return s.visible)
	var small := HudBeltSlot.SIZE
	_cross = Rect2()
	if InputMode.is_pad():
		# Up, left, down, right, as on the thumb. Without the key for solo players its place stays free.
		var s := 0.78
		var cell := small * s + 3.0
		for i in _belt.size():
			_belt[i].scale = Vector2.ONE * s
			_belt[i].position = Vector2(x + [1, 2, 1, 0][i] * cell, floor_at - cell * 2.62 + [0.0, 0.88, 1.72, 0.88][i] * cell)
		_cross = Rect2(x, floor_at - cell * 2.62, cell * 3.0 - 3.0, cell * 2.62 + 6.0)
		x += cell * 3.0 - 3.0
	else:
		for slot: HudBeltSlot in slots:
			slot.scale = Vector2.ONE
			slot.position = Vector2(x, floor_at - small)
			x += small + GAP
		x -= GAP
	x += APART
	_gadgets[0].position = Vector2(x, floor_at - HudGadget.SIZE)
	x += HudGadget.SIZE + GAP
	_ultimate.position = Vector2(x, floor_at - HudUltimate.SIZE - RISE)
	x += HudUltimate.SIZE + GAP
	_gadgets[1].position = Vector2(x, floor_at - HudGadget.SIZE)
	x += HudGadget.SIZE
	_shelf = Rect2(0, floor_at - 24.0, x + 14.0, 30.0)
	_together.position = Vector2(x + 18.0, floor_at - HudFinisher.SIZE)
	size = Vector2(x + 14.0 + (HudFinisher.SIZE + 8.0 if _together.visible else 0.0), floor_at + FOOT)
	custom_minimum_size = size
	queue_redraw()

## A plank they stand on, so eight things read as one.
func _draw() -> void:
	if not _shelf.has_area():
		return
	var ci := get_canvas_item()
	HudArt.begin(ci)
	if _cross.has_area():
		HudArt.enamel(ci, HudArt.ellipse(_cross.get_center(), _cross.size.x * 0.54, _cross.size.x * 0.54, 40), Color("b97843"), 4.0, 4.0)
	HudArt.enamel(ci, HudArt.rounded(_shelf, 10), Color("b97843"), 4.0, 4.0)
	for y: float in [9.0, 19.0]:      # the grain
		HudArt.bar(ci, _shelf.position + Vector2(12, y), Vector2(_shelf.end.x - 12, _shelf.position.y + y + 1.0), 1.6, Color("93582f"))
	for px: float in [_shelf.position.x + 7.0, _shelf.end.x - 7.0]:
		HudArt.rivet(ci, Vector2(px, _shelf.get_center().y), 2.4)
	HudArt.end()
