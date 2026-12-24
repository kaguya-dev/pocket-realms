shader_type sky;
// A library at night: bookcases as high as the room, a round window with the moon in it, and lamps that
// somebody forgot. The camera only ever looks down, so all of it hangs below the horizon, where it can be
// seen behind the islands.
uniform vec3 moon_dir = vec3(0.0, -0.5, -1.0);
uniform vec3 high : source_color;
uniform vec3 low : source_color;
uniform vec3 wood : source_color;
uniform vec3 lamp : source_color;
uniform vec3 night : source_color;
uniform vec3 moon : source_color;
uniform vec3 book_a : source_color;
uniform vec3 book_b : source_color;
uniform vec3 book_c : source_color;

const float CASES = 18.0;

float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void sky() {
	float down = -EYEDIR.y;
	float around = atan(EYEDIR.x, EYEDIR.z) / 6.2831853 + 0.5;
	vec3 wall = mix(high, low, smoothstep(0.1, 0.8, down));
	vec3 c = wall;
	// Bookcases, one beside the other, each with shelves of its own.
	float place = around * CASES;
	float number = floor(place);
	float x = fract(place);
	float rows = 15.0;
	float level = down * rows + 0.3 * dice(vec2(number, 3.0));
	float row = floor(level);
	float y = fract(level);                                    // 0 = under the board above, 1 = on the board
	float inside = step(0.07, x) * step(x, 0.93);
	float slots = 13.0;
	float slot = floor((x - 0.07) / 0.86 * slots);
	float along = fract((x - 0.07) / 0.86 * slots);
	float luck = dice(vec2(slot + number * 31.0, row));
	float tall = 0.42 + 0.36 * dice(vec2(row, slot + number * 17.0));
	float book = inside * step(1.0 - tall, y) * step(y, 0.9) * step(0.05, along) * step(along, 0.95) * step(0.14, luck);
	vec3 paint = luck < 0.42 ? book_a : luck < 0.72 ? book_b : book_c;
	paint = mix(paint, wall, 0.42) * (0.7 + 0.5 * dice(vec2(slot, number)));
	paint *= 1.0 + 0.5 * step(abs(y - 0.62), 0.03);
	c = mix(c * 0.62, paint, book);
	c = mix(c, wood, inside * step(0.9, y));
	c = mix(c, wood * 1.25, 1.0 - inside);
	// Every third case has a lamp in front of it.
	float third = mod(number, 3.0);
	vec2 to = vec2((x - 0.5) * 6.2831853 / CASES * sqrt(max(1.0 - down * down, 0.01)), down - 0.42 - 0.16 * dice(vec2(number, 9.0)));
	float lit = step(third, 0.5);
	c += lamp * 0.45 * lit * pow(smoothstep(0.17, 0.0, length(to)), 2.0);
	c = mix(c, mix(lamp, vec3(1.0), 0.45), lit * smoothstep(0.022, 0.018, length(to)));
	// The window.
	vec3 side = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, moon_dir);
	vec2 p = vec2(dot(EYEDIR, side), dot(EYEDIR, up)) / 0.3;
	float away = dot(EYEDIR, moon_dir) > 0.0 ? length(p) : 9.0;
	vec2 cell = floor(p * 9.0);
	float star = step(0.82, dice(cell)) * smoothstep(0.16, 0.06, length(fract(p * 9.0) - 0.5));
	vec3 view = night + vec3(0.7) * star;
	float disc = length(p - vec2(0.22, 0.2));
	view += night * vec3(0.9, 1.5, 1.3) * smoothstep(0.9, 0.2, disc);
	view = mix(view, moon, smoothstep(0.34, 0.32, disc) * smoothstep(0.27, 0.29, length(p - vec2(0.08, 0.28))));
	view = mix(view, wood * 0.8, max(step(abs(p.x), 0.03), step(abs(p.y), 0.03)));
	c += moon * 0.10 * smoothstep(2.2, 1.0, away);
	c = mix(c, wood * 1.5, smoothstep(1.13, 1.12, away));
	c = mix(c, view, smoothstep(1.0, 0.99, away));
	COLOR = c;
}
