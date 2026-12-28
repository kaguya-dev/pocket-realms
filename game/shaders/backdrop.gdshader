shader_type spatial;
// Everything far below and behind the islands, see backdrop.gd. One mesh per depth holds many things; every point knows the middle of
// its thing (UV) and how that moves (UV2). It fades into the colour of the sky right behind it, so it is always paler than the game,
// at any hour and in any weather. Light is worked out per point: no lamps, no shadows, no pictures.
render_mode world_vertex_coords, unshaded, cull_back, shadows_disabled, fog_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform float bend = 0.0;
uniform float follow = 0.0;              // 1 = always as far away, 0 = stands still in the world
uniform vec2 home = vec2(0.0);           // the middle of the mission: there a depth that follows is exactly where it was put
uniform vec2 tile = vec2(0.0);           // to the right and ahead: things that left on one side come back on the other
uniform float ahead = 30.0;              // how far in front of the camera's focus the middle of a tile is
uniform float haze = 0.6;                // how much of the sky's colour everything has
uniform float haze_far = 0.0;            // and how much more in the distance
uniform vec2 distance_ = vec2(60.0, 130.0);
uniform float grey = 0.2;                // how much colour it loses
// From LevelSky, whenever they change.
uniform vec3 sky_high = vec3(0.5);
uniform vec3 sky_low = vec3(0.4);
uniform vec2 sky_from = vec2(0.2, 0.8);  // where, looking down, one turns into the other
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun = vec3(1.0);
uniform vec3 back_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 back = vec3(0.0);
uniform vec3 air = vec3(0.4);
varying vec3 paint;
varying vec3 at;
varying float veil;
const vec2 RIGHT = vec2(0.70710678, -0.70710678);        // of the picture; the camera never turns
const vec2 UP = vec2(-0.70710678, -0.70710678);

void vertex() {
	vec2 middle = UV;
	vec3 p = vec3(VERTEX.x - middle.x, VERTEX.y, VERTEX.z - middle.y);
	float size = 1.0;
	// UV2.y > 0: goes up and down so far. < 0: turns so fast, too.
	float turn = UV2.y < 0.0 ? TIME * -UV2.y : sin(TIME * 0.31 + UV2.x) * min(UV2.y, 1.0) * 0.22;
	float c = cos(turn);
	float s = sin(turn);
	p.xz = vec2(c * p.x + s * p.z, c * p.z - s * p.x);
	vec3 n = vec3(c * NORMAL.x + s * NORMAL.z, NORMAL.y, c * NORMAL.z - s * NORMAL.x);
	p.y += sin(TIME * 0.37 + UV2.x * 1.7) * max(UV2.y, 0.0);
	if (tile.x > 0.0) {
		vec2 off = middle - bend_center.xz;
		vec2 seen = vec2(dot(off, RIGHT), dot(off, UP) - ahead);
		seen = mod(seen + tile * 0.5, tile) - tile * 0.5;
		vec2 rim = tile * 0.5 - abs(seen);
		size = smoothstep(0.0, 7.0, min(rim.x, rim.y));      // nobody sees one come or go
		seen.y += ahead;
		middle = bend_center.xz + RIGHT * seen.x + UP * seen.y;
		p *= vec3(size, 1.0, size);
	}
	middle += (bend_center.xz - home) * follow;
	VERTEX = vec3(middle.x + p.x, p.y, middle.y + p.z);
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	color = mix(color, vec3(dot(color, vec3(0.3, 0.59, 0.11))), grey);
	vec3 light = air * (0.85 + 0.15 * n.y) + sun * smoothstep(-0.12, 0.45, dot(n, sun_dir)) + back * smoothstep(-0.12, 0.45, dot(n, back_dir));
	paint = color * mix(vec3(1.25), light, COLOR.a);         // alpha 0: a lamp, it shines by itself
	at = VERTEX;
	veil = clamp(haze + haze_far * smoothstep(distance_.x, distance_.y, distance(VERTEX, CAMERA_POSITION_WORLD)) - 0.25 * (1.0 - COLOR.a), 0.0, 1.0);
}

void fragment() {
	float down = normalize(CAMERA_POSITION_WORLD - at).y;
	ALBEDO = mix(paint, mix(sky_high, sky_low, smoothstep(sky_from.x, sky_from.y, down)), veil);
}
