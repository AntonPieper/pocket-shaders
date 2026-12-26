// Chance, for the kicks of the water.

/// Three numbers from 0 to 1, new for each bead and step (PCG, Jarzynski and
/// Olano, 2020).
vec3 dice(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v += v.yzx * v.zxy;
	v ^= v >> 16u;
	v += v.yzx * v.zxy;
	return vec3(v >> 8u) / 16777216.0;
}
