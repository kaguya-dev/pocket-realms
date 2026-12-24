shader_type spatial;
// Old felt: soft light, tiny fibres, worn spots and a fuzzy edge. For Tic, pockets and cushions.
render_mode cull_back;
uniform vec4 tint : source_color = vec4(1.0);
uniform float wear = 1.0;
varying vec3 spot;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { spot = VERTEX; }

void fragment() {
	float fibre = noise(spot * vec3(70.0, 24.0, 70.0)) * 0.6 + noise(spot * vec3(28.0, 80.0, 28.0)) * 0.4;
	float patches = noise(spot * 3.1 + 4.0);
	vec3 c = tint.rgb * (0.86 + 0.28 * fibre);
	c = mix(c, c * vec3(1.18, 1.12, 1.02) + 0.015, smoothstep(0.5, 0.85, patches) * wear * 0.7);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(-0.25, 0.6, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	SPECULAR_LIGHT += edge * 0.35 * tint.rgb * smoothstep(-0.4, 0.5, dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
}
