shader_type canvas_item;
// The land on both maps, painted on old parchment (MapLand). `data` says what is where: red = bare earth, green = trees and rocks, blue = water,
// alpha = how much he knows of it; red and blue together = built, green then says what (Minimap.FLOOR ... FORT). Everything is fixed to the land,
// so it moves with it.

uniform sampler2D data : filter_linear, repeat_disable;
uniform sampler2D parchment : filter_linear_mipmap, repeat_enable;
uniform sampler2D forest : filter_linear_mipmap, repeat_enable;
uniform sampler2D water : filter_linear_mipmap, repeat_enable;
uniform sampler2D leather : filter_linear_mipmap, repeat_enable;
uniform vec2 rect_size = vec2(90.0);
uniform vec2 origin = vec2(0.0); // the tile at the upper left corner
uniform float tile_px = 3.0;
uniform float grow = 12.0; // px round it that `data` holds as well
uniform float circle = 0.0;
uniform float crowns = 1.0; // each tree as a spot of ink
uniform float engraved = 1.0; // woods as an engraving
uniform vec3 wood_tint = vec3(1.0);
uniform vec3 floor_tint = vec3(0.5, 0.45, 0.36);
uniform vec3 path_tint = vec3(1.0);
uniform vec3 water_tint = vec3(1.0);

varying vec2 at;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec4 look(vec2 p) {
	return texture(data, (p + grow) / (rect_size + 2.0 * grow));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 tile = origin + at / tile_px;
	vec2 fixed_at = tile * tile_px; // units, fixed to the land
	// a hand drew it: no edge is quite straight
	vec2 shake = vec2(noise(fixed_at * 0.35 + 900.0), noise(fixed_at * 0.35 + 1700.0)) - 0.5;
	vec4 d = look(at + shake * min(tile_px * 0.7, 1.6));
	// round corners instead of the tiles' steps, for what grew by itself
	vec2 p = at + shake * min(tile_px * 1.5, 5.0);
	vec4 soft = look(p) * 0.2;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854 + 0.2;
		vec4 n = look(p + vec2(cos(a), sin(a)) * tile_px * (i % 2 == 0 ? 0.55 : 1.0));
		soft += n * 0.1;
	}
	vec4 near = d;
	float woods = d.g;
	float r = max(tile_px * 1.9, 2.0);
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472 + 0.4;
		vec4 n = look(at + vec2(cos(a), sin(a)) * r);
		woods += n.g * step(0.5, 1.0 - min(n.r, n.b));
		near += n;
	}
	woods = smoothstep(0.03, 0.2, woods / 7.0);
	near /= 7.0;

	vec3 skin = texture(parchment, fixed_at / 128.0).rgb;
	float wash = noise(fixed_at * 0.045 + 40.0) * 0.6 + noise(fixed_at * 0.13) * 0.4;
	vec3 c = skin * floor_tint * (0.86 + 0.28 * wash);
	vec3 trees = texture(forest, fixed_at / 170.0).rgb * wood_tint;
	c = mix(c, trees * 1.3, woods * engraved);
	float crown = smoothstep(0.42, 0.8, d.g) * crowns;
	c = mix(c, c * 0.42 + trees * 0.12, crown * 0.75);
	// bare earth, with a thin line of ink along it
	float open_ = soft.r * (1.0 - smoothstep(0.3, 0.6, soft.b)); // (built: red and blue)
	float earth = smoothstep(0.40, 0.54, open_ + (wash - 0.5) * 0.2);
	float line = smoothstep(0.27, 0.42, open_ + (wash - 0.5) * 0.2) * (1.0 - earth);
	c *= 1.0 - 0.32 * line;
	c = mix(c, skin * path_tint * (0.88 + 0.2 * wash), earth * 0.94 * (1.0 - crown * 0.75));
	// water: its bank in ink, paler close to it
	float deep = soft.b - min(soft.r, soft.b);
	float wet = smoothstep(0.45, 0.52, deep);
	float bank = smoothstep(0.30, 0.46, deep) * (1.0 - wet);
	c = mix(c, vec3(0.10, 0.075, 0.05), bank * 0.8);
	vec3 w = texture(water, fixed_at / 110.0).rgb * water_tint;
	c = mix(c, w * mix(1.35, 0.82, smoothstep(0.45, 0.95, near.b)), wet);
	// what was built: roofs brown-red, walls and palisades in ink, doors pale
	float built = smoothstep(0.5, 0.66, min(d.r, d.b));
	float edge = smoothstep(0.16, 0.5, min(d.r, d.b)) * (1.0 - built);
	c *= 1.0 - 0.6 * edge;
	vec3 roof = skin * vec3(0.56, 0.37, 0.26) * (0.86 + 0.2 * smoothstep(0.3, 0.7, fract(fixed_at.y / 3.0 + shake.x * 0.5))) * (0.8 + 0.4 * wash);
	vec3 house = mix(roof, vec3(0.115, 0.075, 0.05), smoothstep(0.26, 0.42, d.g));
	house = mix(house, skin * vec3(1.05, 0.9, 0.62), smoothstep(0.56, 0.68, d.g));
	house = mix(house, skin * vec3(0.44, 0.31, 0.2), smoothstep(0.8, 0.9, d.g));
	c = mix(c, house, built);
	// what he hasn't seen: old leather, the parchment's edge scorched
	float known = soft.a + (noise(fixed_at * 0.22 + 300.0) - 0.5) * 0.55 * (1.0 - abs(soft.a * 2.0 - 1.0));
	float seen = smoothstep(0.40, 0.56, known);
	c *= mix(0.32, 1.0, smoothstep(0.45, 1.0, known));
	vec3 hide = texture(leather, fixed_at / 128.0).rgb * 0.85;
	c = mix(hide, c, seen);

	float shade;
	float alpha = 1.0;
	if (circle > 0.5) {
		float q = length(at / rect_size - 0.5) * 2.0;
		shade = mix(0.36, 1.06, smoothstep(1.0, 0.7, q));
		alpha = smoothstep(1.0, 0.985, q);
	} else {
		vec2 q = min(at, rect_size - at);
		shade = mix(0.4, 1.0, smoothstep(0.0, 34.0, q.x) * smoothstep(0.0, 34.0, q.y));
	}
	COLOR = vec4(c * shade, alpha);
}
