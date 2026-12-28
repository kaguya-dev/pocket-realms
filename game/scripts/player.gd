class_name Player
extends CharacterBody3D
## The local player simulates movement here; remote players are smoothed puppets.

enum State { IDLE, RUN, DODGE, FALL, LEAP, DOWN }

const SPEED := 6.8
const ACCEL := 60.0
const DODGE_SPEED := 15.0
const DODGE_TIME := 0.3
const DODGE_COOLDOWN := 0.8
const LONG_ROLLS := 3        ## in a row; any after these take you no further than walking would
const ROW_PAUSE := 1.3       ## seconds between the starts of two rolls that end a row
const GRAVITY := 30.0
const FALL_LIMIT := -9.0
const SEND_RATE := 1.0 / 30.0
const LEAP_TIME := 0.55
const OVERWIND := 1          ## bits in `buffs`
const CANDY := 2
const MOMENTUM := 4
const PUPPETS := 8
const SPRING := 16           ## an Engineer who shares the spring of what they built
const MARCH := 32
const RHYTHM := 64          ## three bits: how many perfect shots in a row
const RHYTHM_ALL := RHYTHM * 7
const COMING := 1024         ## the own shield is growing back
const SLACK := 512           ## the spring ran out after Overwind

var id := 0
var slot := 0
var is_local := false
var hands: BotHands          ## host: a bot moves this toy the way a person does, see BotCrew
var stopped := 0             ## how far somebody has counted: from 3 on the weapon hangs still, from 4 on nobody rolls, see Prologue
var hp := 100.0
var max_hp := 100.0
var shield := 0.0            ## from tricks, on top of the own one
var own := 0.0               ## the own shield, see OwnShield. COMING in buffs: it is growing back
var own_max := 0.0
var cans_left := 0           ## Oil Cans that still work in this mission
var buffs := 0
var ult := 0.0               ## 0..1, the ultimate is ready at 1
var cls := ""
var ult_id := ""             ## which of the class's ultimates
var revive := 0.0            ## 0..1 while a friend winds you back up
var stats := {}              ## see Stats.compute
var moves: Array = []        ## the weapon's combo
var weapon := "sword"        ## what kind it is: a key of "moves" in combat.json
var charge := Charge.new(self)
var rules: Array = []        ## what the class paths change, see Perks.path
var abilities: Array = []    ## two gadget ids
var ability_wait: Array[float] = [0.0, 0.0]    ## seconds until each gadget is ready
var again: Array[float] = [0.0, 0.0]           ## seconds in which the same button does something more: pops the bubble, leaps again
var state := State.IDLE
var visual := CharacterVisual.new()
var dodge_cooldown := 0.0
var controls_enabled := true
var aim_hint := Vector3.ZERO         ## where the mouse points, 0..1 long; the camera leans that way
var aim_override := Vector3.ZERO     ## used by the autopilot instead of the mouse
var touch_aim := Callable()          ## asked for a direction when a finger presses something, see TouchControls.aim()

var _interp := Interp.new()
var _dodge_time := 0.0
var _dodge_dir := Vector3.FORWARD
var _dodge_speed := DODGE_SPEED
var roll_row := 0            ## rolls in a row, this one included. A close call clears it
var _since_roll := INF
var _dots: RollDots
var belt_wait := {}          ## thing on the belt -> [seconds until it works again, out of how many]
var band_wait := 0.0         ## Archer: seconds until a roll leaves the next rubber band
var _attack_time := 0.0
var _attack_buffered := false
var _goes_on := false        ## with the setting "attack_mode" on "tap": attacking until the next press
var _combo_step := 0
var _combo_window := 0.0
var _lunge := Vector3.ZERO
var _safe_pos := Vector3.ZERO
var _send_timer := 0.0
var _leap_time := 0.0
var _leap := Vector3.ZERO
var _shove := Vector3.ZERO
var grip := 1.0             ## below 1 on ice: how much hold the feet have (see frozen_twist.gd)
const SOAP := preload("res://shaders/soap_bubble.gdshader")
var _bubble: MeshInstance3D
var _film := ShaderMaterial.new()
var _film_size := 1.4
var _step_sound := 0.0

