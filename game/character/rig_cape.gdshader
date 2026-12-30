shader_type canvas_item;
// A cape on CharacterRig's fine picture (six px to one of the world): moved smoothly, more toward the hem: it hangs behind where he goes (`pull`), a slow
// sway and folds running down it. No whole px here: rig_stage brings it down with the rest of him, so it moves with his back and never shakes.
// The Sovereign's is a thundercloud below (`storm`): its edge frays and closes, its lightning comes and goes, one patch after another.
uniform vec2 cell = vec2(240.0, 144.0);
uniform vec2 pull = vec2(0.0); // px of the world the hem is drawn aside and up
uniform float stir = 0.3; // how hard it flutters
uniform float time = 0.0; // its own: it runs faster when he does
uniform float charge = 0.25;
uniform float flash = 0.0;
uniform float top = 24.0; // px where it begins to swing
uniform float drop = 78.0; // and how far down it goes
uniform float soft = 1.0; // 0: it doesn't move at all
uniform float storm = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = UV * size;
	float from = floor(px.x / cell.x) * cell.x;
	vec2 p = vec2(px.x - from, px.y);
	vec2 q = p / 2.0; // (its noise is written for three px to one of the world)
	float t = time;
	float k = clamp((p.y - top) / drop, 0.0, 1.25);
	float hem = k * k;
	// one slow wave through the whole cloth, a smaller one across it; in the wind and at a run they are larger
	float wave = sin(t * 1.5 - k * 2.4) * (0.35 + 0.55 * stir) + sin(t * 2.6 - k * 3.6 + p.x * 0.022) * (0.2 + 0.5 * stir);
	float lift = sin(t * 1.9 - k * 1.8 + p.x * 0.018) * (0.15 + 0.45 * stir);
	p -= vec2(wave + pull.x, lift + pull.y) * hem * soft * 6.0;
	vec4 c = vec4(0.0);
	if (p.x >= 1.0 && p.x < cell.x - 1.0 && p.y >= 0.0 && p.y < cell.y) {
		c = texture(TEXTURE, (vec2(from, 0.0) + p) * TEXTURE_PIXEL_SIZE);
	}
	// folds: soft light and shade that wander down it
	c.rgb *= 1.0 + soft * hem * 0.13 * sin(p.x * 0.11 + t * 1.3 - k * 2.0 + pull.x * 0.4);
	float below = smoothstep(0.45, 0.8, k);
	c.a *= 1.0 - storm * step(0.74, cloud(q * 0.28 + vec2(t * 0.5, -t * 0.9))) * step(0.72, k);
	float lit = smoothstep(0.42, 0.80, min(c.r, c.g) * 0.6 + c.b * 0.4) * below * storm;
	float patch_on = smoothstep(0.58 - 0.22 * charge, 0.72, cloud(floor(q / 13.0) * 0.9 + vec2(floor(q.x / 13.0) * 3.0 + t * 1.1, 4.0)));
	patch_on = max(patch_on, flash);
	c.rgb = mix(c.rgb, mix(vec3(0.25, 0.20, 0.38), min(c.rgb * 1.35 + 0.08, vec3(1.0)), patch_on), lit);
	float violet = smoothstep(0.05, 0.2, c.b - c.g) * below * (1.0 - lit) * storm;
	c.rgb *= 1.0 + violet * (patch_on * 0.55 - 0.18);
	COLOR = c * COLOR.a;
}
