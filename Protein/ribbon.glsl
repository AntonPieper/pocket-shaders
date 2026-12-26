// The smooth ribbon through the beads, cut into short pieces. Used by
// `order.frag`, which sorts the pieces, and `ribbon.vert`, which draws them.
const int PIECES = 5; // from one bead to the next
const int ALL = (BEADS - 1) * PIECES;

vec3 bead(int i) { return texelFetch(chain, ivec2(clamp(i, 0, BEADS - 1), 0), 0).xyz; }

/// The curve between bead `i` and the next, t from 0 to 1 (a uniform cubic
/// B-spline: it cuts corners, so a pleated strand becomes a smooth band).
vec3 curve(int i, float t) {
	vec3 a = bead(i - 1), b = bead(i), c = bead(i + 1), d = bead(i + 2);
	float s = 1.0 - t;
	return (s * s * s * a + (3.0 * t * t * t - 6.0 * t * t + 4.0) * b + (3.0 * s * s * s - 6.0 * s * s + 4.0) * c + t * t * t * d) / 6.0;
}