func setup(peer_id: int, info: Dictionary, spawn: Vector3) -> void:
	id = peer_id
	slot = info.slot
	is_local = id == Net.my_id()
	if info.has("bot") and Net.is_host():
		hands = BotHands.new()
	name = "Player%d" % id
	position = spawn
	_safe_pos = spawn
	collision_layer = 2
	collision_mask = 1 | 4 if moves_here() else 0
	floor_snap_length = 0.3

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	cls = info.loadout["class"]
	ult_id = info.loadout.get("ult", cls)
	stats = Stats.in_mission(info.loadout, int(Net.mission.get("lift", 0)), int(Net.mission.get("level", 1)))
	max_hp = stats.max_hp
	hp = max_hp
	abilities = info.loadout.abilities
	weapon = GameData.items()[info.loadout.equip.weapon.id].moves
	moves = GameData.combat().moves[weapon]
	rules = Stats.specs(info.loadout).map(func(s): return s.get("rule", ""))
	add_child(visual)
	visual.setup_hero(info.loadout)
	_build_bubble()
	visual.once("Jump_Land", 0.7)
	visual.loop("Idle")
	_bring_pet.call_deferred(info.loadout)

	var color := GameData.SLOT_COLORS[info.slot]
	HiddenLine.attach(visual, color, is_local)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.66
	torus.outer_radius = 0.86
	torus.rings = 32
	ring.mesh = torus
	ring.scale.y = 0.2
	ring.position.y = 0.05
	ring.material_override = Toy.solid(color, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	if not is_local:
		var tag := NameTag.new(self, info.name, color, visual.top())
		add_child(tag)
		FriendSign.attach(self, visual, color, visual.top()).over = tag

## Whether this PC decides where the toy goes.
func moves_here() -> bool: return is_local or hands != null

## Asks the host for something, for a bot in its name.
func ask(what: StringName, args := []) -> void:
	if hands:
		Net.as_bot(id, what, args)
	else:
		Net.callv("rpc_id", [1, what] + args)

func _bring_pet(loadout: Dictionary) -> void:
	var pet := Pet.of(loadout)
	if pet and is_inside_tree():
		pet.follow(self)
	elif pet:
		pet.free()

## The film of a shield, as large as this toy with its hat. It stands behind it, see soap_bubble.gdshader.
func _build_bubble() -> void:
	_bubble = MeshInstance3D.new()
	_bubble.mesh = QuadMesh.new()
	_bubble.extra_cull_margin = 4.0
	_film.shader = SOAP
	_bubble.material_override = _film
	_film_size = clampf(visual.top() * 0.5 + 0.3, 1.25, 1.9)
	_bubble.position.y = _film_size - 0.15
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble.visible = false
	add_child(_bubble)

func push_state(pos: Vector3, yaw: float, new_state: int, new_hp: float, new_max: float, new_shield: float, new_buffs: int, new_revive: float, new_ult: float) -> void:
	if is_local and ult < 1.0 and new_ult >= 1.0:
		Sound.play("ult_ready")
	ult = new_ult
	hp = new_hp
	max_hp = new_max
	shield = new_shield
	buffs = new_buffs
	revive = new_revive
	_bubble.visible = shield > 0.5
	visual.key_speed = 4.0 if buffs & OVERWIND else 0.0 if buffs & SLACK else 1.0
	if _bubble.visible:
		_film.set_shader_parameter(&"size", _film_size * (1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.012) if again.max() > 0.0 else 1.0))
		_film.set_shader_parameter(&"shown", clampf(shield / 12.0, 0.3, 1.0))
	visual.life.worried = hp < max_hp * 0.3
	if not moves_here():
		_interp.push(pos, yaw)
		_set_state(new_state)
	elif new_state == State.DOWN:
		_set_state(State.DOWN)
	elif state == State.DOWN:
		_set_state(State.IDLE)

