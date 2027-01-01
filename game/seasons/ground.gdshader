shader_type canvas_item;
// The forest floor through the year (docs/seasons.md "The ground"). The Ground layer's tiles only say where there is grass and where
// bare earth, corner by corner; what is seen is worked out pixel by pixel in the world, so no edge is ever repeated: the line between
// the two wanders, tufts stand out over it, the grass has bare patches and the earth has green ones, stones lie along the paths.
// When a season turns, the new ground spreads over the old in ragged patches (`turn` 0..1). On it: flowers (spring, a few in summer),
// fallen leaves (autumn), glints and soft drifts in the snow (winter).

uniform sampler2D look_a : filter_nearest, repeat_disable; // tools/make_ground_art.py: turf | bare earth | moss | old leaves, 128 px each
uniform sampler2D look_b : filter_nearest, repeat_disable;
uniform sampler2D noise : filter_linear, repeat_enable; // R blobs, G how an edge wanders, B tufts, A tone
uniform int decor_a = 0; // 0 nothing, 1 spring, 2 summer, 3 autumn, 4 winter, 5 The Long Dusk
uniform int decor_b = 0;
uniform float turn = 1.0;
uniform sampler2D lair_floor : filter_nearest, repeat_disable; // the grounds of the giants' lands (Lairland), 128 px each
uniform sampler2D lair_map : filter_linear, repeat_disable; // Lairland.MAP: which land, how much of it, in what clumps
uniform vec4 land = vec4(0.0, 0.0, 1.0, 1.0); // where that map lies, px
uniform vec4 wither[7]; // what each land does to the green
uniform float stride = 18.0; // px a tile takes up in TEXTURE (16 and its padding)

varying vec2 world;

// The tileset's 4x4 tiles: which corners are grass (1 top left, 2 top right, 4 bottom left, 8 bottom right).
const int CORNERS[16] = int[16](11, 5, 2, 3, 6, 1, 0, 8, 13, 12, 4, 10, 15, 7, 9, 14);

// What lies in drifts on each land's ground: which of the forest's own (0 turf, 128 earth, 256 moss, 384 old leaves), and its color there.
const vec4 SECOND[7] = vec4[7](vec4(384.0, 0.78, 0.72, 0.72), vec4(384.0, 0.74, 0.56, 0.72), vec4(256.0, 0.72, 0.72, 0.62), vec4(256.0, 0.92, 1.0, 0.72), vec4(128.0, 0.50, 0.56, 0.58), vec4(128.0, 0.46, 0.44, 0.46), vec4(256.0, 0.66, 0.78, 1.05));

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 43.7);
}

float blobs(vec2 p) {
	return texture(noise, p / 64.0).r;
}

// How green it is at a pixel: over 0.5 grass, under it earth. `at`: 0..1 in the tile.
float green(int bits, vec2 at, vec2 px) {
	vec4 c = vec4(float(bits & 1), float((bits >> 1) & 1), float((bits >> 2) & 1), float((bits >> 3) & 1));
	float f = mix(mix(c.x, c.y, at.x), mix(c.z, c.w, at.x), at.y);
	float wander = texture(noise, (px + 0.5) / 256.0).g - 0.5;
	float drift = texture(noise, (px.yx + vec2(91.5, 17.5)) / 590.0).g - 0.5;
	return 0.5 + (f - 0.5) * 0.92 + wander * 0.52 + drift * 0.52;
}

