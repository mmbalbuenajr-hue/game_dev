shader_type canvas_item;
// Tall grass clumps (game/world/tall_grass.gd): one material for them all. The node's origin is the
// clump's base. The wind as in sway.gdshader (Breeze) (rows slide sideways, more toward the top, a wave
// travelling up), plus:
//   - parting: clumps near `pusher` (the player's feet) bend away from him;
//   - trodden: clumps along `trail` (where someone walked) lean the way he went, flattened, and
//     straighten as TallGrass eases them back;
//   - see-through: blades of clumps standing just in front of him that cover his body above the
//     knee go faint, so he wades through it knee-deep and stays readable.

global uniform float wind_blow; // Breeze: 0.12 a still day .. 1 a storm
global uniform vec4 stir_0;
global uniform vec4 stir_1;
global uniform vec4 stir_2;
global uniform vec4 stir_3;
global uniform vec4 stir_4;
global uniform vec4 stir_5;
global uniform vec4 stir_6;
global uniform vec4 stir_7;
uniform float strength = 1.2; // max sideways sway at the top, in art pixels
uniform float speed = 1.0;
uniform float rigid = 0.12; // bottom fraction of the sprite that never moves
uniform vec2 pusher = vec2(-100000.0);
uniform float push_radius = 15.0;
uniform float push_strength = 4.0;
uniform vec4 trail[32]; // x, y, and how it leans there (direction x strength)
uniform int trail_count = 0;
uniform float trail_radius = 15.0;
uniform float trail_lean = 8.0; // px at the top
uniform float see_through = 0.38; // alpha of blades over him above the knee

varying float v_phase;
varying vec2 v_base;
varying vec2 v_world;
varying vec4 v_modulate;
varying vec2 v_lean;
varying vec2 v_wind; // the lean of the gust, a second small wave
varying float v_aside; // pushed by others than him

void press(vec4 who, inout float aside) { // townsfolk, beasts, monsters, other hunters
	if (who.w > 0.0) {
		vec2 away = v_base - who.xy;
		aside += (away.x >= 0.0 ? 1.0 : -1.0) * clamp(1.25 * (1.0 - length(away * vec2(1.0, 1.6)) / (who.w + 2.0)), 0.0, 1.0) * (3.5 + 4.0 * who.z);
	}
}

void vertex() {
	v_base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_phase = v_base.x * 0.031 + v_base.y * 0.017;
	v_modulate = COLOR;
	v_lean = vec2(0.0);
	float gust = sin(TIME * 1.05 - v_base.x * 0.021 - v_base.y * 0.009 + 1.3 * sin(v_base.y * 0.013 + v_base.x * 0.004));
	float big = 0.6 + 0.4 * sin(TIME * 0.29 - v_base.x * 0.006 + v_base.y * 0.005);
	v_wind = vec2(0.35 + gust * 0.65, 1.0) * big * strength * (0.4 + wind_blow * 3.4);
	v_aside = 0.0;
	press(stir_0, v_aside);
	press(stir_1, v_aside);
	press(stir_2, v_aside);
	press(stir_3, v_aside);
	press(stir_4, v_aside);
	press(stir_5, v_aside);
	press(stir_6, v_aside);
	press(stir_7, v_aside);
	for (int i = 0; i < trail_count; i++) {
		float k = clamp(1.4 * (1.0 - length((v_base - trail[i].xy) * vec2(1.0, 1.3)) / trail_radius), 0.0, 1.0);
		vec2 lean = trail[i].zw * k;
		if (dot(lean, lean) > dot(v_lean, v_lean)) {
			v_lean = lean;
		}
	}
}

void fragment() {
	float h = 1.0 - UV.y; // 0 at the bottom, 1 at the top
	float w = smoothstep(rigid, 1.0, h);
	float t = TIME * speed;
	float shift = (v_wind.x + v_wind.y * 0.3 * sin(t * 2.6 + v_phase * 9.0 - h * 3.0)) * w + v_aside * w;

	vec2 away = v_base - pusher;
	float near = clamp(1.0 - length(away * vec2(1.0, 1.6)) / push_radius, 0.0, 1.0);
	float side = away.x >= 0.0 ? 1.0 : -1.0;
	shift += side * near * push_strength * w;
	shift += v_lean.x * trail_lean * w;

	// pressed down: more when he walked up or down the screen, where there is no sideways lean to see
	float flat_by = length(v_lean) * 0.22 + abs(v_lean.y) * 0.2;
	vec2 uv = vec2(UV.x - shift * TEXTURE_PIXEL_SIZE.x, 1.0 - h / (1.0 - flat_by));
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0) {
		c.a = 0.0;
	}
	// in front of him (its base below his feet, close) and over his body above the knee
	float in_front = step(pusher.y, v_base.y) * step(v_base.y - pusher.y, 26.0);
	float over = step(abs(v_world.x - pusher.x), 7.0) * step(v_world.y, pusher.y - 7.0) * step(pusher.y - 32.0, v_world.y);
	c.a *= mix(1.0, see_through, in_front * over);
	COLOR = c * v_modulate;
}
