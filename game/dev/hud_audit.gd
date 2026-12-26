class_name HudAudit
## Development only: what the display of a mission shows right now, where, and whether any of it touches,
## leaves the screen or cuts its words. Used by hud_busy (pictures) and hud_check.

const FAINT := 0.06

## Name -> place on the screen, of everything a player can tell apart.
static func parts(world: Node) -> Dictionary:
	var hud: Hud = world.hud
	var out := {}
	var add := func(called: String, node: Variant, area := Rect2()) -> void:
		if node is Control and is_instance_valid(node) and node.is_visible_in_tree() and seen(node) > FAINT:
			var box: Rect2 = area if area.has_area() else Rect2(Vector2.ZERO, node.size)
			out[called] = node.get_global_transform() * box
	for i in hud._friends.get_child_count():
		add.call("friend %d" % i, hud._friends.get_child(i))
	if hud._own:
		add.call("own face", hud._own._portrait)
		add.call("own hearts", hud._own._hearts, Rect2(Vector2.ZERO, hud._own._hearts.custom_minimum_size))
	add.call("map", hud.mini)
	if hud.big.unrolled and not hud._touch: add.call("big map", hud.big)
	add.call("purse", hud._purse.get_parent().get_parent())
	add.call("goals", hud.goals)
	add.call("goal sign", hud._goal._sign if hud._goal._sign.position.y > -60.0 else null)
	add.call("waiting", hud._waiting._tag)
	if hud._boss.active:
		add.call("boss bar", hud._boss, Rect2(-hud._boss.long / 2.0, 10, hud._boss.long + 50.0, 64))
	if is_instance_valid(hud._help): add.call("keys note", hud._help)
	add.call("spot", hud._spot._note)
	add.call("call", hud.together.sign_box)
	add.call("together", hud.together, Rect2(Vector2.ZERO, Vector2.ONE * hud.together.SIZE) if hud._touch else Rect2())
	var square := func(node: Variant) -> Rect2: return Rect2(Vector2.ZERO, Vector2.ONE * float(node.SIZE)) if hud._touch else Rect2()      # no key hangs below it there
	for i in hud.belt.size(): add.call("belt %d" % (i + 1), hud.belt[i], square.call(hud.belt[i]))
	for i in hud.gadgets.size(): add.call("gadget %d" % (i + 1), hud.gadgets[i], square.call(hud.gadgets[i]))
	if hud.ultimate: add.call("ultimate", hud.ultimate, square.call(hud.ultimate))
	add.call("down note", hud._down._note)
	for old: String in ["_toasts", "_news"]:
		if old in hud and hud.get(old) is BoxContainer:
			for card: Control in hud.get(old).get_children():
				if not is_instance_valid(hud._help) or card != hud._help: add.call("%s %d" % [old, card.get_index()], card)
	if "_thumb_note" in hud and is_instance_valid(hud.get("_thumb_note")): add.call("thumb note", hud.get("_thumb_note"))
	if "news" in hud and hud.get("news").is_speaking() and hud.get("news")._in > 0.95: add.call("news", hud.get("news").sign_now())
	for note in hud.root.find_children("*", "StickerNote", true, false):
		if is_instance_valid(note._slip): add.call("sticker", note._slip)
	for words in hud._frame.find_children("*", "HudWords", true, false): add.call("last words", words.get_child(0))
	if hud._touch and not hud.big.unrolled:      # the map covers them
		for button: String in ["attack", "dodge", "pause", "emote"]:
			var b: Dictionary = hud._touch._buttons[button]
			out["button " + button] = hud._touch.get_global_transform() * Rect2(b.at - Vector2.ONE * b.r, Vector2.ONE * b.r * 2.0)
	return out

## Things floating in the world: names and numbers.
static func floating(world: Node) -> Dictionary:
	var tags: Array = world.find_children("*", "NameTag", true, false).filter(func(t): return t.visible and t.modulate.a > FAINT)
	var numbers: Array = world.numbers.get_children().filter(func(l): return l is Label3D and l.visible)
	return {"names": tags.size(), "numbers": numbers.size()}

## How strongly it is seen, with everything around it.
static func seen(node: CanvasItem) -> float:
	var a := 1.0
	var at: Node = node
	while at is CanvasItem:
		a *= at.modulate.a
		at = at.get_parent()
	return a

## Written words that can be read now.
static func words(hud: Hud) -> int:
	var many := 0
	for label: Label in hud.root.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and seen(label) > FAINT and label.get_global_rect().end.y > 0.0:
			many += label.text.split(" ", false).size()
	return many

## What touches, leaves the screen or is cut. `may`: pairs that lie on each other on purpose.
static func problems(world: Node, may := []) -> Array:
	var all := parts(world)
	var out := []
	var hud: Hud = world.hud
	var screen: Rect2 = hud._frame.get_global_rect()
	for a: String in all:
		if not screen.grow(2.0).encloses(all[a]):
			out.append("%s leaves the screen %s" % [a, all[a]])
		for b: String in all:
			if a < b and all[a].grow(-3.0).intersects(all[b].grow(-3.0)) and not [a, b] in may and not [b, a] in may:
				if not _round_apart(hud, a, b, all): out.append("%s on %s" % [a, b])
	for label: Label in hud.root.find_children("*", "Label", true, false):
		if not label.is_visible_in_tree() or seen(label) <= FAINT or label.text == "": continue
		var needs := label.get_theme_font("font").get_string_size(label.tr(label.text) if label.can_auto_translate() else label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF and needs > label.size.x + 2.0 and label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
			out.append("cut words: %s" % label.text.left(30))
		var parent := label.get_parent_control()
		if parent is PanelContainer and not parent.get_global_rect().grow(3.0).encloses(label.get_global_rect()):
			out.append("words leave their paper: %s" % label.text.left(30))
	return out

## Round buttons may stand corner to corner.
static func _round_apart(hud: Hud, a: String, b: String, all: Dictionary) -> bool:
	if not hud._touch: return false
	var is_round := func(n: String) -> bool: return n.begins_with("button") or n.begins_with("gadget") or n in ["ultimate", "together"]
	var ra: Rect2 = all[a]
	var rb: Rect2 = all[b]
	if is_round.call(a) and is_round.call(b):
		return ra.get_center().distance_to(rb.get_center()) > (ra.size.x + rb.size.x) / 2.0 - 6.0
	for pair in [[a, ra, rb], [b, rb, ra]]:
		if is_round.call(pair[0]):
			var c: Vector2 = pair[1].get_center()
			return c.distance_to(c.clamp(pair[2].position, pair[2].end)) > pair[1].size.x / 2.0 - 4.0
	return false