vec3 decorate(vec3 c, int kind, vec2 px, float grass) {
	if (kind == 1 || kind == 2) { // little flowers, gathered in drifts
		vec2 cell = floor(px / 6.0);
		float h = hash(cell + 7.0);
		float gather = blobs(px / 70.0 + 11.0);
		float share = (kind == 1 ? 0.24 : 0.08) * smoothstep(0.42, 0.75, gather);
		if (grass > 0.5 && h < share) {
			vec2 at = floor(vec2(hash(cell + 3.0), hash(cell + 5.0)) * 3.0) + 1.0;
			vec2 d = abs(px - cell * 6.0 - at);
			float k = hash(floor(px / 40.0) + 19.0);
			vec3 petal = k < 0.35 ? vec3(0.90, 0.88, 0.84) : (k < 0.65 ? vec3(0.86, 0.62, 0.72) : (k < 0.85 ? vec3(0.87, 0.75, 0.38) : vec3(0.58, 0.56, 0.80)));
			if (kind == 2) {
				petal = k < 0.5 ? vec3(0.90, 0.78, 0.36) : vec3(0.88, 0.86, 0.80);
			}
			if (d.x + d.y < 0.5) {
				return petal;
			}
			if (d.y == 0.0 && d.x == 1.0 && h < share * 0.4) { // (some have two)
				return petal * 0.82;
			}
		}
	} else if (kind == 3) { // leaves lying about, thick under the trees
		vec2 cell = floor(px / 4.0);
		float h = hash(cell + 13.0);
		float gather = blobs(px / 48.0 + 5.0);
		if (h < 0.04 + 0.34 * smoothstep(0.35, 0.8, gather)) {
			vec2 at = floor(vec2(hash(cell + 2.0), hash(cell + 4.0)) * 3.0);
			vec2 d = px - cell * 4.0 - at;
			float k = hash(cell + 23.0);
			vec3 leaf = k < 0.3 ? vec3(0.62, 0.27, 0.13) : (k < 0.6 ? vec3(0.72, 0.42, 0.16) : (k < 0.85 ? vec3(0.77, 0.58, 0.24) : vec3(0.48, 0.17, 0.13)));
			if (d.y == 0.0 && (d.x == 0.0 || d.x == 1.0)) {
				return leaf;
			}
			if (d == vec2(1.0, 1.0)) {
				return leaf * 0.72;
			}
		}
	} else if (kind == 4) {
		float drift = blobs(px / vec2(34.0, 16.0)) * 0.7 + blobs(px / vec2(13.0, 7.0) + 9.0) * 0.3;
		c *= 0.95 + 0.09 * floor(drift * 4.0) / 3.0;
		if (hash(px + 0.5) > 0.9975) {
			c = mix(c, vec3(1.0), 0.7);
		}
	}
	if (kind == 5) { // a few cold lights in the moss, pale threads through the ground
		vec2 cell = floor(px / 9.0);
		float h = hash(cell + 31.0);
		if (grass > 0.5 && h < 0.10 * smoothstep(0.4, 0.8, blobs(px / 60.0 + 3.0))) {
			vec2 at = floor(vec2(hash(cell + 3.0), hash(cell + 5.0)) * 6.0) + 1.0;
			vec2 d = abs(px - cell * 9.0 - at);
			float beat = 0.55 + 0.45 * sin(TIME * (0.6 + h * 6.0) + h * 90.0);
			vec3 cold = hash(cell + 9.0) < 0.6 ? vec3(0.60, 0.42, 0.92) : vec3(0.42, 0.80, 0.78);
			if (d.x + d.y < 0.5) {
				return mix(c, cold, 0.4 + 0.6 * beat);
			}
			if (d.x + d.y < 1.5) {
				return mix(c, cold, 0.35 * beat);
			}
		}
		float vein = abs(blobs(px / vec2(19.0, 13.0) + 40.0) - 0.5);
		if (vein < 0.012) {
			c = mix(c, vec3(0.36, 0.26, 0.50), 0.55);
		}
	}
	return c;
}

