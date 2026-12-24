class_name MenuAudit
## Development only: finds letters too small to read, things too small to press and buttons that
## fall off the screen. Prints one AUDIT line per problem, and "AUDIT ok" when there is none.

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
	if not (node is BaseButton or node is Range or node is LineEdit) or node is ScrollBar or node.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return
	var least := LobbyKit.tap()
	var name := words if words != "" else node.tooltip_text if node.tooltip_text != "" else str(node.get_script().get_global_name() if node.get_script() else node.get_class())
	if minf(node.size.x, node.size.y) < least - 0.5:
		_note(found, "only %dx%d, needs %d: %s" % [node.size.x, node.size.y, least, name.left(24)])
	if not _scrolls(node) and not screen.grow(1.0).encloses(Rect2(node.global_position, node.size)):
		_note(found, "off the screen: %s" % name.left(24))

static func _scrolls(node: Node) -> bool:
	while node:
		if node is ScrollContainer and node.clip_contents:
			return true
		node = node.get_parent()
	return false

static func _note(found: Dictionary, what: String) -> void: found[what] = found.get(what, 0) + 1
