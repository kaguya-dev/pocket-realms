extends Node
## Graphics, sound and language of this PC, shared by all characters. Saved apart from them.
##   Settings.get_value("blur")          read one setting
##   Settings.set_value("blur", false)   change it: applies at once, saves by itself
##   Settings.changed                    something changed; scenes with their own lights listen to it

signal changed

const FILE := "user://settings.json"
## What each preset means. Changing any of these by hand turns the preset into "custom".
const PRESETS := {
	"low": {"scale": 0.75, "shadows": 0, "smoothing": 1, "blur": false, "scenery": 0.3, "effects": 0.5},
	"medium": {"scale": 1.0, "shadows": 1, "smoothing": 1, "blur": false, "scenery": 0.65, "effects": 1.0},
	"high": {"scale": 1.0, "shadows": 2, "smoothing": 3, "blur": true, "scenery": 1.0, "effects": 1.0},
}
## What the presets mean on a phone, where it differs. It packs so many pixels that nobody sees
## the difference, but its graphics chip and its battery do.
const ON_PHONE := {"low": {"scale": 0.6}, "medium": {"scale": 0.75}, "high": {"scale": 0.9, "smoothing": 2, "blur": false}}
## Allowed values: a list to pick from, or [lowest, highest] for the RANGES.
const CHOICES := {"preset": ["low", "medium", "high", "custom"], "shadows": [0, 1, 2], "smoothing": [0, 1, 2, 3],
	"fps_limit": [0, 30, 60, 120, 144, -1], "language": ["en", "pt_BR"], "world": GameData.WORLDS,
	"pointer_size": ["small", "normal", "large"], "scenes": ["full", "short", "off"], "numbers": ["all", "mine", "off"], "name_tags": ["always", "calm", "off"], "hud_show": ["calm", "normal", "all"],
	"subtitles": ["small", "normal", "large"], "attack_mode": ["hold", "tap"], "aim_help": ["off", "pad", "always"], "moves_by": ["mouse", "keys"], "cam_far": ["near", "normal", "far"], "cam_boss": ["auto", "near", "wide"], "cam_follow": ["soft", "tight"], "crate_sell": ["off", "plain", "polished"], "crate_show": ["on", "off"], "playtest": ["ask", "on", "off"]}      ## fps_limit: 0 = like the screen, -1 = none
const RANGES := {"scale": [0.5, 1.0], "scenery": [0.0, 1.0], "effects": [0.25, 1.0], "music": [0.0, 1.0], "sfx": [0.0, 1.0], "menu_sounds": [0.0, 1.0], "surroundings": [0.0, 1.0],
	"shake": [0.0, 1.0], "cam_lead": [0.0, 1.0], "brightness": [0.7, 1.4], "vibration": [0.0, 1.0]}
const VOLUMES := ["music", "sfx", "menu_sounds", "surroundings"]
const LETTERS := {"small": 0.8, "normal": 1.0, "large": 1.4}      ## "subtitles"
## What may be shown to others in a bug report. "learned" and "world" say what somebody does, not what went wrong.
const SHARED := ["preset", "scale", "shadows", "smoothing", "blur", "scenery", "effects", "fps_limit", "vsync", "fullscreen", "brightness", "language", "ui_size", "scenes",
	"numbers", "name_tags", "hud_show", "shake", "flashes", "patterns", "hidden_line", "attack_mode", "aim_help", "moves_by", "cam_far", "cam_boss", "cam_follow", "cam_lead", "cam_sway"]
const BACKGROUND_FPS := 60
const RESTING_FPS := 30      ## a phone lying in the menus, to save its battery
const RESTS_AFTER := 5.0     ## seconds without a touch
const UI_SIZES := {"normal": 1.0, "large": 1.25}      ## "ui_size": how big menus and letters are

var _data := {}
var _keep := true            ## false for test players: they use the defaults and never write
var _dirty := 0.0            ## seconds until the file is written; 0 = nothing to write
var _hidden := false         ## another window is in front
var _resting := false
var _untouched := 0.0        ## seconds
var _counter: Label
var _plants: Array[WeakRef] = []     ## grass and flowers of the scenes that are open

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autopilot="):
			_keep = false
	_data = _defaults()
	if "--portuguese" in OS.get_cmdline_user_args():      # for test pictures
		_data.language = "pt_BR"
	if "--large" in OS.get_cmdline_user_args():
		_data.ui_size = "large"
	if _keep and not _load():
		_data.merge(_preset(_data.preset), true)
		_adopt_old_volumes()
		_dirty = 0.1
	_apply_all()

func get_value(key: String) -> Variant: return _data[key]