func is_down() -> bool:
	return state == State.DOWN

## How long a dodge takes to recharge, compared to normal.
func dodge_part() -> float:
	return 1.0 - stats.dodge

## The ultimate that bounces you to a spot. The host picks the spots.
func bounce_to(spot: Vector3, time: float) -> void:
	visual.once("Jump_Full_Short", time * 1.1)
	visual.squash(-1.2)
	if moves_here():
		_leap_time = time
		_leap = (spot - global_position) * Vector3(1, 0, 1) / time
		velocity.y = GRAVITY * time / 2.0

func has_rule(rule: String) -> bool: return rule in rules

func haste() -> float:
	return (1.0 + stats.haste + (Gadgets.overwound("haste") if buffs & OVERWIND else 0.0) + (0.25 if buffs & SPRING else 0.0) + (0.2 if buffs & MARCH else 0.0) + ArcherRules.RHYTHM * ((buffs & RHYTHM_ALL) / RHYTHM)) * _slack()

func top_speed() -> float:
	return SPEED * _slack() * (1.0 + stats.speed + (Gadgets.overwound("speed") if buffs & OVERWIND else 0.0) + (0.3 if buffs & CANDY else 0.0))

func _slack() -> float: return 1.0 - Gadgets.overwound("slower") if buffs & SLACK else 1.0

func play_attack(step: int) -> void:
	if step == Charge.SKILL or not charge.keeps_on():
		charge.show(false)
	if step == Charge.SKILL:
		SkillFx.show(self, weapon)
		return
	var move: Dictionary = moves[clampi(step, 0, moves.size() - 1)]
	var fast := haste()
	var heavy: bool = move.get("heavy", false)
	visual.once(move.anim, move.time * 1.15 / fast)
	visual.squash(-0.9 if heavy else -0.5)
	Sound.play("swing_heavy" if heavy else "swing", global_position)
	if weapon == "bow" and step == Charge.PERFECT:
		ArcherBow.twang(self)
	if not move.has("bolt"):
		Fx.slash(self, visual.rotation.y, move.range * (1.0 + stats.range), move.arc, step % 2 == 1, move.windup / fast, heavy)
	elif move.has("fan"):
		get_parent().add_child(EngineerPiece.Handful.new(self, move, move.range * (1.0 + stats.range), move.windup / fast))

func play_ability(ability: String, pos: Vector3, yaw: float, aim: Vector3) -> void:
	var color := Color(GameData.abilities()[ability].color)
	var parent := get_parent()
	var n := Gadgets.of_player(id, ability)
	Sound.play("ability_" + ability, global_position)
	visual.flash(color, 0.25)
	match ability:
		"whirl":
			visual.once("2H_Melee_Attack_Spin", 0.55)
			for i in int(n.turns):
				Fx.slash(self, yaw + i * TAU / 3.0, n.radius, 200.0, false, 0.05 + i * float(n.every), true)
			GadgetFx.gather(parent, self, n)
		"leap":
			visual.once("Jump_Full_Short", LEAP_TIME * 1.15)
			visual.squash(-1.4)
			Fx.dust(parent, pos)
		"bomb": visual.once("Throw", 0.5)
		"music_box":
			visual.once("Use_Item", 0.7)
			parent.add_child(MusicBox.new(pos, n, cls, 1.0 if is_local else FriendMark.FRIEND))
		"overwind":
			visual.once("Cheer", 0.6)
			Fx.sparkle(parent, global_position, color)
		"bubble":
			visual.once("Spellcast_Raise", 0.6)
			Fx.ring(parent, global_position, n.near, color)
		"turret", "spring_wall", "oil_post": visual.once("Use_Item", 0.45)

func play_consumable(item: String, rest := 0.0) -> void:
	Sound.play("use_" + item, global_position)
	Fx.sparkle(get_parent(), global_position, Color(GameData.consumables()[item].color))
	if not is_down():
		visual.once("Throw" if item == "firecracker" else "Use_Item", 0.5)
	if is_local:
		belt_wait[item] = [rest, rest]
		Profile.add_consumable(item, -1)
		Profile.save()