// A flat stone sunk in the ground, one at most in each 8 px of a tile: along the edges of paths, in some stretches of them.
vec4 stone(int bits, vec2 px, vec2 local) {
	vec2 part = floor(local / 8.0);
	vec2 cell = floor(px / 8.0);
	float h = hash(cell + 51.0);
	if (h > 0.30 || texture(noise, px / 900.0 + 0.37).g < 0.50) {
		return vec4(0.0);
	}
	vec2 mid = part * 8.0 + 3.5 + vec2(hash(cell + 3.0), hash(cell + 8.0));
	float g = green(bits, (mid + 0.5) / 16.0, cell * 8.0 + mid - part * 8.0);
	if (g > 0.53 || g < 0.33) {
		return vec4(0.0);
	}
	vec2 size = vec2(1.9 + 1.9 * hash(cell + 14.0), 1.4 + 1.3 * hash(cell + 29.0));
	vec2 d = (local - mid) / size;
	d.x += d.y * (hash(cell + 77.0) - 0.5) * 0.7;
	float r = dot(d, d);
	if (r > 1.0) {
		vec2 e = (local - vec2(0.0, 1.0) - mid) / size; // its shadow
		return dot(e, e) < 1.0 ? vec4(0.0, 0.0, 0.0, 0.45) : vec4(0.0);
	}
	float lit = -d.x * 0.35 - d.y * 0.75;
	float tone = lit > 0.35 ? 1.22 : (lit > -0.3 ? 1.0 : 0.76);
	return vec4(mix(vec3(0.33, 0.33, 0.32), vec3(0.42, 0.40, 0.36), hash(cell + 40.0)) * tone, 1.0);
}

vec3 ground(sampler2D look, int kind, vec2 px, float g, vec4 rock) {
	bool grass = g > 0.5;
	vec2 at = mod(px, 128.0) + 0.5;
	// moss in the damp hollows of the grass, old leaves lying where the wind left them
	float fray = (blobs(px / 9.0 + 2.0) - 0.5) * 0.10 + (hash(px + 3.0) - 0.5) * 0.05;
	float damp = texture(noise, px / 700.0 + 0.61).g + fray;
	float swept = texture(noise, (px.yx + 40.0) / 620.0 + 0.23).g + fray;
	float layer = grass ? 0.0 : 128.0;
	bool cushion = grass && g > 0.60 && kind != 4 && damp > 0.80;
	bool leaves = swept > (kind == 3 ? 0.58 : (kind == 5 ? 0.72 : 0.82)) && (grass || g > 0.22);
	if (cushion) {
		layer = 256.0;
	}
	if (leaves) {
		layer = 384.0;
	}
	vec3 c = texture(look, (at + vec2(layer, 0.0)) / vec2(512.0, 128.0)).rgb;
	float tone = texture(noise, px / 1100.0).a;
	tone = floor((tone + (hash(px) - 0.5) * 0.09) * 5.0) / 4.0 - 0.5; // in steps, ragged where they meet
	if (grass) {
		c *= 1.0 + tone * (leaves ? vec3(0.16) : kind == 4 ? vec3(0.10, 0.08, 0.05) : vec3(0.42, 0.24, 0.10)); // lusher here, drier there
		if (g < 0.545) {
			c *= 0.80; // the edge of the turf
		}
	} else {
		c *= 1.0 + tone * 0.22;
		if (g > 0.455) {
			c *= 0.82; // in its shadow
		} else if (g < 0.16) {
			c *= 1.07; // trodden
		}
	}
	c = mix(c, kind == 4 ? rock.rgb * vec3(1.15, 1.30, 1.55) + 0.06 : (kind == 5 ? rock.rgb * vec3(0.72, 0.66, 0.85) : rock.rgb), rock.a);
	return rock.a > 0.0 ? c : decorate(c, kind, px, grass ? 1.0 : 0.0);
}

