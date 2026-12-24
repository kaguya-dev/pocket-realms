class_name FrozenBeat
## The beat of Frozen Music Box. Everything that attacks there strikes on it, so whoever listens
## (or watches the toys nod) knows when a blow comes. The host's clock leads; see frozen_twist.gd
## for how the music and the guests keep time with it.

const BEAT := 2.0 / 3.0          ## both tunes are written for 90 beats a minute
const BAR := BEAT * 3.0          ## and count to three

## Seconds since the first beat, on this PC.
static func time(world: Node) -> float:
	return world.now() + (world.twist.shift if world.twist and "shift" in world.twist else 0.0)

## Seconds until the first beat that is at least `least` away. `every` = 0.5 also allows half beats,
## 3 only the first beat of a bar.
static func wait(world: Node, least: float, every := 1.0) -> float:
	var t := time(world)
	var step := BEAT * every
	return ceilf((t + least) / step - 0.001) * step - t

## 1 right on a beat, fading to 0 before the next one.
static func pulse(world: Node) -> float:
	return pow(1.0 - fposmod(time(world), BEAT) / BEAT, 2.0)
