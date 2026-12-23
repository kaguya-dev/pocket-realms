shader_type sky;
// A deep violet night with chunky stars and one huge toy moon. The camera only ever looks down,
// so the moon hangs below the horizon, where it can be seen behind the islands.
uniform vec3 moon_dir = vec3(0.0, -0.5, -1.0);
uniform float moon_size = 0.13;
uniform vec3 high : source_color;
uniform vec3 low : source_color;
uniform vec3 moon : source_color;
uniform vec3 crater : source_color;

float dent(vec2 p, vec2 at, float r) { return smoothstep(r, r * 0.88, length(p - at)); }

void sky() {
	vec3 c = mix(high, low, smoothstep(-0.25, -0.9, EYEDIR.y));
	vec2 grid = vec2(atan(EYEDIR.x, EYEDIR.z), asin(EYEDIR.y)) * 13.0;
	vec2 cell = floor(grid);
	vec3 dice = fract(sin(vec3(dot(cell, vec2(12.99, 78.23)), dot(cell, vec2(39.35, 11.14)), dot(cell, vec2(73.16, 52.24)))) * 43758.5);
	float star = length(fract(grid) - 0.2 - 0.6 * dice.xy);
	c += vec3(0.9, 0.85, 1.0) * smoothstep(0.075, 0.03, star / (0.5 + dice.z)) * step(0.45, dice.z) * dice.z;
	vec3 side = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, moon_dir);
	float ahead = dot(EYEDIR, moon_dir);
	vec2 p = vec2(dot(EYEDIR, side), dot(EYEDIR, up)) / moon_size;
	float d = ahead > 0.0 ? length(p) : 9.0;
	c += moon * 0.32 * pow(smoothstep(2.6, 0.9, d), 2.0);
	float dents = max(max(dent(p, vec2(-0.42, 0.36), 0.24), dent(p, vec2(0.38, 0.5), 0.15)), max(dent(p, vec2(0.3, -0.42), 0.3), dent(p, vec2(-0.36, -0.36), 0.13)));
	dents = max(dents, max(dent(p, vec2(0.68, 0.08), 0.12), dent(p, vec2(-0.05, 0.02), 0.09)));
	vec3 face = mix(moon, crater, dents * 0.75) * (0.9 + 0.12 * dot(p, vec2(-0.5, 0.6)));
	COLOR = mix(c, face, smoothstep(1.0, 0.985, d));
}
