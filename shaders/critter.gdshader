shader_type spatial;
// Critters (tools/blender/build_critters.py): one mesh, no skeleton. UV.x is the
// part a vertex belongs to, UV.y how far it follows that part, UV2.x how far it
// follows the knee. Facing +Z. Parts: 0 body, 1 head, 2 and 3 front legs (left,
// right), 4 and 5 hind legs, 6 tail, 7 and 8 wings.

uniform vec3 pivots[9];
uniform vec3 front_knee;
uniform vec3 hind_knee;
uniform float swing = 0.6;        // radians a leg swings each way
uniform float knee_bend = 0.8;
uniform float bob = 0.0;          // metres the body rises at a walk
uniform float hop_height = 0.0;   // and in a bound
uniform float hops = 0.0;         // 1: never walks, always hops
uniform float sway = 0.0;         // metres the spine snakes from side to side
uniform float sideways = 0.0;     // 1: the legs step out to the sides (crab)

// phase (radians), stride (0 standing to 1), bound (0 walk to 1 bounding), head pitch (radians)
instance uniform vec4 motion = vec4(0.0);
// head turn, tail swing, wing beat (radians), spare
instance uniform vec4 pose = vec4(0.0);
instance uniform vec3 tint : source_color = vec3(1.0);

varying float shine;

void turn(inout vec3 p, inout vec3 n, vec3 pivot, vec3 axis, float a) {
	float c = cos(a);
	float s = sin(a);
	vec3 q = p - pivot;
	p = pivot + q * c + cross(axis, q) * s + axis * dot(axis, q) * (1.0 - c);
	n = n * c + cross(axis, n) * s + axis * dot(axis, n) * (1.0 - c);
}

void vertex() {
	int part = int(UV.x + 0.5);
	float follow = UV.y;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	float ph = motion.x;
	float stride = motion.y;
	float bound = max(motion.z, hops);
	if (part == 1) {
		turn(p, n, pivots[1], vec3(1.0, 0.0, 0.0), motion.w * follow);
		turn(p, n, pivots[1], vec3(0.0, 1.0, 0.0), pose.x * follow);
	} else if (part >= 2 && part <= 5) {
		bool hind = part >= 4;
		bool right = part == 3 || part == 5;
		// Diagonal pairs at a walk; the front pair, then the hind pair, in a bound.
		float walk_ph = ph + ((right != hind) ? 3.14159 : 0.0);
		float bound_ph = ph + (hind ? 2.5 : (right ? 0.35 : 0.0));
		float a = mix(sin(walk_ph), sin(bound_ph) * 1.25, bound) * swing * stride;
		float lift = max(0.0, mix(cos(walk_ph), cos(bound_ph), bound)) * knee_bend * stride;
		if (sideways > 0.5) {
			float side = right ? -1.0 : 1.0;
			turn(p, n, pivots[part], vec3(0.0, 0.0, 1.0), (sin(walk_ph) * 0.6 + max(0.0, cos(walk_ph)) * side) * swing * stride * follow);
		} else {
			// Knees fold the foot back in front, forward behind.
			vec3 knee = hind ? hind_knee : front_knee;
			turn(p, n, knee, vec3(1.0, 0.0, 0.0), (hind ? -lift : lift) * UV2.x);
			turn(p, n, pivots[part], vec3(1.0, 0.0, 0.0), -a * follow);
		}
	} else if (part == 6) {
		turn(p, n, pivots[6], vec3(0.0, 1.0, 0.0), pose.y * follow);
	} else if (part >= 7) {
		// The outer wing trails the inner one.
		float side = part == 7 ? 1.0 : -1.0;
		turn(p, n, pivots[part], vec3(0.0, 0.0, 1.0), sin(ph - follow * 0.9) * pose.z * side * (0.55 + 0.45 * follow));
	}
	p.x += sin(p.z * 22.0 + ph) * sway * stride * clamp(0.35 + abs(p.z) * 5.0, 0.0, 1.0);
	float up = mix(abs(sin(ph)) * bob, max(0.0, sin(ph - 0.6)) * hop_height, bound) * stride;
	turn(p, n, vec3(0.0, pivots[2].y, 0.0), vec3(1.0, 0.0, 0.0), -cos(ph - 0.6) * 0.16 * bound * stride * step(0.001, hop_height));
	p.y += up;
	VERTEX = p;
	NORMAL = normalize(n);
	shine = 1.0 - COLOR.a;
}

void fragment() {
	ALBEDO = COLOR.rgb * 0.78 * mix(tint, vec3(1.0), shine);
	ROUGHNESS = mix(0.88, 0.18, shine);
	SPECULAR = mix(0.25, 0.6, shine);
}
