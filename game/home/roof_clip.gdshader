shader_type canvas_item;
// Particles (rain, splashes, falling leaves) that stay out of houses: `roof` has one texel per map tile,
// 1 where a roof is (Home). `frames` > 1 plays the picture as a strip over the particle's life.

uniform sampler2D roof : filter_nearest, hint_default_black;
uniform vec2 map_size = vec2(4864.0, 3232.0); // px
uniform vec2 map_from = vec2(0.0);
uniform vec4 view = vec4(0.0, 0.0, 640.0, 360.0); // the world rect on screen
uniform float frames = 1.0;

void vertex() {
	if (frames > 1.0) {
		VERTEX.x /= frames;
		UV.x = (UV.x + min(floor(INSTANCE_CUSTOM.z * frames), frames - 1.0)) / frames;
	}
}

void fragment() {
	vec2 world = view.xy + SCREEN_UV * view.zw;
	COLOR.a *= 1.0 - step(0.5, texture(roof, (world - map_from) / map_size).r);
}