func shove(push: Vector3) -> void:
	if moves_here() and state != State.DODGE and state != State.LEAP:
		_shove = push

func _set_state(new_state: int) -> void:
	if state == new_state:
		return
	var was := state
	state = new_state as State
	visual.waddle = 1.0 if state == State.RUN else 0.0
	if was == State.FALL or was == State.DODGE:
		visual.squash(0.8)
	visual.key.visible = true
	match state:
		State.IDLE: visual.loop("Idle")
		State.RUN: visual.loop("Running_A", 1.15)
		State.DODGE:
			visual.loop("Running_A", 1.15)
			visual.once("Dodge_Forward", DODGE_TIME)
			visual.squash(-1.0)
			Fx.dust(get_parent(), global_position)
			Sound.play("dodge", global_position)
		State.FALL, State.LEAP: visual.loop("Jump_Idle")
		State.DOWN:
			charge.show(false)
			visual.loop("Lie_Idle")

func _process(_delta: float) -> void:
	if state == State.RUN:
		_step_sound -= _delta
		if _step_sound <= 0.0:
			_step_sound = 0.27
			Sound.play("step", global_position, 0.6 if is_local else 0.3)
	if not moves_here():
		_interp.apply(self, visual)
	elif is_local:
		_update_aim_hint()

func _update_aim_hint() -> void:
	aim_hint = Vector3.ZERO
	if not InputMode.is_mouse() or not controls_enabled or Autopilot.active:
		return
	var view := get_viewport().get_visible_rect().size
	var m := ((Pointer.at() / view) * 2.0 - Vector2.ONE).limit_length(1.0)
	aim_hint = Vector3(m.x, 0, m.y).rotated(Vector3.UP, GameCamera.YAW)

func _unhandled_input(event: InputEvent) -> void:
	if not is_local or not controls_enabled or (event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION):
		return
	if event.is_action_pressed("attack") and not EmoteWheel.takes_clicks() and Settings.get_value("attack_mode") != "tap":
		_attack_buffered = true
	if is_down() and (event.is_action_pressed("attack") or event.is_action_pressed("dodge")) and not EmoteWheel.takes_clicks():
		Hardcore.watch_next(get_parent())
	for i in 2:
		if event.is_action_pressed("ability_%d" % (i + 1)):
			_use_ability(i)
	if get_parent().finisher.wants(event):
		Net.submit_together.rpc_id(1)
	elif event.is_action_pressed("ultimate") and ult >= 1.0 and not is_down() and is_on_floor():
		Net.submit_ultimate.rpc_id(1, global_position, _aim_offset("ultimate"))
	elif event.is_action_pressed("ultimate") and ult < 1.0 and not is_down():
		get_parent().hud.ultimate.not_yet()
	for i in GameData.BELT.size():
		if event.is_action_pressed("belt_%d" % (i + 1)):
			_use_consumable(GameData.BELT[i], "belt_%d" % (i + 1))

## Gadgets are ready sooner; slot -1 means both.
func wind_gadgets(slot: int, seconds: float) -> void:
	for i in ability_wait.size():
		if slot in [-1, i] and not get_parent().engineer.stands_at(id, i):
			ability_wait[i] = maxf(ability_wait[i] - seconds, 0.0)

## The host says: for so long the same button does something more. 0 ends it.
func open_again(slot: int, seconds: float) -> void: again[slot] = seconds

