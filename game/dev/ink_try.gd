extends Node
## Development only: which sculpted things have the shell for an ink line, and how thick it asks to be (1 = full). Runs headless.
func _ready() -> void:
	var sums := {}
	for all: LookParts in [CraftThings.all(), LookParts.handmade()]:
		for name: String in all.piece_names():
			var m: Dictionary = all.piece(name)
			var kind := name.get_slice("_", 0)
			var row: Array = sums.get_or_add(kind, [0, 0, {}, []])
			row[0] += 1
			if not m.has("o"):
				row[3].append(name)
				continue
			row[1] += 1
			if m.has("k"):
				for i in range(3, m.k.size(), 4 * 7):
					var f: int = (int(m.k[i]) & 127) / 16 + 1
					row[2][f] = row[2].get(f, 0) + 1
	for kind: String in sums: print("INK %-8s %d pieces, %d with a shell, eighths %s  without: %s" % [kind, sums[kind][0], sums[kind][1], sums[kind][2], str(sums[kind][3]).left(160) if kind != "scene" else ""])
	get_tree().quit()
