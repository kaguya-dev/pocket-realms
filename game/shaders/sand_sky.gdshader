shader_type sky;
// A late afternoon cut out of paper: turquoise above, apricot below, a huge low sun with slow rays,
// and rows of dunes that fade into the haze. The camera only ever looks down, so sun and dunes hang
// below the horizon, where they can be seen behind the islands.
uniform vec3 sun_dir = vec3(0.0, -0.5, -1.0);
uniform float sun_size = 0.12;
uniform vec3 high : source_color;
uniform vec3 middle : source_color;
uniform vec3 low : source_color;
uniform vec3 sun : source_color;
uniform vec3 dune_far : source_color;
uniform vec3 dune_near : source_color;

void sky() {
	float down = -EYEDIR.y;
	vec3 c = mix(high, middle, smoothstep(0.12, 0.5, down));
	c = mix(c, low, smoothstep(0.45, 0.8, down));
	vec3 side = normalize(cross(sun_dir, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, sun_dir);
	float ahead = dot(EYEDIR, sun_dir);
	vec2 p = vec2(dot(EYEDIR, side), dot(EYEDIR, up)) / sun_size;
	float d = ahead > 0.0 ? length(p) : 99.0;
	float turn = atan(p.x, p.y) + TIME * 0.02;
	float ray = smoothstep(-0.12, 0.12, sin(turn * 11.0));
	c = mix(c, sun, 0.26 * ray * smoothstep(5.0, 1.0, d));
	c = mix(c, sun, 0.4 * smoothstep(1.9, 1.0, d));
	c = mix(c, mix(sun, vec3(1.0), 0.45), smoothstep(1.0, 0.985, d));
	// Four rows of dunes, each lower, nearer and warmer than the one before.
	float around = atan(EYEDIR.x, EYEDIR.z);
	for (int i = 0; i < 4; i++) {
		float row = float(i);
		float crest = 0.56 + row * 0.085 - 0.03 * abs(sin(around * (5.0 + row * 1.0) + row * 1.7)) - 0.016 * sin(around * 3.0 + row * 2.6);
		vec3 paint = mix(dune_far, dune_near, row / 3.0);
		paint *= 1.0 + 0.10 * smoothstep(0.018, 0.0, down - crest);       // a lit edge, like the side of a card
		c = mix(c, paint, smoothstep(crest, crest + 0.003, down));
	}
	COLOR = c;
}
