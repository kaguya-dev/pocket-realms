class_name SkipVoteSign
extends Control
## What a vote looks like: "Skip 2/4", the key for it and the head of everybody who voted. In a film it lies in
## the lower black bar, where no words and no faces are; without one under the signs of the mission.
## The results have a sheet of their own, see HudResults; its row of heads is drawn by `heads`.

const HIGH := 40.0
const FACE := 34.0
const PAD := 12.0

var vote: SkipVote
var _key := HudKeycap.new("vote", 17)
var _keep_key := HudKeycap.new("pause", 17)
var _plate := Rect2()
var _keep := Rect2()
var _words := ""
var _seen := 0                ## how many voted the last time
var _bump := 0.0

func _init(the_vote: SkipVote) -> void:
	vote = the_vote
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	Handheld.keep_safe(self)
	add_child(_key)
	add_child(_keep_key)

## "vote", "keep" or "". Fingers get more than they see.
func what_is_at(spot: Vector2) -> String:
	if not visible:
		return ""
	spot = get_global_transform_with_canvas().affine_inverse() * spot
	var more := Vector2(4, 22) if InputMode.is_touch() else Vector2(2, 4)
	if _keep.has_area() and _keep.grow_individual(more.x, more.y, more.x, more.y).has_point(spot):
		return "keep"
	return "vote" if _plate.grow_individual(more.x, more.y, more.x, more.y).has_point(spot) else ""

func _process(delta: float) -> void:
	visible = (vote.is_shared() or _alone()) and vote.now.kind != "results" and not vote.world.hud.pause_menu.visible and not vote.world.hud.big.unrolled
	if not visible:
		_seen = 0
		return
	var many := vote.voters().size()
	if many > _seen:
		_bump = 1.0
	_seen = many
	_bump = move_toward(_bump, 0.0, delta / Engine.time_scale * 4.0)
	_arrange()
	queue_redraw()

## The prologue shows its sign also to somebody who has nobody to ask.
func _alone() -> bool: return vote.now.kind == "prologue" and not vote.is_shared()

func words() -> String:
	if _alone():
		return tr("Skip the prologue")
	var count := "%d/%d" % [vote.voters().size(), vote.now.of]
	var said := tr("Fetch the others") if vote.now.kind == "door" else tr("Skip the prologue") if vote.now.kind == "prologue" else tr("Skip")
	var left := vote.left()
	return "%s %s" % [said, count] if left < 0.0 else "%s %s · %d" % [said, count, ceili(left)]

func _arrange() -> void:
	_words = words()
	var font := UiKit.title_font()
	var keys := InputMode.is_touch()
	var wide := PAD * 2.0 + font.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + (0.0 if _alone() else 8.0 + _heads_wide(vote.now.of))
	_key.visible = not keys
	if not keys:
		wide += _key.size.x + 8.0
	var at: Vector2
	if Cinema.is_on():
		var screen := get_viewport_rect().size
		at = Vector2(size.x - 24.0 - wide, screen.y - screen.y * Cinema.BAR / 2.0 - HIGH / 2.0 - position.y - 3.0)
		at.y = minf(at.y, size.y - HIGH - 4.0)      # some phones keep the lower edge for themselves
	elif vote.now.kind == "prologue":      # where the purse and the map would be
		at = Vector2(size.x - wide - (104.0 if keys else 20.0), 16.0)
	else:
		at = Vector2((size.x - wide) / 2.0 + vote.world.hud.sign_shift(), vote.world.hud.below_signs())
	_plate = Rect2(at, Vector2(wide, HIGH))
	_key.position = at + Vector2(PAD, (HIGH - _key.size.y) / 2.0 + 1.0)
	_keep = Rect2()
	_keep_key.visible = vote.may_keep() and not keys
	if vote.may_keep():
		var more := PAD * 2.0 + font.get_string_size(tr("Keep watching"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + (0.0 if keys else _keep_key.size.x + 8.0)
		_keep = Rect2(at - Vector2(more + 14.0, 0), Vector2(more, HIGH))
		_keep_key.position = _keep.position + Vector2(PAD, (HIGH - _keep_key.size.y) / 2.0 + 1.0)

static func _heads_wide(of: int) -> float: return of * (FACE - 4.0) + 4.0

func _draw() -> void:
	var ci := get_canvas_item()
	HudArt.enamel(ci, HudArt.rounded(_plate, 13), UiKit.TEAL.darkened(0.25) if vote.is_mine() else HudArt.PLUM, 3.0, 3.0)
	_write(_plate, _key, _words)
	if not _alone():
		heads(self, vote.voters(), vote.now.of, Vector2(_plate.end.x - PAD - _heads_wide(vote.now.of), _plate.get_center().y), _bump)
	if _keep.has_area():
		HudArt.enamel(ci, HudArt.rounded(_keep, 13), UiKit.CORAL.darkened(0.2), 3.0, 3.0)
		_write(_keep, _keep_key, tr("Keep watching"))

func _write(box: Rect2, cap: HudKeycap, text: String) -> void:
	var from := box.position.x + PAD + (cap.size.x + 8.0 if cap.visible else 0.0)
	var wide := UiKit.title_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	HudArt.text(self, text, Vector2(from + wide / 2.0, box.get_center().y), 20)

## A place for every player, from `at` to the right, filled with the heads of those who voted.
static func heads(on: CanvasItem, who: Array, of: int, at: Vector2, bump := 0.0) -> void:
	for i in of:
		var c := at + Vector2((FACE - 4.0) * i + FACE / 2.0, 0)
		if i >= who.size():
			on.draw_circle(c, FACE * 0.28, Color(UiKit.INK, 0.55), true, -1, true)
			continue
		var r := FACE * 0.45 * (1.0 + (0.25 * bump if i == who.size() - 1 else 0.0))
		var color: Color = GameData.SLOT_COLORS[Net.players.get(who[i], {}).get("slot", 0)]
		on.draw_circle(c, r + 2.0, UiKit.INK, true, -1, true)
		on.draw_circle(c, r, color, true, -1, true)
		on.draw_circle(c, r * 0.8, color.lightened(0.55), true, -1, true)
		var face: Texture2D = Net.world.hud.face_of(who[i]) if Net.world else null
		if face:
			var round_ := HudArt.ellipse(Vector2.ZERO, 1.0, 1.0, 24)
			on.draw_polygon(HudArt.moved(round_, c, r * 0.95), PackedColorArray([Color.WHITE]), HudArt.moved(round_, Vector2.ONE * 0.5, 0.48), face)
