shader_type canvas_item;
// Wild plants and trees, alive (docs/seasons.md "Wild things"). The wind (Breeze) goes over the land in gusts from west to east, so
// neighbours lean one after the other; leaves flutter by themselves; low plants part for whoever walks through them.
// Rows slide sideways by parts of a pixel: 2D is drawn at screen resolution, so it moves smoothly while the art stays crisp.
// The local player bends them through PlantReactor (skew); everybody else comes in `stir_*`.

global uniform float wind_blow; // 0.12 a still day .. 1 a storm
global uniform vec4 stir_0; // where someone walks (x, y), how fast (0..1), how wide in px (0: nobody)
global uniform vec4 stir_1;
global uniform vec4 stir_2;
global uniform vec4 stir_3;
global uniform vec4 stir_4;
global uniform vec4 stir_5;
global uniform vec4 stir_6;
global uniform vec4 stir_7;

uniform float strength = 1.5; // how far the top leans, in art pixels, on a windy day
uniform float speed = 1.0;
uniform float rigid = 0.3; // the lowest part of the picture that never moves
uniform float rustle = 0.5; // px each leaf flutters
uniform float give = 1.0; // how much it yields to those who walk into it (trees: 0)

varying vec4 v_modulate;
varying vec4 v_lean; // the wind's lean, pushed aside, pressed down, phase

void press(vec4 who, vec2 base, inout float aside, inout float low) {
	if (who.w <= 0.0) {
		return;
	}
	vec2 away = base - who.xy;
	float near = clamp(1.25 * (1.0 - length(away * vec2(1.0, 1.7)) / who.w), 0.0, 1.0);
	aside += (away.x >= 0.0 ? 1.0 : -1.0) * near * (3.0 + 3.5 * who.z);
	low = max(low, near * (0.10 + 0.12 * who.z));
}

void vertex() {
	vec2 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	v_modulate = COLOR; // vertex colour / modulate only (fragment COLOR already includes the texture)
	float t = TIME * speed;
	float gust = sin(TIME * 1.05 - base.x * 0.021 - base.y * 0.009 + 1.3 * sin(base.y * 0.013 + base.x * 0.004));
	float big = 0.6 + 0.4 * sin(TIME * 0.29 - base.x * 0.006 + base.y * 0.005);
	float own = sin(t * 1.7 + base.x * 0.37 + base.y * 0.61); // it springs in its own time
	v_lean.x = ((0.30 + gust * 0.7) * big + own * 0.28) * strength * (0.35 + wind_blow * 2.1);
	v_lean.yz = vec2(0.0);
	if (give > 0.0) {
		press(stir_0, base, v_lean.y, v_lean.z);
		press(stir_1, base, v_lean.y, v_lean.z);
		press(stir_2, base, v_lean.y, v_lean.z);
		press(stir_3, base, v_lean.y, v_lean.z);
		press(stir_4, base, v_lean.y, v_lean.z);
		press(stir_5, base, v_lean.y, v_lean.z);
		press(stir_6, base, v_lean.y, v_lean.z);
		press(stir_7, base, v_lean.y, v_lean.z);
		v_lean.yz *= give;
	}
	v_lean.w = base.x * 0.031 + base.y * 0.017;
}

void fragment() {
	float h = 1.0 - UV.y; // 0 at the bottom, 1 at the top
	float w = smoothstep(rigid, 1.0, h);
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	float flap = rustle * (0.30 + wind_blow) * min(w * 2.5, 1.0);
	vec2 leaf = vec2(sin(TIME * 3.3 * speed + px.y * 0.52 + px.x * 0.31 + v_lean.w), sin(TIME * 2.6 * speed - px.x * 0.47 + px.y * 0.26 + v_lean.w)) * flap;
	float shift = clamp(v_lean.x * w, -4.5, 4.5) + v_lean.y * w;
	vec2 uv = vec2(UV.x - (shift + leaf.x) * TEXTURE_PIXEL_SIZE.x, 1.0 - h / (1.0 - v_lean.z) + leaf.y * 0.7 * TEXTURE_PIXEL_SIZE.y);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0) {
		c.a = 0.0;
	}
	COLOR = c * v_modulate;
}
