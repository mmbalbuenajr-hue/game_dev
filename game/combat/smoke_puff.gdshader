shader_type canvas_item;
// A billow of dust or smoke as a solid (SmokePuffs): lit by the day from above and by a lamp beside it; it thins out in holes.
render_mode blend_mix;

instance uniform vec4 lamp = vec4(0.0); // x, y: from where; z: how strong
instance uniform float turn = 0.0;
instance uniform vec4 own = vec4(1.0); // its colour; w: how much is left of it

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 n = (t.rg - 0.5) * 1.5;
	n = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * n;
	float up = sqrt(max(1.0 - dot(n, n), 0.0));
	float day = 0.62 + 0.42 * dot(normalize(vec3(-0.4, -0.75, 0.55)), vec3(n, up));
	float lit = max(dot(normalize(vec3(lamp.xy, 0.35)), vec3(n, up)), 0.0) * lamp.z;
	float hole = smoothstep(0.72 - own.a * 0.8, 1.15 - own.a * 0.7, t.b * 0.5 + t.a * 0.5); // it tears before it is gone
	COLOR = vec4(own.rgb * day + vec3(0.30, 0.46, 0.85) * lit, t.a * hole * own.a);
}
