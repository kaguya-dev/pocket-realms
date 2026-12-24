class_name OpeningLogo
extends CanvasLayer
## Our own sign when the game starts: a crescent moon that is really a wind-up key turns three times,
## and the name springs out. Two and a half seconds, silent, once per start. Any press ends it.

const NAME := "kaguya-dev"
const LONG := 2.7              ## seconds
const TURNS := [0.55, 0.85, 1.15]      ## when the key gives a click
const NIGHT := Color("241536")
const MOON := Color("ffe2a0")

static var showing := false    ## the pointer hides meanwhile
static var _seen := false

## The story's opening goes here: called with the title screen once the logo is gone, and waited for
## before the title opens. It decides by itself whether there is anything to show.
static var afterwards := Callable()

var _time := 0.0
var _paper := Control.new()

## Not in tests, unless they ask for it with --logo, and not for players who switched scenes off.
static func wanted() -> bool:
	var args := OS.get_cmdline_user_args()
	if "--logo" in args:
		return not _seen
	return not _seen and DisplayServer.get_name() != "headless" and Settings.get_value("scenes") != "off" and not Array(args).any(func(a): return a.begins_with("--autopilot="))

static func show_on(screen: Node) -> void:
	if wanted():
		_seen = true
		var logo := OpeningLogo.new()
		screen.add_child(logo)
		showing = true
		await logo.tree_exited
		showing = false
	if afterwards.is_valid() and is_instance_valid(screen):
		await afterwards.call(screen)

func _init() -> void:
	layer = 60
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_STOP
	_paper.draw.connect(_draw_all)
	add_child(_paper)

func _process(delta: float) -> void:
	_time += minf(delta, 0.05)      # the title loads meanwhile, which may take a few frames
	_paper.queue_redraw()
	if _time >= LONG:
		queue_free()

func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		_time = maxf(_time, LONG - 0.25)

func _draw_all() -> void:
	var ci := _paper.get_canvas_item()
	var size := _paper.size
	var middle := size / 2.0 - Vector2(0, size.y * 0.06)
	var s := minf(size.x / 1280.0, size.y / 720.0)
	_paper.draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	_paper.draw_set_transform(Vector2.ZERO)
	for i in 26:      # stars, always the same ones
		var at := Vector2(fposmod(i * 0.381966, 1.0), fposmod(i * 0.7548, 1.0)) * size
		var shine := 0.25 + 0.25 * sin(_time * 3.0 + i)
		HudArt.disc(ci, at, (1.4 + i % 3) * s, Color(MOON, shine * smoothstep(0.0, 0.4, _time)))
	_draw_key(ci, middle, s)
	_draw_name(middle + Vector2(0, 176) * s, s)
	var gone := smoothstep(LONG - 0.25, LONG, _time)
	if gone > 0.0:
		_paper.draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.INK, gone))

## The crescent is one wing of the key, its shadow side the other: at rest it is simply a moon.
func _draw_key(ci: RID, at: Vector2, s: float) -> void:
	var come := 1.0 - pow(1.0 - clampf(_time / 0.45, 0.0, 1.0), 3.0)
	var turn := 0.0
	for click: float in TURNS:
		turn += _springy((_time - click) / 0.26) * PI
	var squeeze := cos(turn)
	var r := 78.0 * s * come
	at.y -= (1.0 - come) * 60.0 * s
	var halo := 0.5 + 0.5 * sin(_time * 2.2)
	HudArt.disc(ci, at, r * (1.55 + 0.05 * halo), Color(MOON, 0.07 * come))
	HudArt.disc(ci, at, r * 1.3, Color(MOON, 0.09 * come))
	var stem := HudArt.rounded(Rect2(at + Vector2(-9, 74) * s, Vector2(18, 52) * s * come), 7.0 * s)
	HudArt.enamel(ci, stem, UiKit.GOLD, 5.0 * s, 3.0 * s)
	var moon := PackedVector2Array()
	for i in 33:
		moon.append(Vector2.from_angle(lerpf(-2.35, 2.35, i / 32.0) + PI))
	for i in range(32, -1, -1):
		moon.append(Vector2(0.35, 0.0) + Vector2.from_angle(lerpf(-2.02, 2.02, i / 32.0) + PI) * 0.79)      # meets the outer arc at both tips
	var shape := Transform2D(Vector2(r * signf(squeeze) * maxf(absf(squeeze), 0.08), 0), Vector2(0, r), at) * moon
	if come > 0.05:
		HudArt.fill(ci, HudArt.moved(HudArt.grown(shape, 6.0 * s), Vector2(0, 4.0 * s)), UiKit.INK)
		HudArt.fill(ci, HudArt.grown(shape, 6.0 * s), UiKit.INK)
		HudArt.fill(ci, shape, MOON)
	HudArt.disc(ci, at + Vector2(0, 76) * s, 17.0 * s * come, UiKit.INK)
	HudArt.disc(ci, at + Vector2(0, 76) * s, 12.0 * s * come, UiKit.GOLD)

## Every letter hops out of the ground when the key has been wound.
func _draw_name(at: Vector2, s: float) -> void:
	var font := UiKit.title_font()
	var tall := roundi(58 * s)
	var x := at.x - font.get_string_size(NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x / 2.0
	for i in NAME.length():
		var k := (_time - 1.3 - i * 0.035) / 0.3
		var wide := font.get_string_size(NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
		if k > 0.0:
			var grow := _springy(k)
			_paper.draw_set_transform(Vector2(x + wide / 2.0, at.y + (1.0 - minf(k, 1.0)) * 26.0 * s), 0.0, Vector2.ONE * maxf(grow, 0.02))
			_paper.draw_string_outline(font, Vector2(-wide / 2.0, tall * 0.36), NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tall, int(tall * 0.34), UiKit.INK)
			_paper.draw_string(font, Vector2(-wide / 2.0, tall * 0.36), NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tall, UiKit.CREAM)
			_paper.draw_set_transform(Vector2.ZERO)
		x += wide

## 0 to 1 with a small overshoot.
static func _springy(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)