func _use_ability(slot: int) -> void:
	var kind: Dictionary = GameData.abilities()[abilities[slot]]
	var more := again[slot] > 0.0
	if ability_wait[slot] > 0.0 and not more or is_down() or _leap_time > 0.0 or not is_on_floor():
		return
	if more:
		again[slot] = 0.0
		if abilities[slot] == "bubble":      # popping it takes no time and doesn't turn you
			ask(&"submit_ability", [slot, global_position, visual.rotation.y, Vector3.ZERO])
			return
	else:
		ability_wait[slot] = Engineer.stands(abilities[slot], Gadgets.of_player(id, abilities[slot]), stats) + kind.cooldown * (1.0 - stats.cooldown) * Weather.value("gadgets")
	var aim := _move_offset("ability_%d" % (slot + 1)) if kind.get("moves", false) else _aim_offset("ability_%d" % (slot + 1))
	if abilities[slot] == "leap":
		aim = _leap_way(aim)
	visual.rotation.y = atan2(aim.x, aim.z)
	_attack_time = 0.0
	charge.cancel()
	ask(&"submit_ability", [slot, global_position, visual.rotation.y, aim])
	if abilities[slot] == "leap":
		_leap_time = LEAP_TIME
		_leap = aim / LEAP_TIME
		velocity.y = GRAVITY * LEAP_TIME / 2.0

## The host says how long it still takes, because we asked too early or have just come back.
func belt_rests(item: String, left: float, refused: bool) -> void:
	if is_local:
		belt_wait[item] = [left, maxf(left, Healing.rest(item))]
		if refused:
			get_parent().hud.belt_not_yet(item)

func belt_left(item: String) -> float: return belt_wait[item][0] if belt_wait.has(item) else 0.0

## As far as this leap goes. A finger's pull and the arrow keys only know the shortest one, so theirs is stretched.
func _leap_way(aim: Vector3) -> Vector3:
	var far: float = Gadgets.of_player(id, "leap").far
	if hands == null and (InputMode.is_touch() or InputMode.is_mouse() and Settings.get_value("moves_by") == "keys"):
		aim *= far / float(GameData.abilities().leap.numbers.far)
	return aim.limit_length(far)

func _use_consumable(item: String, action: String) -> void:
	if Profile.count(item) > 0 and is_down() == (item == "spare_key") and (item != "spare_key" or HudDown.key_works()):
		if belt_left(item) > 0.0:
			get_parent().hud.belt_not_yet(item)
			return
		if item == "oil_can" and cans_left < 1:
			get_parent().hud.no_more_cans()
			return
		Net.submit_consumable.rpc_id(1, item, global_position, _aim_offset(action))

