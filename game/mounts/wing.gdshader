shader_type canvas_item;
render_mode unshaded;
// One painted wing of the griffin (GriffinRig), bent in space: UV.x runs from the shoulder to the tips, UV.y from the front edge back. Arm and hand turn at the
// wrist, the tips bend after them, and what we look at, its back or its belly side, is worked out from how it lies. Axes as in BeastRig: x to the beast's
// right, y forward, z up; px of the world.
uniform vec3 root;
uniform vec2 way;
uniform float side = 1.0; // 1 its right wing, -1 its left
uniform float arm = 0.0; // rad over the level
uniform float hand = 0.0; // rad the hand is over the arm
uniform float back = 0.0; // rad the arm is swept back
uniform float fold = 0.0; // rad the hand more than the arm
uniform float pitch = 0.0; // rad: front edge down
uniform float bend = 0.0; // px the tips are bent up
uniform float span = 46.0;
uniform float chord = 16.0;
uniform float fine = 4.0;
const float WRIST = 0.46;
const float DEEP = 0.4;
const float BROAD = 0.72; // as DEEP, for what lies behind its front edge: seen from before or behind it would be a mere line
const float HIGH = 0.88;
varying flat float lit;
varying flat float under;

void frame_of(float up, float sweep, out vec3 along, out vec3 across) {
	vec3 a = vec3(cos(up), 0.0, sin(up));
	vec3 n = vec3(-sin(up), 0.0, cos(up));
	vec3 b = vec3(0.0, -1.0, 0.0);
	along = a * cos(sweep) + b * sin(sweep);
	across = b * cos(sweep) - a * sin(sweep);
	across = across * cos(pitch) + n * sin(pitch);
}

vec3 at(vec2 p) {
	vec3 a1; vec3 b1; vec3 a2; vec3 b2;
	frame_of(arm, back, a1, b1);
	frame_of(arm + hand, back + fold, a2, b2);
	float s = p.x - WRIST;
	float soft = 0.07;
	float h = s < -soft ? 0.0 : (s > soft ? s : (s + soft) * (s + soft) / (4.0 * soft)); // how far out on the hand, rounded at the wrist
	vec3 q = a1 * (p.x - h) * span + a2 * h * span;
	float k = smoothstep(WRIST - 0.12, WRIST + 0.2, p.x);
	q += normalize(mix(b1, b2, k)) * p.y * chord;
	float t = max(p.x - 0.3, 0.0) / 0.7;
	q.z += bend * t * t * (1.0 + 0.5 * p.y);
	q.z -= (1.0 - 4.0 * (p.y - 0.35) * (p.y - 0.35)) * -0.9 * (1.0 - p.x); // a little hollow, like a real one
	return vec3(q.x * side, q.y, q.z) + root;
}

vec2 seen(vec3 p) {
	return vec2(p.y * way.x - p.x * way.y, DEEP * p.x * way.x + root.y * DEEP * way.y + (p.y - root.y) * mix(DEEP, BROAD, abs(way.y)) * way.y - HIGH * p.z) * fine;
}

void vertex() {
	vec3 p = at(UV);
	vec2 o = seen(p);
	vec3 du = at(UV + vec2(0.02, 0.0)) - p;
	vec3 dv = at(UV + vec2(0.0, 0.06)) - p;
	vec3 n = normalize(cross(dv, du)) * side; // out of its back
	if (n.z < 0.0 && abs(arm) < 1.2 && fold < 1.0) {
		n = n.z < -0.02 ? -n : n;
	}
	vec3 eye = vec3(way.x * 0.91, way.y * 0.91, 0.41); // where we look from
	under = dot(n, eye) < 0.0 ? 1.0 : 0.0;
	lit = 0.92 + 0.30 * (under > 0.5 ? -n.z * 0.4 : n.z) - 0.10 * n.y * way.x;
	// seen edge-on it stays as thick as a wing is, it never breaks up into a line
	vec2 along = normalize(seen(at(vec2(UV.x + 0.03, 0.2))) - seen(at(vec2(UV.x - 0.03, 0.2))) + vec2(0.001, 0.0));
	vec2 over = vec2(-along.y, along.x);
	float thick = dot(seen(at(vec2(UV.x, 1.0))) - seen(at(vec2(UV.x, 0.0))), over);
	float least = (4.6 - 2.0 * UV.x) * fine;
	if (abs(thick) < least) {
		o += over * UV.y * ((thick < 0.0 ? -least : least) - thick);
	}
	VERTEX = o;
}

void fragment() {
	vec4 c = texture(TEXTURE, vec2(UV.x, UV.y * 0.5 + 0.5 * under));
	COLOR = vec4(c.rgb * lit, c.a);
}
