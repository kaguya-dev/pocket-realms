shader_type sky;
// Inside the big top after dark. The camera only ever looks down, so the tent is turned over: its stripes run together far
// below the islands, strings of bulbs hang across them, and two spotlights wander about looking for the star of the evening.
uniform vec3 high : source_color;
uniform vec3 low : source_color;
uniform vec3 stripe : source_color;
uniform vec3 bulb : source_color;
uniform vec3 spot : source_color;

float dice(float p) { return fract(sin(p * 12.9898) * 43758.5453); }

float beam(vec3 look, vec3 to, float size) { return smoothstep(size, size * 0.72, acos(clamp(dot(look, normalize(to)), -1.0, 1.0))); }

void sky() {
	float down = -EYEDIR.y;
	float around = atan(EYEDIR.x, EYEDIR.z) / 6.2831853 + 0.5;
	vec3 c = mix(high, low, smoothstep(0.05, 0.75, down));
	// Cloth: broad stripes with a soft fold in each, fading where they meet.
	float cloth = around * 28.0;
	float side = abs(fract(cloth) - 0.5);
	float on = smoothstep(0.235, 0.265, side);
	float fold = 0.92 + 0.08 * cos(fract(cloth * 2.0) * 6.2831853);
	c = mix(c, stripe, on * 0.62 * smoothstep(0.98, 0.7, down)) * fold;
	// Tongues along the rows where one ring of cloth is sewn to the next.
	for (int i = 0; i < 2; i++) {
		float edge = 0.42 + 0.3 * float(i);
		float scallop = edge + 0.02 * abs(sin(around * 28.0 * 3.14159265));
		c *= 1.0 - 0.22 * smoothstep(0.016, 0.0, abs(down - scallop));
	}
	// Two strings of bulbs, sagging from pole to pole.
	for (int i = 0; i < 2; i++) {
		float span = around * (9.0 + 3.0 * float(i)) + 0.4 * float(i);
		float sag = 0.30 + 0.24 * float(i) + 0.05 * (1.0 - 4.0 * pow(fract(span) - 0.5, 2.0));
		float many = around * (180.0 - 40.0 * float(i));
		vec2 p = vec2((fract(many) - 0.5) / many * around * 6.2831853 * sqrt(max(1.0 - down * down, 0.01)), down - sag);
		float d = length(p);
		float shine = 0.7 + 0.3 * sin(TIME * 2.0 + dice(floor(many)) * 6.28);
		c += bulb * (0.75 * smoothstep(0.0065, 0.004, d) + 0.16 * smoothstep(0.024, 0.0, d)) * shine;
	}
	// The spotlights.
	for (int i = 0; i < 2; i++) {
		float t = TIME * (0.09 + 0.03 * float(i)) + float(i) * 2.6;
		vec3 to = vec3(sin(t) * 0.7, -0.75 - 0.1 * sin(t * 1.7), cos(t * 0.8) * 0.7);
		c += spot * 0.16 * beam(EYEDIR, to, 0.24);
	}
	COLOR = c;
}
