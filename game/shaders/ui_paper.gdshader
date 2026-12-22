shader_type canvas_item;
// Kraft paper: faint flecks, so big cream areas don't look like plastic.
varying vec2 p;

// Whole-number hash: the usual sin() trick rounds differently per call and leaves visible seams.
float hash(vec2 v) {
	uint n = uint(int(v.x) + 4096) * 1597334677u ^ uint(int(v.y) + 4096) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) & 0xffffu) / 65535.0;
}
float noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = smoothstep(0.0, 1.0, fract(v));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { p = VERTEX; }

void fragment() {
	float fleck = smoothstep(0.86, 0.95, noise(p * vec2(0.22, 0.5)));
	COLOR.rgb *= 1.0 + (noise(p * 0.03) - 0.5) * 0.05 - fleck * 0.07;
}
