shader_type canvas_item;
render_mode unshaded, blend_disabled;
// GoblinStage's second look at them: what was put together four times as fine is brought down to the world's px, whole or nothing, a little crisper
// than it averages out to, with a dark outline. Heads are in the world's px already (flat cells): they stay as they are. (As rig_stage.gdshader for people.)
uniform vec4 ink : source_color = vec4(0.07, 0.06, 0.07, 1.0);
uniform float crisp = 0.75;
uniform float cell_size = 4.0; // px of the fine picture to one of the world

vec4 cell(sampler2D pic, vec2 one, vec2 middle, out float flat_) {
	vec4 sum = vec4(0.0);
	vec3 low = vec3(9.0);
	vec3 high = vec3(-9.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec4 c = texture(pic, middle + vec2(float(x), float(y)) * one * 0.325 * cell_size);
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
	vec2 middle = (floor(UV / one / cell_size) + 0.5) * cell_size * one;
	// most of the sheet is empty: eight looks tell (4 cover this px, 4 the ones beside it)
	float any = texture(TEXTURE, middle + vec2(-1.0, -1.0) * one).a + texture(TEXTURE, middle + vec2(1.0, -1.0) * one).a
		+ texture(TEXTURE, middle + vec2(-1.0, 1.0) * one).a + texture(TEXTURE, middle + vec2(1.0, 1.0) * one).a
		+ texture(TEXTURE, middle + vec2(-cell_size, 0.0) * one).a + texture(TEXTURE, middle + vec2(cell_size, 0.0) * one).a
		+ texture(TEXTURE, middle + vec2(0.0, -cell_size) * one).a + texture(TEXTURE, middle + vec2(0.0, cell_size) * one).a;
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
					vec4 n = cell(TEXTURE, one, middle + vec2(float(x), float(y)) * cell_size * one, f);
					soft += vec4(n.rgb, 1.0) * n.a * ((x == 0 || y == 0) ? 0.66 : 0.44);
					if (x == 0 || y == 0) {
						near = max(near, n.a);
					}
				}
			}
		}
		if (c.a > 0.5) {
			COLOR = vec4(clamp(c.rgb + (c.rgb - soft.rgb / max(soft.a, 0.01)) * crisp * (1.0 - flat_), 0.0, 1.0), 1.0);
		} else if (near > 0.5) {
			COLOR = ink;
		} else {
			COLOR = vec4(0.0);
		}
	}
}