// Round a giant's lair the ground turns into his (Lairland): first the green goes pale, then patches of his ground come through, more and more, and grow
// together. The patches are the clumps in which the trees turn; their edges fray out grain by grain.
vec3 lairland(vec3 c, vec2 px, float g, vec4 rock) {
	vec2 at = (px + 0.5 - land.xy) / land.zw;
	if (at.x <= 0.0 || at.y <= 0.0 || at.x >= 1.0 || at.y >= 1.0) {
		return c;
	}
	ivec2 size = textureSize(lair_map, 0);
	float deep = texture(lair_map, at).a; // the old forest: dark mossy turf, old leaves drifted together, damp black earth
	if (deep > 0.02 && !(decor_b == 4 && turn > 0.5) && rock.a <= 0.0) {
		float low = blobs(px / 52.0 + 31.0) * 0.55 + blobs(px / 17.0 + 9.0) * 0.30 + hash(px + 2.0) * 0.15;
		if (low < deep * 0.42) {
			vec3 litter = texture(look_b, (mod(px, 128.0) + 0.5 + vec2(384.0, 0.0)) / vec2(512.0, 128.0)).rgb;
			c = mix(c, litter * vec3(0.86, 0.80, 0.78), 0.9);
		} else if (g > 0.5) {
			c *= mix(vec3(1.0), vec3(0.74, 0.84, 0.80), floor(clamp(deep * 1.15 + (low - 0.5) * 0.5, 0.0, 1.0) * 5.0 + hash(px + 6.0) * 0.8) / 5.0);
		} else {
			c *= mix(vec3(1.0), vec3(0.80, 0.78, 0.82), deep);
		}
	}
	int who = int(texelFetch(lair_map, ivec2(at * vec2(size)), 0).r * 255.0 + 0.5) / 30 - 1;
	if (who < 0) {
		return c;
	}
	vec2 how = texture(lair_map, at).gb;
	float s = how.x;
	bool snowy = decor_b == 4 && turn > 0.5;
	if (g > 0.5 && !snowy) { // the grass sickens first, unevenly
		float ill = clamp(s * 1.7 - 0.35 * blobs(px / 33.0 + 4.0), 0.0, 1.0);
		c *= mix(vec3(1.0), wither[who].rgb, floor(ill * 5.0 + hash(px + 1.0) * 0.9) / 5.0);
	}
	float n = how.y * 0.62 + blobs(px / 40.0 + 21.0) * 0.20 + blobs(px / 13.0 + 7.0) * 0.12;
	float lies = s * 1.25 - 0.1 - n;
	if (rock.a > 0.0 || lies < hash(px + 11.0) * 0.16 * (1.0 - smoothstep(0.7, 0.95, s))) {
		return c;
	}
	vec3 his = texture(lair_floor, (mod(px, 128.0) + 0.5 + vec2(128.0 * float(who), 0.0)) / vec2(896.0, 128.0)).rgb;
	his *= 1.0 + (texture(noise, px / 1100.0).a - 0.5) * 0.34 + (blobs(px / 90.0 + 50.0) - 0.5) * 0.16; // never one even floor
	// another ground of the forest comes through in drifts: needles and moss, wet black earth, old leaves
	float drift = blobs(px / 61.0 + 70.0) * 0.52 + blobs(px / 21.0 + 13.0) * 0.33 + hash(px + 17.0) * 0.15;
	if (drift > 0.585) {
		vec3 other = texture(look_b, (mod(px, 128.0) + 0.5 + vec2(SECOND[who].x, 0.0)) / vec2(512.0, 128.0)).rgb * SECOND[who].yzw;
		his = mix(his, other, drift > 0.63 ? 0.82 : 0.5);
	} else if (drift < 0.36) {
		his *= 0.84;
	}
	if (g < 0.5) { // the trodden earth keeps some of its own color
		his = mix(his, c, 0.22);
	}
	return mix(c, his, snowy ? 0.38 : 0.92);
}

void fragment() {
	vec2 px = floor(world);
	vec2 local = px - floor(px / 16.0) * 16.0;
	ivec2 cell = ivec2(floor(UV / TEXTURE_PIXEL_SIZE / stride));
	int bits = CORNERS[clamp(cell.y * 4 + cell.x, 0, 15)];
	float g = green(bits, (local + 0.5) / 16.0, px);
	float near = 1.0 - smoothstep(0.12, 0.30, abs(g - 0.5));
	if (near > 0.0) {
		g += (texelFetch(noise, ivec2(mod(px, 256.0)), 0).b - 0.40) * 0.34 * near;
	} // blades standing out over the edge
	vec4 rock = bits == 0 || bits == 15 ? vec4(0.0) : stone(bits, px, local); // (only where the two meet)
	bool turned = true;
	if (turn < 1.0) {
		float n = blobs(px / 46.0) * 0.6 + blobs(px / 17.0 + 3.0) * 0.28 + hash(px) * 0.12;
		turned = n * 0.98 + 0.01 < turn;
	}
	COLOR = vec4(lairland(turned ? ground(look_b, decor_b, px, g, rock) : ground(look_a, decor_a, px, g, rock), px, g, rock), 1.0);
}
