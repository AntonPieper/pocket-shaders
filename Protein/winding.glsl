// What tells a protein from its mirror image. Used by `chain.frag`, which
// says where a bead is (`at`, `homeOf`, `BEADS`).

/// Which way four beads are wound, each `apart` beads after the last: the
/// volume that their three steps span.
float winding(vec3 a, vec3 b, vec3 c, vec3 d) { return dot(cross(b - a, c - b), d - c); }

/// The push on bead `me` (0 to 3) of the four from `first` on, which brings
/// their winding to what it is at home; `volume` is what such four span.
///
/// Distances alone cannot tell a protein from its mirror image; this can.
vec3 unwind(int first, int apart, int me, float volume) {
	int a = first, b = a + apart, c = b + apart, d = c + apart;
	if (a < 0 || d >= BEADS) return vec3(0.0);
	vec3 A = at(a), B = at(b), C = at(c), D = at(d);
	float wrong = (winding(A, B, C, D) - winding(homeOf(a), homeOf(b), homeOf(c), homeOf(d))) / volume;
	vec3 u = B - A, v = C - B, w = D - C;
	vec3 vw = cross(v, w), wu = cross(w, u), uv = cross(u, v);
	vec3 way = me == 0 ? vw : me == 1 ? wu - vw : me == 2 ? uv - wu : -uv;
	return clamp(wrong, -1.0, 1.0) * way / volume;
}
