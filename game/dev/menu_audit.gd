class_name MenuAudit
## Development only: finds letters too small to read, things too small to press and buttons that
## fall off the screen, and words squeezed into a column of letters. Prints one AUDIT line per problem, and "AUDIT ok" when there is none.

static func report(root: Node, where: String, quiet := false) -> int:
	var found := {}
	_walk(root, root.get_viewport().get_visible_rect(), found)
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
	if not (node is BaseButton or node is Range or node is LineEdit) or node is ScrollBar or node.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return
	var least := LobbyKit.tap()
	var name := words if words != "" else node.tooltip_text if node.tooltip_text != "" else str(node.get_script().get_global_name() if node.get_script() else node.get_class())
	if minf(node.size.x, node.size.y) < least - 0.5:
		_note(found, "only %dx%d, needs %d: %s" % [node.size.x, node.size.y, least, name.left(24)])
	if not _scrolls(node) and not screen.grow(1.0).encloses(Rect2(node.global_position, node.size)):
		_note(found, "off the screen: %s" % name.left(24))

## A wrapped label narrower than its longest word breaks inside the word; a cut one should show at least half.
static func _check_words(label: Label, screen: Rect2, found: Dictionary) -> void:
	var font := label.get_theme_font("font")
	var tall := label.get_theme_font_size("font_size")
	var width := func(t: String) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	var text := label.tr(label.text) if label.can_auto_translate() else label.text
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		for word in text.replace("\n", " ").replace("-", "- ").split(" ", false):
			if width.call(word) > label.size.x + 1.0:
				_note(found, "squeezed to %d wide: %s" % [label.size.x, text.left(24)])
				break
	elif (label.clip_text or label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING) and width.call(text) > label.size.x * 2.0:
		_note(found, "less than half to read: %s" % text.left(24))
	var tall_as_words := minf(label.size.y, label.get_line_count() * label.get_line_height())      # its box may be taller
	if not _scrolls(label) and label.modulate.a > 0.0 and label.vertical_alignment == VERTICAL_ALIGNMENT_TOP and not screen.grow(2.0).encloses(Rect2(label.global_position, Vector2(label.size.x, tall_as_words) * label.get_global_transform().get_scale())):
		_note(found, "words off the screen: %s at %s" % [text.left(24), label.get_global_rect()])

static func _scrolls(node: Node) -> bool:
	while node:
		if node is ScrollContainer and node.clip_contents:
			return true
		node = node.get_parent()
	return false

static func _note(found: Dictionary, what: String) -> void: found[what] = found.get(what, 0) + 1
