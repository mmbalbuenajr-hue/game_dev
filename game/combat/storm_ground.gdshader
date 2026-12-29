shader_type canvas_item;
// The electric field on the ground (StormSlam): slabs of earth that have heaved, lit from where the shield struck, and the
// lightning in the cracks between them. Lays shade and light over whatever the ground is.
render_mode unshaded, blend_premul_alpha;

uniform sampler2D relief : filter_linear; // red, green: lean; blue: how deep
uniform float grown = 1.0; // how far the cracks have run, 0..1
uniform float glow = 0.0; // the lightning in them
uniform float flash = 0.0; // a bolt's light on the slabs
uniform float broken = 0.0; // how much the broken ground is seen
uniform float ring = 0.0;
uniform float time = 0.0;

const vec3 AZURE = vec3(0.33, 0.28, 0.95);
const vec3 SKY = vec3(0.63, 0.59, 1.0);
const vec3 PALE = vec3(0.97, 0.95, 1.0);

void fragment() {
	vec3 l = texture(TEXTURE, UV).rgb;
	vec3 r = texture(relief, UV).rgb;
	vec2 to = (UV - 0.5) * vec2(184.0, 116.0) / vec2(80.0, 48.0);
	float d = length(to);
	float there = smoothstep(grown * 1.12, grown * 1.12 - 0.16, d);
	// it runs outward in slow waves, never a flicker
	float wave = 0.62 + 0.24 * sin(d * 9.0 - time * 5.2 + sin(atan(to.y, to.x) * 3.0) * 1.4) + 0.14 * sin(d * 23.0 - time * 9.0 + to.x * 6.0);
	float near = 1.15 - 0.45 * d;
	float core = l.r * glow * wave * near * there;
	vec3 light = (core < 0.5 ? mix(AZURE, SKY, core * 2.0) : mix(SKY, PALE, core * 2.0 - 1.0)) * clamp(core * 1.7, 0.0, 1.0);
	light += AZURE * l.g * glow * (0.55 + 0.45 * wave) * near * there * 0.8;
	float edge = l.b * ring * (0.8 + 0.2 * sin(time * 3.0 + atan(to.y, to.x) * 4.0));
	light += mix(AZURE, SKY, clamp(edge, 0.0, 1.0)) * edge;
	// the slabs: light falls on what leans toward the middle, shade behind
	vec2 lean = (r.rg - 0.5) * 2.0;
	float turned = dot(lean, d > 0.02 ? -to / d : vec2(0.0));
	float lamp = (glow * 0.32 + flash) * exp(-d * 1.5);
	light += vec3(0.48, 0.44, 0.86) * max(turned, 0.0) * lamp * there;
	float day = dot(lean, vec2(-0.55, -0.83)); // and the sky's, from the upper left
	float shade = clamp(max(-day, 0.0) * 0.55 + r.b * 0.8, 0.0, 0.88) * broken * there;
	light += vec3(0.16, 0.14, 0.11) * max(day, 0.0) * broken * there * 0.55;
	COLOR = vec4(light, shade);
}
