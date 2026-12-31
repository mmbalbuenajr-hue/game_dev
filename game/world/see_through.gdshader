shader_type canvas_item;
// A monster behind the leaves (SeeThrough): the rim of its picture in one color, the rest of it faintly.
uniform vec4 tint = vec4(1.0, 0.4, 0.2, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float around = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a), min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	bool on = c.a > 0.5;
	bool rim = on && around < 0.5;
	COLOR = rim ? vec4(tint.rgb, 0.85 * tint.a) : vec4(mix(c.rgb, tint.rgb, 0.18), on ? 0.38 * tint.a : 0.0);
}
