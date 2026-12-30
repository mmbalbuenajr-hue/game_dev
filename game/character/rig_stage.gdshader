shader_type canvas_item;
render_mode unshaded, blend_disabled;
// CharacterRig's second look at him: what was put together six times as fine is brought down to the world's px, whole or nothing, a little
// crisper than it averages out to, with the dark outline everybody has. The heads are drawn in whole px already (flat cells):
// they stay as they are. Two halves, body above and head below: where the head's outline falls on the body it is only a shadow.
uniform vec4 ink_body : source_color = vec4(0.07, 0.06, 0.09, 1.0);
uniform vec4 ink_head : source_color = vec4(0.07, 0.06, 0.09, 1.0);
uniform vec4 glow = vec4(1.0, 1.0, 1.0, 0.0); // his outline shimmers in this color (CharacterRig.outline)
uniform float crisp_body = 0.9;
uniform float crisp_head = 0.9;
const float CELL = 6.0;

// one px of the world: its color, and how much of it is covered; `flat_` 1: all of one color
vec4 cell(sampler2D pic, vec2 one, vec2 middle, out float flat_) {
	vec4 sum = vec4(0.0);
	vec3 low = vec3(9.0);
	vec3 high = vec3(-9.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec4 c = texture(pic, middle + vec2(float(x), float(y)) * one * 2.0);
			sum += c;
			low = min(low, c.rgb);
			high = max(high, c.rgb);
		}
	}
	vec3 wide = high - low;
	flat_ = 1.0 - step(0.012, max(wide.r, max(wide.g, wide.b)));
	sum /= 9.0;
	return vec4(sum.rgb / max(sum.a, 0.01), sum.a);
}

void fragment() {
	vec2 one = TEXTURE_PIXEL_SIZE;
	vec2 middle = (floor(UV / one / CELL) + 0.5) * CELL * one;
	bool head = UV.y > 0.5;
	// most of the picture is empty: eight looks tell (4 cover this px, 4 the ones beside it)
	float any = texture(TEXTURE, middle + vec2(-1.5, -1.5) * one).a + texture(TEXTURE, middle + vec2(1.5, -1.5) * one).a
		+ texture(TEXTURE, middle + vec2(-1.5, 1.5) * one).a + texture(TEXTURE, middle + vec2(1.5, 1.5) * one).a
		+ texture(TEXTURE, middle + vec2(-CELL, 0.0) * one).a + texture(TEXTURE, middle + vec2(CELL, 0.0) * one).a
		+ texture(TEXTURE, middle + vec2(0.0, -CELL) * one).a + texture(TEXTURE, middle + vec2(0.0, CELL) * one).a;
	if (any < 0.01) {
		COLOR = vec4(0.0);
	} else {
		float flat_;
		vec4 c = cell(TEXTURE, one, middle, flat_);
		vec4 soft = vec4(c.rgb, 1.0) * c.a;
		float near = 0.0;
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				if (x != 0 || y != 0) {
					float f;
					vec4 n = cell(TEXTURE, one, middle + vec2(float(x), float(y)) * CELL * one, f);
					float far = (x == 0 || y == 0) ? 0.66 : 0.44;
					soft += vec4(n.rgb, 1.0) * n.a * far;
					if (x == 0 || y == 0) {
						near = max(near, n.a);
					}
				}
			}
		}
		if (c.a > 0.5) {
			float crisp = (head ? crisp_head : crisp_body) * (1.0 - flat_);
			COLOR = vec4(clamp(c.rgb + (c.rgb - soft.rgb / max(soft.a, 0.01)) * crisp, 0.0, 1.0), 1.0);
		} else if (near > 0.5) {
			vec4 ink = head ? ink_head : ink_body;
			if (head) {
				float f;
				vec4 under = cell(TEXTURE, one, middle - vec2(0.0, 0.5), f);
				if (under.a > 0.5) {
					ink = vec4(under.rgb * 0.42 + ink.rgb * 0.35, 1.0);
				}
			}
			COLOR = vec4(mix(ink.rgb, glow.rgb, glow.a), 1.0);
		} else {
			COLOR = vec4(0.0);
		}
	}
}
