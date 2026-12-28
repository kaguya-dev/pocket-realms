class_name MenuAudit
## Development only: finds letters too small to read, things too small to press and buttons that
## fall off the screen, and words squeezed into a column of letters. Also whatever is cut off: things that reach out of
## the frame that clips them or out of their button, sentences that end in "...", focus frames without room, and things
## that lie on each other. Prints one AUDIT line per problem, and "AUDIT ok" when there is none.
## What a control draws by hand it can check itself: func audit() -> Array of problems.

const RING := 5.0        ## so much of the focus frame has to be seen

static func report(root: Node, where: String, quiet := false) -> int:
	var found := {}
	var screen := root.get_viewport().get_visible_rect()
	_walk(root, screen, found)
	_check_heaps(root, found)
	for problem in found:
		print("AUDIT %s: %s%s" % [where, problem, " (x%d)" % found[problem] if found[problem] > 1 else ""])
	if found.is_empty() and not quiet:
		print("AUDIT ok ", where)
	return found.size()

static func _walk(node: Node, screen: Rect2, found: Dictionary) -> void:
	if node is CanvasItem and not node.is_visible_in_tree():
		return
	if node is Control:
		_check(node, screen, found)
	for child in node.get_children():
		_walk(child, screen, found)

static func _check(node: Control, screen: Rect2, found: Dictionary) -> void:
	var words: String = node.text if node is Label or node is Button or node is LineEdit else ""
	if words != "" and not node is LobbyKit.Tag:
		var size := node.get_theme_font_size("font_size")
		if size < UiKit.SMALL:
			_note(found, "letters %d in \"%s\"" % [size, words.left(24)])
	if node is Label and words != "":
		_check_words(node, screen, found)
	_check_cuts(node, found)
	if node.has_method("audit"):
		for problem: String in node.audit():
			_note(found, problem)
	if not (node is BaseButton or node is Range or node is LineEdit) or node is ScrollBar or node.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return
	var least := LobbyKit.tap()
	var name := words if words != "" else node.tooltip_text if node.tooltip_text != "" else str(node.get_script().get_global_name() if node.get_script() else node.get_class())
	if minf(node.size.x, node.size.y) < least - 0.5:
		_note(found, "only %dx%d, needs %d: %s" % [node.size.x, node.size.y, least, name.left(24)])
	if not _scrolls(node) and not screen.grow(1.0).encloses(Rect2(node.global_position, node.size)):
		_note(found, "off the screen: %s at %s of %s" % [name.left(24), Rect2(node.global_position, node.size), screen])

## A wrapped label narrower than its longest word breaks inside the word; a cut one should show at least half.
static func _check_words(label: Label, screen: Rect2, found: Dictionary) -> void:
	var font := label.get_theme_font("font")
	var tall := label.get_theme_font_size("font_size")
	var width := func(t: String) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	var text := label.tr(label.text) if label.can_auto_translate() else label.text
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF and label.autowrap_mode != TextServer.AUTOWRAP_ARBITRARY:
		for word in text.replace("\n", " ").replace("-", "- ").split(" ", false):
			if width.call(word) > label.size.x + 1.0:
				_note(found, "squeezed to %d wide: %s" % [label.size.x, text.left(24)])
				break
	elif (label.clip_text or label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING) and width.call(text) > label.size.x * 2.0:
		_note(found, "less than half to read: %s" % text.left(24))
	var tall_as_words := minf(label.size.y, label.get_line_count() * label.get_line_height())      # its box may be taller
	if not _scrolls(label) and label.modulate.a > 0.0 and label.vertical_alignment == VERTICAL_ALIGNMENT_TOP and not screen.grow(2.0).encloses(Rect2(label.global_position, Vector2(label.size.x, tall_as_words) * label.get_global_transform().get_scale())):
		_note(found, "words off the screen: %s at %s" % [text.left(24), label.get_global_rect()])

static func _name_of(node: Control) -> String:
	if node.get("text") is String and node.text != "":
		return node.text.left(28)
	if node.tooltip_text != "":
		return node.tooltip_text.left(28)
	var words := node.find_children("*", "Label", true, false).filter(func(l): return l.text != "")
	return words[0].text.left(28) if words else str(node.get_script().get_global_name() if node.get_script() and node.get_script().get_global_name() != &"" else node.get_class())

static func _is_press(node: Node) -> bool:
	return (node is BaseButton or node is Range or node is LineEdit) and not node is ScrollBar and node.mouse_filter != Control.MOUSE_FILTER_IGNORE

## Does it show something of its own, so that a missing piece would be noticed?
static func _shows(node: Control) -> bool:
	return node is Label and node.text != "" or _is_press(node) or node is IconView or node is TextureRect

## Where it is on the screen, without the swelling under a pointer.
static func _place(node: Control) -> Rect2:
	var from := node.get_global_transform_with_canvas().origin
	return Rect2(from + node.pivot_offset * (node.get_global_transform().get_scale() - Vector2.ONE), node.size)

