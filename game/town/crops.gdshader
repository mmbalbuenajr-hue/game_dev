shader_type canvas_item;
// The farmer's crops (TownField): each picture is a whole row of plants, or one flower, its foot at the bottom. Everything counts in
// world pixels, so rows of any width move as one field:
//   - the wind goes over the land in gusts from west to east, the higher the stalk the wider it leans;
//   - `shine`: where a gust bends ripe grain it catches the light, so waves are seen to run through it;
//   - whoever walks in it (`walkers`) parts it; over the player himself (the first) it turns see-through above the knee.

uniform float wind = 0.2; // 0.12 a still day .. 1 a storm
uniform float shine = 0.0;
uniform float snow = 0.0;
uniform vec4 walkers[8]; // x, y, how fast (0..1), how wide (0: a man)
uniform int walker_count = 0;
uniform vec2 player = vec2(-100000.0);
uniform float see_through = 0.4;

varying vec2 v_foot;
varying vec2 v_world;
varying vec4 v_modulate;

void vertex() {
	v_foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_modulate = COLOR;
}

void fragment() {
	float up = (1.0 - UV.y) / TEXTURE_PIXEL_SIZE.y - 2.0; // px over the ground
	float w = clamp(up / 20.0, 0.0, 1.3);
	w = w * w * 0.5 + w * 0.5;
	float x = v_world.x;
	float y = v_foot.y;
	float gust = sin(TIME * 1.15 - x * 0.021 - y * 0.009 + 1.3 * sin(y * 0.013 + x * 0.004));
	float big = 0.6 + 0.4 * sin(TIME * 0.31 - x * 0.006 + y * 0.005);
	float flutter = sin(TIME * 3.7 - x * 0.11 + y * 0.7) * 0.35;
	float lean = (0.35 + gust * 0.65) * big + flutter * 0.45;
	float shift = lean * (0.7 + wind * 4.6) * w;
	float flat_by = 0.0;
	for (int i = 0; i < walker_count; i++) {
		vec2 away = vec2(x - shift, y) - walkers[i].xy;
		float near = clamp(1.0 - length(away * vec2(1.0, 1.7)) / (walkers[i].w > 0.0 ? 15.0 * walkers[i].w : 15.0), 0.0, 1.0); // (w: something small)
		shift += (away.x >= 0.0 ? 1.0 : -1.0) * near * (3.0 + 3.0 * walkers[i].z) * w;
		flat_by = max(flat_by, near * 0.22);
	}
	vec2 uv = vec2(UV.x - shift * TEXTURE_PIXEL_SIZE.x, 1.0 - (1.0 - UV.y) / (1.0 - flat_by));
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0) {
		c.a = 0.0;
	}
	float bright = max(gust * big, 0.0);
	c.rgb *= 1.0 + shine * (bright * 0.34 - 0.08) * smoothstep(6.0, 14.0, up) * (0.45 + wind);
	if (snow > 0.0) { // it lies on what looks up
		float under = texture(TEXTURE, uv - vec2(0.0, 1.5) * TEXTURE_PIXEL_SIZE).a;
		vec2 px = floor(vec2(x, v_world.y) * 0.5);
		if (under < 0.5 || fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5) < 0.30) {
			c.rgb = mix(c.rgb, vec3(0.82, 0.87, 0.93), snow * 0.9);
		}
	}
	float in_front = step(player.y, y) * step(y - player.y, 26.0);
	float over = step(abs(x - player.x), 7.0) * step(v_world.y, player.y - 7.0) * step(player.y - 32.0, v_world.y);
	c.a *= mix(1.0, see_through, in_front * over);
	COLOR = c * v_modulate;
}