func _physics_process(delta: float) -> void:
	if not moves_here():
		return
	var can_act := controls_enabled and not is_down()
	var stick := Vector2.ZERO
	if can_act and is_local:
		stick = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var wish := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, GameCamera.YAW)
	var pressed: bool = can_act and (hands.take(&"blow") if hands else Input.is_action_just_pressed("attack") and not EmoteWheel.takes_clicks())
	var tapping: bool = is_local and Settings.get_value("attack_mode") == "tap"
	if hands and can_act:
		wish = hands.walk(self)
	_goes_on = tapping and can_act and _goes_on != pressed
	if pressed and (_goes_on or hands or InputMode.is_mouse() and not tapping):
		_attack_buffered = true      # asked here as well, so nothing on the display can ever swallow a blow
	dodge_cooldown = maxf(dodge_cooldown - delta, 0.0)
	for i in 2:
		ability_wait[i] = maxf(ability_wait[i] - delta, 0.0)
		again[i] = maxf(again[i] - delta, 0.0)
	for item in belt_wait:
		belt_wait[item][0] = maxf(belt_wait[item][0] - delta, 0.0)
	_leap_time = maxf(_leap_time - delta, 0.0)
	_shove = _shove.move_toward(Vector3.ZERO, 45.0 * delta)
	_attack_time = maxf(_attack_time - delta, 0.0)
	_combo_window = maxf(_combo_window - delta, 0.0)
	_dodge_time = maxf(_dodge_time - delta, 0.0)
	_since_roll += delta
	band_wait = maxf(band_wait - delta, 0.0)
	_lunge = _lunge.move_toward(Vector3.ZERO, 40.0 * delta)

	if can_act and stopped < 4 and (hands.take(&"roll") if hands else Input.is_action_just_pressed("dodge")) and _leap_time <= 0.0 and dodge_cooldown <= 0.0 and is_on_floor():
		dodge_cooldown = DODGE_COOLDOWN * dodge_part()
		_dodge_time = DODGE_TIME
		_count_roll(wish)
		_dodge_dir = wish.normalized() if wish.length() > 0.1 else visual.basis.z
		visual.rotation.y = atan2(_dodge_dir.x, _dodge_dir.z)
		_attack_time = 0.0      # a dodge cancels an attack
		charge.dodged()
		_attack_buffered = false
		_lunge = Vector3.ZERO
	if not can_act or stopped >= 3 or _dodge_time > 0.0 or _leap_time > 0.0:
		charge.cancel()
		_attack_buffered = _attack_buffered and stopped < 3
	elif _attack_time > 0.0:
		charge.tick(delta)
	elif is_on_floor():
		var step := charge.step(delta, _attack_buffered, _holds_on())
		if charge.active():
			_attack_buffered = false
		if step != Charge.NOT_YET:
			_start_attack(step)

	var flat := Vector3(velocity.x, 0, velocity.z)
	if _dodge_time > 0.0:
		flat = _dodge_dir * _dodge_speed
	elif _leap_time > 0.0:
		flat = _leap
	elif is_down():
		flat = Vector3.ZERO
	elif _attack_time > 0.0:
		flat = wish * SPEED * 0.25 + _lunge
		# Attacks never carry you off an edge; only walking or dodging can.
		if is_on_floor() and flat.length() > 0.1 and not _ground_at(global_position + flat.normalized() * 0.8):
			flat = Vector3.ZERO
			_lunge = Vector3.ZERO
	else:
		var pace := top_speed() * Weather.value("heroes") * Weather.push(wish) * LibraryBlot.pace(global_position) * charge.slow()
		flat = flat.limit_length(maxf(pace, top_speed())).move_toward(wish * pace, ACCEL * grip * delta)
		if charge.active() and Charge.skill(weapon).has("bolt"):
			var aim := _aim_direction()
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(aim.x, aim.z), 1.0 - exp(-22.0 * delta))
		elif wish.length() > 0.1:
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(wish.x, wish.z), 1.0 - exp(-18.0 * delta))
	if _shove.length() > 0.5:
		# Being thrown never carries you off an edge either.
		if _ground_at(global_position + _shove.normalized() * 0.8):
			flat += _shove
		else:
			_shove = Vector3.ZERO
	velocity = Vector3(flat.x, velocity.y - GRAVITY * delta, flat.z)
	move_and_slide()

	if is_down():
		pass
	elif _dodge_time > 0.0:
		_set_state(State.DODGE)
	elif _leap_time > 0.0:
		_set_state(State.LEAP)
	elif not is_on_floor() and velocity.y < -4.0:
		_set_state(State.FALL)
	else:
		_set_state(State.RUN if wish.length() > 0.1 and _attack_time <= 0.0 else State.IDLE)

	_track_safe_ground()
	if position.y < FALL_LIMIT:
		_return_to_ground()

	_send_timer += delta
	if _send_timer >= SEND_RATE:
		_send_timer = fmod(_send_timer, SEND_RATE)
		ask(&"submit_state", [global_position, visual.rotation.y, state])

## Rolling is never refused and protects as always. Only the way it carries you gets shorter, so it can't replace walking.
func _count_roll(wish: Vector3) -> void:
	roll_row = roll_row + 1 if _since_roll < ROW_PAUSE else 1
	_since_roll = 0.0
	var pace := top_speed() * Weather.value("heroes") * Weather.push(wish) * LibraryBlot.pace(global_position)
	_dodge_speed = DODGE_SPEED if roll_row <= LONG_ROLLS else minf(pace, DODGE_SPEED)
	if is_local:
		if _dots == null:
			_dots = RollDots.new()
			add_child(_dots)
		_dots.show_row(roll_row)
	if band_wait <= 0.0:
		band_wait = ArcherRules.BAND_REST * (0.5 if has_rule("trapper") else 1.0)
	if is_local:
		Diary.write("roll", [roll_row])
		Telemetry.rolled(roll_row)