func set_value(key: String, value: Variant) -> void:
	value = _clean(key, value)
	if value == null or _data[key] == value:
		return
	_data[key] = value
	if key == "preset":
		_data.merge(_preset(value), true)
	elif PRESETS.high.has(key):
		_data.preset = "custom"
	_dirty = 0.5             # a dragged slider changes many times a second
	if key == "world":
		return               # only remembered: the globe the host picked last
	if key in ["learned", "news_seen"]:
		return
	if key in VOLUMES:
		changed.emit()       # nothing to redraw
		return
	_apply(key)
	if key in ["scenery", "preset"]:
		_plants = _plants.filter(func(p): return p.get_ref() != null)
		for plants in _plants:
			_show_part(plants.get_ref())
	changed.emit()

# --- Keeping -------------------------------------------------------------------------

func _defaults() -> Dictionary:
	var out := {"v": 1, "preset": _fitting_preset() if _keep else "high", "fps_limit": 60 if Handheld.is_phone() else 0, "vsync": true, "fullscreen": false, "show_fps": false, "pointer_size": "normal",
		"music": 0.7, "sfx": 0.9, "world": GameData.WORLDS[0], "scenes": "full", "menu_sounds": 0.9, "surroundings": 0.9,
		"shake": 1.0, "cam_sway": true, "cam_lead": 1.0, "map_menu": true, "cam_far": "normal", "cam_boss": "auto", "cam_follow": "soft", "flashes": true, "numbers": "all", "name_tags": "calm", "hud_show": "normal", "subtitles": "normal", "patterns": false, "hidden_line": true, "brightness": 1.0,
		"attack_mode": "hold", "aim_help": "pad", "moves_by": "mouse", "crate_sell": "off", "crate_show": "on", "vibration": 0.7, "keys": KeyMap.clean({}), "learned": [], "news_seen": "", "playtest": "ask", "language": "pt_BR" if _keep and OS.get_locale().begins_with("pt") else "en"}
	out.merge(_preset(out.preset))
	out.ui_size = "large" if Handheld.is_phone() else "normal"
	return out

func _preset(id: String) -> Dictionary:
	var out: Dictionary = PRESETS.get(id, {}).duplicate()
	if Handheld.is_phone():
		out.merge(ON_PHONE.get(id, {}), true)
	return out

## A guess from the graphics chip's kind and name; the player can always change it.
func _fitting_preset() -> String:
	if Handheld.is_phone():
		return "low"
	if RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		return "low"
	var strong := RegEx.create_from_string("RTX ?(\\d0[6-9]0|A[4-6]000)|RX ?(6[6-9]|7[6-9]|90)\\d0")
	return "high" if strong.search(RenderingServer.get_video_adapter_name()) else "medium"

func _load() -> bool:
	if not FileAccess.file_exists(FILE):
		return false
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if saved is Dictionary:
		_take(saved)
	return saved is Dictionary

func _take(saved: Dictionary) -> void:
	for key: String in _data:
		if key != "v" and saved.has(key):
			var value: Variant = _clean(key, saved[key])
			if value != null:
				_data[key] = value
	for key in ["menu_sounds", "surroundings"]:      # until 0.6 one volume was for all sounds: whoever turned it down wants quiet
		if not saved.has(key):
			_data[key] = _data.sfx

## The value if it is allowed (JSON turns whole numbers into floats), or null.
func _clean(key: String, value: Variant) -> Variant:
	if key == "ui_size":
		return value if value is String and UI_SIZES.has(value) else null
	if key == "keys":
		return KeyMap.clean(value)
	if key == "learned":
		return value.filter(func(action): return action is String) if value is Array else null
	if key == "news_seen":
		return value.left(20) if value is String else null
	if RANGES.has(key):
		return clampf(value, RANGES[key][0], RANGES[key][1]) if value is float or value is int else null
	if CHOICES.has(key):
		if value is float:
			value = int(value)
		return value if typeof(value) == typeof(CHOICES[key][0]) and value in CHOICES[key] else null
	return value if value is bool and _data.has(key) else null

## Before 0.3 the volumes were saved with the character.
func _adopt_old_volumes() -> void:
	var account: Variant = Profile.get("account")
	var old: Variant = account.get("volume", {}) if account is Dictionary else {}
	for bus in ["music", "sfx"]:
		if old is Dictionary and _clean(bus, old.get(bus)) != null:
			_data[bus] = _clean(bus, old[bus])

func save() -> void:
	_dirty = 0.0
	if not _keep:
		return
	var file := FileAccess.open(FILE + ".new", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(_data, "\t"))
		file.close()
		DirAccess.rename_absolute(FILE + ".new", FILE)

func _exit_tree() -> void:
	if _dirty > 0.0:
		save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and _dirty > 0.0:      # Android may never come back
		save()

func _input(_event: InputEvent) -> void:
	_untouched = 0.0
	_rest(false)

