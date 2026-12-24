#version 300 es
precision highp float;
precision highp int;

// The air: its pressure and its wind, a pixel for 4 x 4 cells. Where the
// pressure falls the wind blows, and where the wind piles up the pressure
// rises: that makes a bang a wave, which walls throw back. What is hot wants
// more room: in the open the air rises from it, a shut room comes under
// pressure and keeps it. At the rim of the world the air goes in and out.
#pragma se pass size=96x160 fps=60 steps=4

#pragma se input self frame=previous
uniform sampler2D air;
#pragma se input "matter.frag" frame=previous output=what
uniform sampler2D matter;
#pragma se input "table.frag"
uniform sampler2D table;
#pragma se input "controls.frag"
uniform sampler2D controls;

#include "air.glsl"
#include "cell.glsl"
#include "table.glsl"
#include "layout.glsl"
#include "controls.glsl"
#include "materials.glsl"

uniform int frame; // runs since the start

out vec4 pixel;

const float HEATS = 0.3; // pressure for each 293 kelvin more

// What the cells of a pixel do to its air.
struct Inside {
	bool wall; // a row or a column of solid cells shuts it, or half of them do
	float heat; // the pressure its heat gives when it is shut in
	float push; // and what is set free in it
};

Inside inside(ivec2 at) {
	Inside a = Inside(false, 0.0, 0.0);
	int solids = 0, count = 0; // a bit for each solid cell
	float gases = 0.0;
	for (int i = 0; i < 16; ++i) {
		Cell c = unpack(texelFetch(matter, at * 4 + ivec2(i & 3, i >> 2), 0));
		if (c.kind == SOLID) {
			solids |= 1 << i;
			++count;
		} else if (c.kind == GAS) {
			gases += 1.0;
			a.heat += float(c.heat) / 293.0 - 1.0;
		}
		float root = about(c.id, BREAK).w;
		a.push += root * root / 16.0;
	}
	a.wall = count > 7;
	for (int i = 0; i < 4; ++i) {
		a.wall = a.wall || (solids >> 4 * i & 15) == 15 || (solids >> i & 0x1111) == 0x1111;
	}
	a.heat = HEATS * a.heat / max(gases, 1.0);
	return a;
}

// The air beside a pixel. A wall gives back the pressure it gets; outside
// the world there is none.
vec3 beside(ivec2 at, vec3 here) {
	if (any(lessThan(at, ivec2(0))) || any(greaterThanEqual(at, textureSize(air, 0)))) {
		return vec3(here.xy, 0.0);
	}
	vec4 there = texelFetch(air, at, 0);
	return there == vec4(0.0) ? vec3(0.0, 0.0, here.z) : vec3(windOf(there), pressureOf(there));
}

void main() {
	ivec2 at = ivec2(gl_FragCoord.xy);
	Controls c = readControls();
	Inside a = inside(at);
	if (a.wall) {
		pixel = vec4(0.0);
		return;
	}
	vec4 old = texelFetch(air, at, 0);
	bool isNew = frame < 4 || c.command > ONE_STEP || old == vec4(0.0);
	vec3 here = isNew ? vec3(0.0) : vec3(windOf(old), pressureOf(old));
	if (c.paused && c.command != ONE_STEP) {
		pixel = packAir(here.xy, here.z);
		return;
	}
	vec3 l = beside(at + ivec2(-1, 0), here), r = beside(at + ivec2(1, 0), here);
	vec3 d = beside(at + ivec2(0, -1), here), u = beside(at + ivec2(0, 1), here);

	vec3 next = mix(here, 0.25 * (l + r + d + u), 0.5);
	next.xy -= 0.25 * vec2(r.z - l.z, u.z - d.z);
	next.z -= 0.25 * (r.x - l.x + u.y - d.y);
	next.xy = 0.99 * next.xy - 0.02 * a.heat * c.pull;
	if (c.material == BLOW && draws(c)) { // the bellows: away from the finger
		vec2 way = 4.0 * gl_FragCoord.xy - strokeOf().xy;
		next.xy += 0.5 * normalize(way + 0.01) * max(1.0 - length(way) / (2.0 * reachOf(c) + 8.0), 0.0);
	}
	if (frame % 4 == 0) { // once a frame
		next.z += 8.0 * a.push + (a.heat > next.z ? 0.06 : 0.002) * (a.heat - next.z);
	}
	pixel = packAir(next.xy, next.z);
}
