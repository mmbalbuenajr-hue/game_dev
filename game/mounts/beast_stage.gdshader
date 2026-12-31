shader_type canvas_item;
render_mode unshaded, blend_disabled;
// A beast (BeastRig) brought down to the world's px, whole or nothing, a little crisper than it averages out to, with a dark outline; as goblin_stage.gdshader.
// The right half of the picture is what stands before the rider: there a line is drawn only where the whole beast has its edge too, not where it was cut.
uniform vec4 ink : source_color = vec4(0.07, 0.06, 0.07, 1.0);
uniform float crisp = 0.75;
uniform float half_wide = 384.0; // px of the fine picture
const float CELL = 4.0;

vec4 cell(sampler2D pic, vec2 one, vec2 middle) {
	vec4 sum = vec4(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sum += texture(pic, middle + vec2(float(x), float(y)) * one * 1.3);
		}
	}
	sum /= 9.0;
	return vec4(sum.rgb / max(sum.a, 0.01), sum.a);
}

void fragment() {
	vec2 one = TEXTURE_PIXEL_SIZE;
	vec2 middle = (floor(UV / one / CELL) + 0.5) * CELL * one;
	vec4 c = cell(TEXTURE, one, middle);
	vec4 soft = vec4(c.rgb, 1.0) * c.a;
	float near = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			if (x != 0 || y != 0) {
				vec4 n = cell(TEXTURE, one, middle + vec2(float(x), float(y)) * CELL * one);
				soft += vec4(n.rgb, 1.0) * n.a * ((x == 0 || y == 0) ? 0.66 : 0.44);
				if (x == 0 || y == 0) {
					near = max(near, n.a);
				}
			}
		}
	}
	if (c.a > 0.5) {
		COLOR = vec4(clamp(c.rgb + (c.rgb - soft.rgb / max(soft.a, 0.01)) * crisp, 0.0, 1.0), 1.0);
	} else if (near > 0.5 && (middle.x / one.x < half_wide || texture(TEXTURE, middle - vec2(half_wide, 0.0) * one).a < 0.5)) {
		COLOR = ink;
	} else {
		COLOR = vec4(0.0);
	}
}
