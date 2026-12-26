class_name BotBubble
extends Label3D
## A few words over a bot's head. They make no sound, and films look past them.

const LASTS := 2.4

static func over(player: Player, words: String) -> void:
	for old in player.get_children():
		if old is BotBubble:
			old.queue_free()
	var bubble := BotBubble.new()
	bubble.text = words
	player.add_child(bubble)

func _ready() -> void:
	font = UiKit.title_font()
	font_size = 52
	outline_size = 18
	pixel_size = 0.0076
	modulate = Color("fff6dc")
	outline_modulate = UiKit.INK
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	render_priority = 6
	outline_render_priority = 5
	layers = Cinema.TAGS
	vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	position.y = 2.95
	scale = Vector3.ONE * 0.2
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(LASTS)
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
