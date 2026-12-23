shader_type sky;
// Dusk at the horizon, deep blue above and below, with toy-like round stars.
uniform vec3 dusk : source_color = vec3(1.0, 0.66, 0.78);
uniform vec3 middle : source_color = vec3(0.50, 0.42, 0.86);
uniform vec3 deep : source_color = vec3(0.17, 0.20, 0.53);

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void sky() {
	float h = abs(EYEDIR.y);
	vec3 c = mix(mix(dusk, middle, smoothstep(0.0, 0.38, h)), deep, smoothstep(0.3, 0.8, h));
	vec3 p = EYEDIR * 26.0;
	vec3 cell = floor(p);
	float seed = hash(cell);
	vec3 middle_of = cell + 0.3 + 0.4 * vec3(hash(cell + 1.7), hash(cell + 5.1), hash(cell + 9.3));
	float dot_size = mix(0.05, 0.13, fract(seed * 91.0));
	float star = smoothstep(dot_size, dot_size * 0.5, distance(p, middle_of)) * step(0.72, seed);
	COLOR = c + vec3(0.85, 0.9, 1.0) * star * smoothstep(0.05, 0.4, h);
}