static func _check_cuts(node: Control, found: Dictionary) -> void:
	if not _shows(node) or node.size.x < 1.0 or _fades(node):
		return
	var here := _place(node)
	if node is Label:
		var need := _text_size(node)
		if node.can_auto_translate() and node.autowrap_mode == TextServer.AUTOWRAP_OFF and (node.clip_text or node.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING) and need.x > node.size.x + 1.0:
			_note(found, "words cut by %d: %s" % [need.x - node.size.x, node.tr(node.text).left(40)])
		if node.autowrap_mode != TextServer.AUTOWRAP_OFF and node.max_lines_visible >= 0 and node.get_line_count() > node.max_lines_visible:
			_note(found, "%d of %d lines shown: %s" % [node.max_lines_visible, node.get_line_count(), node.text.left(32)])
		here = _ink_of(node, here, need)
	elif node is Button and node.text != "" and not node is LobbyKit.Tag:
		var font: Font = node.get_theme_font("font")
		var wide := font.get_string_size(node.tr(node.text) if node.can_auto_translate() else node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, node.get_theme_font_size("font_size")).x
		if wide > node.size.x - 10.0:
			_note(found, "words wider than their button by %d: %s" % [wide - node.size.x + 10.0, _name_of(node)])
	var above := node.get_parent()
	var pressed := false
	while above is Control:
		var frame := _place(above)
		if above is ScrollContainer:
			# Along the way it scrolls nothing is lost; across it, it is. A frame needs room at both ends, too.
			var need: float = node.get_meta("ring", RING) if _is_press(node) and not pressed else 0.0
			var inside: Control = above.get_child(0)
			var all := _place(inside)
			if above.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED or not above.clip_contents:
				all = Rect2(Vector2(all.position.x, frame.position.y), Vector2(all.size.x, frame.size.y))
			if above.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
				all = Rect2(Vector2(frame.position.x, all.position.y), Vector2(frame.size.x, all.size.y))
			if above.clip_contents:
				_reaches_out(node, here.grow(need), all, "its list" if need == 0.0 else "its list (the focus frame)", found)
			return
		if above.clip_contents:
			_reaches_out(node, here, frame, "its frame", found)
			return
		if above is BaseButton and not _is_press(node) and not node.has_meta("over"):
			_reaches_out(node, here, frame, "its button", found)
			pressed = true
		elif (above is Panel or above is PanelContainer) and node is Label and not node.has_meta("over"):
			_reaches_out(node, here, frame, "its card", found)
		above = above.get_parent()

static func _reaches_out(node: Control, here: Rect2, frame: Rect2, of: String, found: Dictionary) -> void:
	var over := maxf(maxf(frame.position.x - here.position.x, here.end.x - frame.end.x), maxf(frame.position.y - here.position.y, here.end.y - frame.end.y))
	if over > 1.5:
		_note(found, "reaches %d out of %s: %s" % [ceili(over), of, _name_of(node)])

static func _text_size(label: Label) -> Vector2:
	var text := label.tr(label.text) if label.can_auto_translate() else label.text
	return label.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size"))

## Only where the letters are: the box of a label is often larger.
static func _ink_of(label: Label, box: Rect2, need: Vector2) -> Rect2:
	var wide := minf(need.x, box.size.x) if label.autowrap_mode == TextServer.AUTOWRAP_OFF else box.size.x
	var tall := minf(box.size.y, label.get_line_count() * (label.get_line_height() + label.get_theme_constant("line_spacing")))
	var x := {HORIZONTAL_ALIGNMENT_CENTER: 0.5, HORIZONTAL_ALIGNMENT_RIGHT: 1.0}.get(label.horizontal_alignment, 0.0) as float
	var y := {VERTICAL_ALIGNMENT_CENTER: 0.5, VERTICAL_ALIGNMENT_BOTTOM: 1.0}.get(label.vertical_alignment, 0.0) as float
	return Rect2(box.position + (box.size - Vector2(wide, tall)) * Vector2(x, y), Vector2(wide, tall))

## On its way in or out.
static func _fades(node: CanvasItem) -> bool:
	var above: Node = node
	while above is CanvasItem:
		if above.modulate.a < 0.05:
			return true
		above = above.get_parent()
	return false

## What is seen of it, inside every list and frame around it.
static func _seen(node: Control) -> Rect2:
	var out := _ink_of(node, _place(node), _text_size(node)) if node is Label else _place(node)
	var above := node.get_parent()
	while above is Control:
		if above.clip_contents:
			out = out.intersection(_place(above))
		above = above.get_parent()
	return out

## Buttons and words that lie on each other. With a sign open, only what is on the sign counts.
static func _check_heaps(root: Node, found: Dictionary) -> void:
	var signs := root.find_children("*", "Control", true, false).filter(func(n): return n is LobbyPopup and n.is_visible_in_tree() and not n.is_queued_for_deletion())
	var things: Array[Control] = []
	_gather(signs[-1] if signs else root, things)
	things = things.filter(func(t): return minf(_seen(t).size.x, _seen(t).size.y) > 6.0)
	var places := things.map(_seen)
	for i in things.size():
		for k in range(i + 1, things.size()):
			var both: Rect2 = places[i].grow(-2.0).intersection(places[k].grow(-2.0))
			if both.size.x > 2.0 and both.size.y > 2.0:
				_note(found, "on each other by %dx%d: %s / %s" % [both.size.x, both.size.y, _name_of(things[i]), _name_of(things[k])])

## Every button as a whole, and the words that stand alone. meta "over": lies on something on purpose.
static func _gather(node: Node, out: Array[Control]) -> void:
	if node is CanvasItem and (not node.is_visible_in_tree() or node.modulate.a < 0.05) or node.has_meta("over"):
		return
	if node is Control and (_is_press(node) or node is Label and node.text != ""):
		out.append(node)
		if _is_press(node):
			return
	for child in node.get_children():
		_gather(child, out)

static func _scrolls(node: Node) -> bool:
	while node:
		if node is ScrollContainer and node.clip_contents:
			return true
		node = node.get_parent()
	return false

static func _note(found: Dictionary, what: String) -> void: found[what] = found.get(what, 0) + 1
