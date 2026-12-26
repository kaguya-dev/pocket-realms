class_name HudWords
extends CenterContainer
## The odd line a boss leaves behind, on a torn strip of paper.

func _init(words: String, who: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor_top = 0.56
	anchor_bottom = 0.9      # above the shelf
	var note := HudArt.panel(HudPlate.Kind.NOTE, Color("f3dfb0"), Vector2(30, 14))
	add_child(note)
	var col := LobbyKit.column(4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(col)
	var line := LobbyKit.title("“%s”" % words, Settings.subtitle_size(25))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = 560
	var by := UiKit.label(who, 17, UiKit.MUTED)
	for label: Label in [line, by]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(label)
	UiKit.pop_in(note)
	# The letters come one after another, as if somebody were running down.
	line.visible_ratio = 0.0
	ready.connect(func():
		var tw := create_tween()
		tw.tween_property(line, "visible_ratio", 1.0, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(3.0)
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
		tw.tween_callback(queue_free))
