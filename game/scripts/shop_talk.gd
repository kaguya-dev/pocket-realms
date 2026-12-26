class_name ShopTalk
extends Control
## What Tic says, and the paper bubble she says it in. Awake she changes the subject when it gets
## serious. Asleep she mumbles about the day the giant clock stopped, and never explains it. More lines come
## with the story, see data/story.json.

const LINES := {
	"hello": ["Oh. A customer. Wipe your feet.", "Touch nothing. Fine, touch everything.", "Back again? Good. I mean: hm.", "Everything here is older than you. Except the crates.",
		"If it rattles, it's supposed to rattle.", "I was not asleep. I was resting my buttons.", "The big clock? What clock? Look, candy!", "My glasses are straight. Your head is crooked."],
	"buy": ["Stamped! Nobody gets a receipt like mine.", "Sold! Hoo. A proper hoo.", "A fine choice. I would have chosen faster.", "Paid in full. I counted twice, and once for fun.",
		"Take good care of it. Or at least don't lick it.", "That one was my favourite. They are all my favourite.", "Stamp, stamp. My best one this week.", "Go on, take it. Before I get fond of it."],
	"poor": ["With that? Not even the box.", "I take coins. Not hopes.", "Count again. I already did.", "Come back when your purse makes a noise.",
		"For that you may look at it. Briefly.", "Hm. Is that a button? No buttons.", "No credit. Not since the rabbit.", "Go and win something. I'm not going anywhere."],
	"gems": ["That takes Ultra Gems. The shiny kind.", "Beaten bosses drop gems. Staring doesn't.", "Not enough sparkle in that purse."],
	"full": ["Where would you put it? On your head?", "No room. Sell me something first.", "You can't carry more of that. I can see your pockets."],
	"crate": ["Stand back! I never know what's inside.", "Mind your ears!", "I'll be down here. Checking the floor.", "Last time it was a wasp.",
		"Is it ticking? It shouldn't be ticking.", "Open it slowly. Not that slowly.", "No refunds, no returns, no idea.", "If it moves, it's yours."],
	"rare": ["My glasses! Where did you... oh. Oh my.", "All these years in the shop, and YOU get that?", "That was in THERE?", "I dusted that crate and never looked inside!",
		"Well. Hoo. Well.", "Don't show the others. They'll all want one.", "I need to sit down. I am sitting down.", "They don't make them like that any more."],
	"wake": ["I'm awake! I was counting. In my head.", "Hoo! Who? Oh. You.", "We're open! We were always open!", "What did I say? I said nothing.",
		"Don't sneak up on an old owl.", "I was testing the cushion.", "Is it late? It's always the same time in here.", "My key got stuck. It does that now."],
	"mirror": ["Hm. Turn around. Hm.", "It suits you. Don't let it go to your head.", "I had one like that. Moths got it.", "Bold. Very bold.",
		"The mirror doesn't lie. I sometimes do.", "Stand up straight, then it looks better.", "That's not a look, that's an opinion.", "You look like trouble. Nice trouble."],
	"poked": ["Hoo! That tickles.", "I am not for sale.", "Once is enough. I'm not a button.", "Careful. I was wound up only this morning."],
	"asleep": ["...five pieces... don't let him wind it...", "...it ticked... and then it didn't...", "...I only turned around for a moment...", "...so quiet, after the last tick...",
		"...hide them well... one here, one there...", "...the big hand pointed at me...", "...he counts... he always counts...", "...not the key... anything but the key..."]}
const PAD := Vector2(18, 12)

static var _bags := {}           # kind -> lines not said yet, so nothing repeats too soon

var _words := LobbyKit.wrapped(UiKit.label("", UiKit.BODY))
var _left := 0.0
var _most := 300.0              ## how wide it may be
var _dreaming := false
var _tip := Vector2.ZERO         # where she is, seen from this bubble

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)

static func line(kind: String) -> String:
	if not _bags.has(kind) or _bags[kind].is_empty():
		_bags[kind] = LINES[kind] + Story.tic_lines(kind)
		_bags[kind].shuffle()
	return _bags[kind].pop_back()

func say(kind: String) -> void:
	_dreaming = kind == "asleep"
	_words.text = line(kind)
	_words.add_theme_color_override("font_color", Color("5a5078") if _dreaming else UiKit.INK)
	_left = 5.0 if _dreaming else 3.6
	visible = true
	_fit()
	pivot_offset = _tip
	scale = Vector2.ONE * 0.3
	modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", Vector2.ONE, 0.6 if _dreaming else 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.15)

func hush() -> void: _left = 0.0

func _fit() -> void:
	var font := UiKit.text_font()
	var text := tr(_words.text)
	var one := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x
	var wide := clampf(maxf(one / ceilf(one / 235.0) + 26.0, 120.0), 0.0, clampf(_most - PAD.x * 2.0, 150.0, 262.0))
	var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, UiKit.BODY).y
	size = Vector2(wide, tall) + PAD * 2.0
	_words.position = PAD
	_words.size = Vector2(wide, tall)

## Above her head, inside `room`.
func place(head: Vector2, room: Rect2) -> void:
	if room.size.x < _most - 0.5 or room.size.x > _most + 0.5:
		_most = room.size.x
		_fit()
	var at := Vector2(head.x - size.x * 0.42, head.y - size.y - 14.0)
	position = at.clamp(room.position, (room.end - size).max(room.position))
	_tip = head - position
	queue_redraw()

func _process(delta: float) -> void:
	_left -= delta
	if visible and _left < 0.0:
		modulate.a = move_toward(modulate.a, 0.0, delta * 4.0)
		visible = modulate.a > 0.0

func _draw() -> void:
	var ci := get_canvas_item()
	var foot := Vector2(clampf(_tip.x, 34.0, size.x - 34.0), size.y - 3.0)
	var paper := Color("dcd4ee") if _dreaming else LobbyKit.PAPER
	var body := HudArt.rounded(Rect2(Vector2.ZERO, size), 20.0)
	if _dreaming:            # a thought, not a word
		for i in 2:
			var at := foot.lerp(_tip, 0.35 + 0.4 * i) + Vector2(0, 4)
			HudArt.disc(ci, at, 9.0 - i * 3.0, UiKit.INK)
			HudArt.disc(ci, at, 6.0 - i * 3.0, paper)
	var tail := PackedVector2Array([foot + Vector2(-13, -8), foot + Vector2(13, -8), Vector2(lerpf(foot.x, _tip.x, 0.7), minf(_tip.y, size.y + 20.0))])
	if not _dreaming:
		HudArt.fill(ci, HudArt.grown(tail, 4.0), UiKit.INK)
	HudArt.fill(ci, HudArt.moved(HudArt.grown(body, 4.0), Vector2(0, 3)), UiKit.INK)
	HudArt.fill(ci, body, paper)
	if not _dreaming:
		HudArt.fill(ci, tail, paper)
