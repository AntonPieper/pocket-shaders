#version 300 es
precision highp float;
precision highp int;

// What light meets, a pixel for a cell: the light a cell gives, and how
// much it swallows. light.frag looks into the smaller pictures of both too:
// from afar, many cells are one.
#pragma se target size=180x400 fps=60

#pragma se input "glow.frag" frame=previous output=lamps
uniform sampler2D before;
#pragma se input "matter.frag"
uniform sampler2D matter;
#pragma se input "table.frag"
uniform sampler2D table;

#include "cell.glsl"
#include "materials.glsl"
#include "table.glsl"
#include "look.glsl"
#include "rays.glsl"

layout(location = 0) out vec4 lamps;
layout(location = 1) out vec4 walls;

void main() {
	ivec2 at = ivec2(gl_FragCoord.xy);
	Cell c = unpack(texelFetch(matter, at, 0));
	vec4 look = about(c.id, LOOK), body = about(c.id, BODY);
	vec3 dim = dims(c.id, look, body);
	// Flames leap from cell to cell: their light follows a little later. A
	// whole step at least, else it never goes out.
	vec3 now = min(shine(c, look, body) * dim * POWER / GLARE, 1.0) * 255.0;
	vec3 old = texelFetch(before, at, 0).rgb * 255.0;
	vec3 way = now - old;
	lamps = vec4((old + sign(way) * min(abs(way), max(floor(0.3 * abs(way)), 1.0))) / 255.0, 1.0);
	walls = vec4(dim, 1.0);
}