func _rest(on: bool) -> void:
	if on != _resting:
		_resting = on
		_apply_pace()

func _process(delta: float) -> void:
	if _dirty > 0.0:
		_dirty -= delta
		if _dirty <= 0.0:
			save()
	if Handheld.is_phone():
		_untouched += delta
		_rest(_untouched > RESTS_AFTER and Net.phase != "mission")
	if _counter:
		_counter.text = str(roundi(Engine.get_frames_per_second()))

# --- Applying ------------------------------------------------------------------------

func _apply_all() -> void:
	_apply("preset")
	for key in ["fps_limit", "fullscreen", "show_fps", "language", "ui_size", "keys", "patterns"]:
		_apply(key)

func _apply(key: String) -> void:
	match key:
		"preset", "scale", "smoothing", "shadows": _apply_picture()
		"fps_limit", "vsync": _apply_pace()
		"language": TranslationServer.set_locale(_data.language)
		"keys":
			KeyMap.apply(_data.keys)
			get_tree().call_group("input_mode", "input_mode_changed")      # every drawn key shows the new one
		"patterns": FoeMark.show_patterns(_data.patterns)
		"ui_size": get_tree().root.content_scale_factor = UI_SIZES[_data.ui_size]
		"show_fps": _show_counter(_data.show_fps)
		"fullscreen":
			if _keep and DisplayServer.get_name() != "headless" and not Handheld.is_phone():
				var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
				if full != _data.fullscreen:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if _data.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _apply_picture() -> void:
	var root := get_tree().root
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if _data.scale < 0.99 and full_renderer() else Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = _data.scale
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][_data.smoothing]
	root.msaa_2d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][_data.smoothing]
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _data.smoothing == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	root.mesh_lod_threshold = {"low": 2.0, "medium": 1.5, "high": 1.0}.get(_data.preset, 2.0 if Handheld.is_phone() else 1.0)      # how soon models get simpler, in pixels
	RenderingServer.directional_shadow_atlas_set_size([256, 2048, 4096][_data.shadows], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if _data.shadows == 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)

## The frame rate. Desktops slow hidden windows down to about 1 frame per second through V-Sync,
## and the host runs the game for everyone, so a hidden window paces itself instead.
func _apply_pace() -> void:
	var limit: int = _data.fps_limit
	var vsync: bool = _data.vsync and not _hidden
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var screen := roundi(DisplayServer.screen_get_refresh_rate()) if DisplayServer.get_name() != "headless" else 0
	if _hidden:
		Engine.max_fps = BACKGROUND_FPS if Net.is_host() or limit <= 0 else mini(limit, BACKGROUND_FPS)
	elif _resting:
		Engine.max_fps = RESTING_FPS
	else:
		Engine.max_fps = pace(limit, vsync, screen)

## Frames per second the game holds itself to; 0: it leaves that to V-Sync. V-Sync alone already keeps the pace of the
## screen, and a second limit beside it would stutter. Screens say 59 or 61 and mean 60, so near enough counts.
static func pace(limit: int, vsync: bool, screen: int) -> int:
	if limit > 0:
		return 0 if vsync and screen > 0 and limit >= screen - 2 else limit
	return 0 if limit < 0 or vsync else maxi(screen, 60)

func set_background(on: bool) -> void:
	_hidden = on
	_apply_pace()

func _show_counter(on: bool) -> void:
	if on and not _counter:
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		_counter = UiKit.sign_text("", 22, UiKit.GOLD)
		_counter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_counter.position.y = 2
		_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_counter)
	elif not on and _counter:
		_counter.get_parent().queue_free()
		_counter = null

## The Mobile renderer has no FSR and no contact shadows (SSAO).
func full_renderer() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"

# --- For scenes ----------------------------------------------------------------------

## Sets up the sky and sun of a scene.
func dress_light(env: Environment, sun: DirectionalLight3D) -> void:
	sun.shadow_enabled = _data.shadows > 0
	env.ssao_enabled = _data.shadows == 2 and full_renderer()
	env.glow_enabled = _data.effects >= 0.75
	env.adjustment_enabled = true
	env.adjustment_brightness = _data.brightness

## How strongly something may blink: 1, or a hint of it for eyes that flashes hurt.
func flash() -> float: return 1.0 if _data.flashes else 0.25

## The size of spoken lines, from the size they have normally.
func subtitle_size(normal: int) -> int: return roundi(normal * LETTERS[_data.subtitles])

## Hides part of the grass or flowers, now and whenever the setting changes.
func thin_out(plants: MultiMesh) -> void:
	_plants.append(weakref(plants))
	_show_part(plants)

func _show_part(plants: MultiMesh) -> void:
	plants.visible_instance_count = roundi(plants.instance_count * _data.scenery)
