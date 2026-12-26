// How the chain is seen: `eye.frag` holds the angle and how far away we are.
const int BEADS = 228;
const int CORE = 64; // the bead whose group of atoms gives the light

/// From the protein's world to the picture: x, y are 1 at the short side's
/// edge, z grows towards you.
vec3 seen(vec3 p, vec4 eye) {
	float c = cos(eye.x), s = sin(eye.x);
	return vec3(c * p.x + s * p.z, p.y, c * p.z - s * p.x) / eye.y;
}

vec3 unseen(vec3 v, vec4 eye) {
	float c = cos(eye.x), s = sin(eye.x);
	v *= eye.y;
	return vec3(c * v.x - s * v.z, v.y, s * v.x + c * v.z);
}
