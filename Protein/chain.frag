#version 300 es
precision highp float;
precision highp int;

/// The chain moves: a pixel a bead, 64 small steps a frame.
///
/// Nobody tells a bead where to go. It feels only the others: those that are
/// its neighbours in the finished protein draw it (a "Gō model", after
/// Nobuhiro Gō, 1975; the form follows Clementi, Nymeyer and Onuchic, 2000),
/// all the rest push it softly away when they come too near. Heat shakes everything.
/// Out of that the barrel builds itself, each time by another way.
#pragma se pass size=228x1 steps=64
#pragma se input self frame=previous output=place
uniform highp sampler2D places;
#pragma se input self frame=previous output=speed
uniform highp sampler2D speeds;
#pragma se input "home.frag"
uniform highp sampler2D home;
#pragma se input "hold.frag"
uniform highp sampler2D hold;
#pragma se input "eye.frag"
uniform highp sampler2D eyes;

uniform int frame; // counts the steps
uniform float startRandom; // another number at each start

#pragma se control "Warmth" min=0.1 max=3
const float WARMTH = 0.4;

const int BEADS = 228;
const float STEP = 0.08; // how far the clock goes in one step
const float DRAG = 0.05; // how fast the water around takes speed away
const float NEAR = 8.0; // neighbours at home are nearer than this, in ångström
const float WELL = 2.0; // how wide a neighbour's pull is
const float REACH = 0.5; // how strongly it still pulls from far away
const float REACH_HELD = 0.07; // the same while two fingers hold it: so it can be torn

#pragma se output format=rgba32f
layout(location = 0) out vec4 place; // xyz, and the share of neighbours not found
#pragma se output format=rgba32f
layout(location = 1) out vec4 speed;

vec3 at(int i) { return texelFetch(places, ivec2(i, 0), 0).xyz; }
vec3 homeOf(int i) { return texelFetch(home, ivec2(i, 0), 0).xyz; }

#include "winding.glsl"
#include "dice.glsl"

void main() {
	int i = int(gl_FragCoord.x);
	if (frame == 0) { // it begins as it is at home
		place = vec4(homeOf(i), 0.0);
		speed = vec4(0.0);
		return;
	}
	vec3 here = at(i), mine = homeOf(i), middle = vec3(0.0), force = vec3(0.0);
	float neighbours = 0.0, missing = 0.0;

	// One finger takes the protein along; only a second one makes it soft.
	bool isTorn = texelFetch(hold, ivec2(1, 0), 0).x >= 0.0;
	float reach = isTorn ? REACH_HELD : REACH;

	for (int j = 0; j < BEADS; ++j) {
		vec3 there = at(j);
		middle += there / float(BEADS);
		if (j == i) continue;
		vec3 way = there - here;
		float r = max(length(way), 0.01), rest = distance(mine, homeOf(j)), pull = 0.0;
		int apart = abs(i - j);
		if (apart == 1) pull = 60.0 * (r - 3.8); // the chain itself
		else if (apart == 2) pull = 15.0 * (r - rest); // how it bends
		else if (apart > 3 && rest < NEAR) {
			float far = r - rest;
			pull = far < 0.0 ? 10.5 * far
				: far / (WELL * WELL) * exp(-0.5 * far * far / (WELL * WELL)) + reach * far / (far + 4.0);
			neighbours += 1.0;
			if (r > 1.25 * rest) missing += 1.0;
		} else if (r < 5.0) pull = 0.5 * (r - 5.0); // two should not be at one place, but may slip through
		force += pull / r * way;
	}
	// Four beads in a row make the helix turn the right way. Four that are 16
	// apart make the barrel close the right way round: without them half of all
	// chains ended as a barrel seen in a mirror, and never got out again.
	for (int me = 0; me < 4; ++me) {
		force += 12.0 * unwind(i - me, 1, me, 54.9);
		force += 4.0 * unwind(i - 16 * me, 16, me, 8070.0);
	}
	force -= 0.002 * middle; // stay in the picture

	for (int f = 0; f < 10; ++f) {
		vec4 held = texelFetch(hold, ivec2(f, 0), 0);
		if (int(held.x) != i) continue;
		vec3 to = held.yzw - here;
		force += to * min(3.0, 30.0 / max(length(to), 0.01));
	}

	// A chain that hurries home gets stuck on the way. So who misses more than
	// a fifth of its neighbours shakes more, in slow waves, and tries again.
	float astray = neighbours > 0.0 ? missing / neighbours : 0.0;
	float wave = 0.5 - 0.5 * cos(6.2831853 * float(frame % 4000) / 4000.0);
	float warmth = WARMTH + texelFetch(eyes, ivec2(0), 0).w + 12.0 * max(astray - 0.2, 0.0) * wave * wave;

	// One step of Langevin's equation: the forces, the drag of the water and
	// its kicks, which together hold just this warmth.
	float keep = exp(-DRAG * STEP);
	uvec3 seed = uvec3(i, frame, floatBitsToUint(startRandom));
	vec3 kick = 2.0 * (dice(seed) + dice(seed + 7919u) + dice(seed + 104729u) - 1.5);
	vec3 v = (texelFetch(speeds, ivec2(i, 0), 0).xyz + STEP * force) * keep + sqrt(warmth * (1.0 - keep * keep)) * kick;
	speed = vec4(v, 0.0);
	place = vec4(here + STEP * v, astray);
}
