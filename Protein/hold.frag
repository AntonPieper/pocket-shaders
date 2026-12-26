#version 300 es
precision highp float;
precision highp int;

/// Which bead each finger holds. A column a finger: below, x is the bead or -1
/// and yzw where the finger is in the protein's world; above, where it was on
/// the screen.
///
/// A finger takes the nearest bead as it comes down, and keeps it until it
/// lifts. The app may give the fingers in another order in the next picture
/// (when one lifts, those behind it move up), so each is known again by where
/// it was, not by its number.
#pragma se pass size=10x2
#pragma se input self frame=previous
uniform highp sampler2D before;
#pragma se input "chain.frag" frame=previous output=place
uniform highp sampler2D chain;
#pragma se input "eye.frag"
uniform highp sampler2D eyes;
#pragma se input "shape.frag"
uniform highp sampler2D shape;
#include "view.glsl"

uniform int pointerCount; // fingers on the screen
uniform vec3 pointers[10]; // where they are, in pixels of this pass
uniform vec2 resolution;
uniform int frame; // number of the frame, from 0
#pragma se output format=rgba32f
out vec4 held;

const float SAME = 0.2; // as far as a finger goes in one picture, in screens

void main() {
	int f = int(gl_FragCoord.x);
	bool above = gl_FragCoord.y > 1.0;
	held = above ? vec4(0.0) : vec4(-1.0, 0.0, 0.0, 0.0);
	if (f >= pointerCount) return;
	vec2 place = pointers[f].xy / resolution; // as shares of the screen
	if (above) {
		held.xy = place;
		return;
	}
	// The bead of the finger that was here a picture ago.
	float nearest = SAME;
	for (int i = 0; i < 10 && frame > 0; ++i) {
		float bead = texelFetch(before, ivec2(i, 0), 0).x;
		float d = distance(place, texelFetch(before, ivec2(i, 1), 0).xy);
		if (bead >= 0.0 && d < nearest) nearest = d, held.x = bead;
	}
	vec4 eye = texelFetch(eyes, ivec2(0), 0);
	vec2 at = (2.0 * place - 1.0) * texelFetch(shape, ivec2(0), 0).xy;
	if (held.x < 0.0) {
		float best = 1e9;
		for (int i = 0; i < BEADS; ++i) {
			vec3 v = seen(texelFetch(chain, ivec2(i, 0), 0).xyz, eye);
			float d = distance(v.xy, at) - 0.1 * v.z; // the front one rather
			if (d < best) best = d, held.x = float(i);
		}
	}
	// Where the finger is in the protein's world, as deep as its bead.
	vec3 v = seen(texelFetch(chain, ivec2(int(held.x), 0), 0).xyz, eye);
	held.yzw = unseen(vec3(at, v.z), eye);
}