func clear_rolls() -> void:
	roll_row = 0
	if _dots:
		_dots.visible = false

## Whether the attack button counts as held, see Charge. For hands that can't hold a button, one press
## starts and the next one lets go.
func _holds_on() -> bool:
	if hands:
		return hands.hold
	if EmoteWheel.takes_clicks():
		return false
	return _goes_on if Settings.get_value("attack_mode") == "tap" else Input.is_action_pressed("attack")

func _start_attack(step := Charge.PLAIN) -> void:
	_attack_buffered = false
	var fast := haste()
	if step == Charge.SKILL or Charge.is_bow(weapon):
		_combo_step = step
	else:
		_combo_step = (_combo_step + 1) % moves.size() if _combo_window > 0.0 else 0
	var move: Dictionary = Charge.skill(weapon) if step == Charge.SKILL else moves[_combo_step]
	_attack_time = move.time / fast
	_combo_window = move.time + 0.35 if step != Charge.SKILL else 0.0
	# Shots go to the mouse; swings follow your feet.
	var aim := _aim_direction() if move.has("bolt") else _move_offset("attack").normalized() if move.get("moves", false) else _swing_direction()
	visual.rotation.y = atan2(aim.x, aim.z)
	_lunge = aim * move.lunge
	play_attack(_combo_step)
	ask(&"submit_attack", [_combo_step, global_position, visual.rotation.y])

func _swing_direction() -> Vector3:
	if aim_override != Vector3.ZERO:
		return aim_override.normalized()
	if hands:
		return visual.basis.z
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if stick.length() > 0.1:
		return AimHelp.improve(self, "swing", Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, GameCamera.YAW)).normalized()
	return AimHelp.improve(self, "swing", visual.basis.z).normalized()

func _aim_direction() -> Vector3:
	return _aim_offset("attack").normalized()

## Where something takes you that carries your toy along: like _aim_offset, or the way you walk if you
## chose that in the settings. Standing still, it is the way you look.
func _move_offset(action: String) -> Vector3:
	if hands or aim_override != Vector3.ZERO or not InputMode.is_mouse() or Settings.get_value("moves_by") != "keys":
		return _aim_offset(action)
	return _swing_direction() * 6.0

## From the player to where they point: the mouse, a finger, or a few steps ahead on a gamepad.
func _aim_offset(action: String) -> Vector3: return AimHelp.improve(self, action, _pointed_at(action))

func _pointed_at(action: String) -> Vector3:
	if aim_override != Vector3.ZERO:
		return aim_override
	if hands:
		return visual.basis.z * 4.0
	if InputMode.is_touch() and touch_aim.is_valid():
		var pointed: Vector3 = touch_aim.call(action)
		return pointed if pointed != Vector3.ZERO else visual.basis.z * 4.0
	var cam := get_viewport().get_camera_3d()
	if InputMode.is_mouse() and cam:
		var mouse: Vector2 = Pointer.at()
		var ground := Plane(Vector3.UP, global_position.y + 0.9)
		var hit: Variant = ground.intersects_ray(cam.project_ray_origin(mouse), cam.project_ray_normal(mouse))
		if hit != null:
			var dir: Vector3 = hit - global_position
			dir.y = 0
			if dir.length() > 0.2:
				return dir
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > 0.2:
		return Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, GameCamera.YAW) * 8.0
	return visual.basis.z * 4.0

## Remembers the last spot with solid ground all around it, so falls return you there.
func _track_safe_ground() -> void:
	if not is_on_floor() or _dodge_time > 0.0 or _leap_time > 0.0 or hands and Engine.get_physics_frames() % 12 != id % 12:
		return
	for offset: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		if not _ground_at(global_position + offset * 1.1):
			return
	_safe_pos = global_position

func _ground_at(pos: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP, pos + Vector3.DOWN, 1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _return_to_ground() -> void:
	global_position = _safe_pos + Vector3.UP * 0.2
	velocity = Vector3.ZERO
	visual.once("Jump_Land", 0.4)
	if is_local:
		Telemetry.fell()
	ask(&"submit_fell")
