shader_type sky;
// Game night in the living room: berry-red wallpaper with a diamond pattern, one warm lamp, and shelves
// full of game boxes. The camera only ever looks down, so all of it hangs below the horizon, where it
// can be seen behind the islands.
uniform vec3 lamp_dir = vec3(0.0, -0.5, -1.0);
uniform float lamp_size = 0.15;
uniform vec3 high : source_color;
uniform vec3 low : source_color;
uniform vec3 lamp : source_color;
uniform vec3 shelf : source_color;
uniform vec3 box_a : source_color;
uniform vec3 box_b : source_color;
uniform vec3 box_c : source_color;

float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void sky() {
	float down = -EYEDIR.y;
	float around = atan(EYEDIR.x, EYEDIR.z);
	vec3 c = mix(high, low, smoothstep(0.1, 0.62, down));
	// Wallpaper: diamonds, a little lighter, with a dot in each.
	vec2 g = vec2(around * 9.0, down * 11.0);
	vec2 d = abs(fract(vec2(g.x + g.y, g.x - g.y)) - 0.5);
	c *= 1.0 + 0.10 * smoothstep(0.47, 0.485, max(d.x, d.y)) + 0.14 * smoothstep(0.09, 0.07, length(fract(vec2(g.x + g.y, g.x - g.y)) - 0.5));
	// The lamp: a round paper globe and the light around it.
	vec3 side = normalize(cross(lamp_dir, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, lamp_dir);
	vec2 p = vec2(dot(EYEDIR, side), dot(EYEDIR, up)) / lamp_size;
	float away = dot(EYEDIR, lamp_dir) > 0.0 ? length(p) : 9.0;
	c += lamp * 0.42 * pow(smoothstep(4.6, 0.8, away), 2.0);
	c = mix(c, mix(lamp, vec3(1.0), 0.5) * (1.0 - 0.06 * step(0.8, abs(sin(p.y * 9.0)))), smoothstep(1.0, 0.985, away));
	c = mix(c, shelf, step(1.0, p.y) * step(abs(p.x), 0.035) * step(away, 8.0));
	// Three boards, each nearer and lower, with boxes that stand and lie on them.
	for (int i = 0; i < 3; i++) {
		float row = float(i);
		float board = 0.70 + row * 0.11;
		float many = 46.0 - row * 6.0;
		float slot = floor((around + row * 0.7) * many / 6.2831853 * 1.0);
		float along = fract((around + row * 0.7) * many / 6.2831853);
		float luck = dice(vec2(slot, row));
		float tall = 0.035 + 0.05 * luck;
		float in_box = step(board - tall, down) * step(down, board) * step(0.04, along) * step(along, 0.97) * step(0.16, luck);
		vec3 paint = luck < 0.42 ? box_a : luck < 0.72 ? box_b : box_c;
		paint *= 0.80 + 0.12 * row;
		paint *= 1.0 + 0.45 * step(abs(down - board + tall * 0.55), 0.007) * step(0.2, along) * step(along, 0.8);
		c = mix(c, paint, in_box);
		c = mix(c, shelf * (0.85 + 0.2 * row), step(board, down) * step(down, board + 0.016));
	}
	COLOR = c;
}
