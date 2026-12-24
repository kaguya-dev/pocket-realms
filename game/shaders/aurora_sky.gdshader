shader_type sky;
// The inside of a velvet-blue music box: small stars and slow curtains of northern light.
// The camera only ever looks down, so everything is drawn below the horizon, behind the islands.
uniform vec3 high : source_color = vec3(0.30, 0.52, 0.78);
uniform vec3 low : source_color = vec3(0.07, 0.13, 0.36);
uniform vec3 green : source_color = vec3(0.35, 0.95, 0.80);
uniform vec3 violet : source_color = vec3(0.62, 0.48, 0.98);
uniform vec3 gold : source_color = vec3(1.0, 0.80, 0.48);
uniform vec3 ahead = vec3(0.0, 0.0, -1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void sky() {
	float h = -EYEDIR.y;
	vec3 c = mix(high, low, smoothstep(0.18, 0.85, h));
	vec3 side = normalize(cross(ahead, vec3(0.0, 1.0, 0.0)));
	float across = atan(dot(EYEDIR, side), dot(EYEDIR, ahead));
	// Two curtains, hanging from a wavy line and fading downward.
	for (int i = 0; i < 2; i++) {
		float n = float(i);
		float wave = 0.36 + 0.16 * n + 0.05 * sin(across * 4.0 + TIME * 0.05 + n * 2.0) + 0.025 * sin(across * 9.0 - TIME * 0.07);
		float hang = h - wave;
		float fold = 0.65 + 0.35 * sin(across * 34.0 + 6.0 * sin(across * 5.0 + n) + TIME * 0.12);
		float light = smoothstep(-0.03, 0.015, hang) * smoothstep(0.24, 0.0, hang) * fold;
		c += mix(green, violet, clamp(hang * 5.0 + n * 0.4, 0.0, 1.0)) * light * 0.34;
	}
	vec2 grid = vec2(across, asin(clamp(EYEDIR.y, -1.0, 1.0))) * 15.0;
	vec2 cell = floor(grid);
	float dice = hash(cell);
	float star = length(fract(grid) - 0.2 - 0.6 * vec2(hash(cell + 3.1), hash(cell + 7.7)));
	float size = 0.03 + 0.06 * hash(cell + 1.3);
	c += mix(vec3(0.85, 0.95, 1.0), gold, step(0.93, dice)) * smoothstep(size, size * 0.4, star) * step(0.66, dice) * 0.9;
	COLOR = c;
}
