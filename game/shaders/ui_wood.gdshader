shader_type canvas_item;
// Painted wood grain for any flat interface shape. Ink outlines are so dark that they stay clean.
uniform float strength = 0.13;
uniform float plank = 0.0;      // height of one board in pixels, 0 = a single piece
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
	float board = plank > 0.0 ? floor(p.y / plank) : 0.0;
	vec2 q = p + vec2(board * 517.0, board * 31.0);
	float rings = q.y * 0.075 + noise(q * vec2(0.006, 0.03)) * 4.5;
	float line = smoothstep(0.55, 1.0, abs(fract(rings) * 2.0 - 1.0));
	float fibre = noise(q * vec2(0.035, 0.9)) - 0.5;
	float shade = 1.0 - line * strength + fibre * strength * 0.8;
	if (plank > 0.0) {
		shade *= 0.95 + 0.1 * hash(vec2(board, 3.0));
		float seam = p.y - board * plank;
		shade *= mix(0.55, 1.0, smoothstep(1.0, 3.0, seam)) * (1.0 + 0.12 * (1.0 - smoothstep(3.0, 6.0, seam)));
	}
	COLOR.rgb *= shade;
}
