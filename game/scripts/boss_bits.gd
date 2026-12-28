class_name BossBits
## What the boss variants share: steps added to a running plan, blows along lanes, and warming up
## their tricks before the fight.

## Adds a step to the plan that is already running.
static func later(foe: Enemy, seconds: float, what: Callable) -> void:
	foe._plan.append([foe._clock + seconds, what])
	foe._plan.sort_custom(func(a, b): return a[0] < b[0])

## Hurts everyone standing in a "lane" mark.
static func hurt_lane(world: Node, from: Vector3, yaw: float, length: float, wide: float, amount: float, push: float, type := "phys") -> void:
	var dir := toward(yaw)
	for t in world.host_targets():
		var at: Vector3 = (t.pos - from) * Vector3(1, 0, 1)
		var along := at.dot(dir)
		if along > -0.2 and along < length + 0.2 and absf(at.cross(dir).y) < wide * 0.5 + 0.1 and absf(t.pos.y - from.y) < 2.5:
			world.host_hurt_player(t.id, amount, t.pos - dir, push, type)

static func toward(yaw: float) -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))

static func yaw_of(dir: Vector3) -> float: return atan2(dir.x, dir.z)

## A line across a round floor: [where it starts, how long it is]. `off` = how far beside the middle.
static func chord(home: Vector3, radius: float, yaw: float, off: float) -> Array:
	var half := sqrt(maxf(radius * radius - off * off, 0.0))
	return [home + Vector3(cos(yaw), 0, -sin(yaw)) * off - toward(yaw) * half, half * 2.0]

## The same as a lane, [start, yaw, length], and no longer than `most`.
static func short_chord(home: Vector3, radius: float, yaw: float, off: float, most: float) -> Array:
	var line := chord(home, radius, yaw, off)
	var length := minf(line[1], most)
	return [line[0] + toward(yaw) * (line[1] - length) * 0.5, yaw, length]

## Lanes that cross each other: whoever stands where two meet is hurt once.
static func hurt_lanes(world: Node, lanes: Array, wide: float, amount: float, push: float) -> void:
	for t in world.host_targets():
		for lane in lanes:
			var dir := toward(lane[1])
			var at: Vector3 = (t.pos - lane[0]) * Vector3(1, 0, 1)
			var along := at.dot(dir)
			if along > -0.1 and along < lane[2] + 0.1 and absf(at.cross(dir).y) < wide * 0.5 + 0.1:
				world.host_hurt_player(t.id, amount, t.pos - dir, push)
				break

## A clay material for things that lie or fly around, with an ink line.
static func clay(line := 0.05) -> ShaderMaterial:
	var mat := FoeFx.ink_ball(Color.WHITE, line)
	mat.set_shader_parameter("vertex_tint", true)
	mat.set_shader_parameter("glow", 0.12)
	return CraftThings.plain(mat) if line > 0.0 else mat

## See Warmup.
static func warm(stage: Node3D) -> void:
	Warmup.stand_still(stage, [BossFlood.new(3.0, [Vector3(1, 0, 0)], 1.0, 1.0, true), BossPancake.new(1.0, 1.0, 1.0, 0.0, 0.0), BossBale.new(3.0, 1.0, 1.0, 0.0),
		BossAnchor.new(3.0, 1.0, 1.0, null), BossToast.new(-1, 1.0, 0.0), BossClaw.new(1.0), BossCoil.new(1.0), BossZap.new(3.0),
		BossSnowball.new(3.0, 0.5, 0.6, 1.0, 1.0, 0.0, false), BossTraps.new(2.0, 3.0, 0, 1.0), BossFlake.new(3.0, 1.0, 1.0), BossWall.new(3.0, 1.0), BossCarpet.new(3.0),
		BossTwister.new(0.0, 1.0, 1.0, 3.0, 0.0), BossTrench.new(3.0, 1.0, 1.0, 1.0, 0.0)])
