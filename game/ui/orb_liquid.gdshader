shader_type canvas_item;
// What is in an orb of the action bar (Hotbar): blood or brew, turning slowly behind glass, up to `fill`, with a surface that sways.

uniform sampler2D liquid : filter_linear_mipmap;
uniform sampler2D glass : filter_linear_mipmap;
uniform float fill = 1.0;
uniform float clock = 0.0; // s
uniform float stir = 0.0; // 0..1: how much it has just been shaken
uniform vec4 foam : source_color = vec4(1.0, 0.5, 0.4, 1.0);
uniform vec4 body : source_color = vec4(0.4, 0.05, 0.05, 1.0);
uniform float pulse = 0.0; // nearly empty: it throbs

void fragment() {
	vec2 o = (UV - 0.5) * 2.0;
	float r = length(o);
	float ball = sqrt(max(1.0 - r * r, 0.0));
	// two layers of the picture turn against each other, bent as on a ball
	vec2 q = o * mix(1.0, 0.78, ball);
	float t = clock * 0.16;
	vec2 bend = vec2(sin(q.y * 4.0 + clock * 0.7), cos(q.x * 4.0 - clock * 0.6)) * (0.035 + 0.05 * stir);
	mat2 one = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t)));
	mat2 two = mat2(vec2(cos(-t * 0.6 + 2.0), sin(-t * 0.6 + 2.0)), vec2(-sin(-t * 0.6 + 2.0), cos(-t * 0.6 + 2.0)));
	vec3 a = texture(liquid, 0.5 + 0.44 * (one * (q + bend))).rgb;
	vec3 b = texture(liquid, 0.5 + 0.40 * (two * (q - bend))).rgb;
	vec3 c = a * 0.55 + b * 0.45;
	c = c / (1.0 + 0.9 * c) * 1.35; // thick, no glowing veins
	c = mix(c, body.rgb, 0.38);
	c *= 0.38 + 0.95 * ball;
	c *= 1.0 + pulse * 0.6;
	float sway = (sin(o.x * 3.2 + clock * 1.7) + 0.6 * sin(o.x * 5.1 - clock * 2.3)) * (0.012 + 0.05 * stir);
	float level = 1.0 - 2.0 * fill + (fill < 0.995 ? sway : -0.1);
	float in_ = smoothstep(level - 0.025, level + 0.025, o.y);
	float line = exp(-pow((o.y - level - 0.02) / 0.03, 2.0)) * step(fill, 0.995) * step(0.005, fill);
	vec3 dark = vec3(0.035, 0.03, 0.03) * (0.6 + 0.8 * ball);
	vec3 rgb = mix(dark, c, in_) + foam.rgb * line * 0.75;
	rgb += texture(glass, UV).a * vec3(1.0, 0.98, 0.94) * 0.55;
	COLOR = vec4(rgb, smoothstep(1.0, 0.96, r));
}
