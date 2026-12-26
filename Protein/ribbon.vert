#version 300 es
precision highp float;

/// The ribbon: 1135 short tubes with an oval cut, eight flat sides each.
#pragma se draw triangles vertices=48 copies=1135 blend=mix
#pragma se input "chain.frag" output=place
uniform highp sampler2D chain;
#pragma se input "eye.frag"
uniform highp sampler2D eyes;
#pragma se input "order.frag"
uniform highp sampler2D order;
#include "view.glsl"
#include "ribbon.glsl"

uniform vec2 resolution;
out vec3 place; // in the protein's world
out vec3 normal;
out float astray; // 0 where the bead has found its neighbours, 1 where not

void main() {
	vec4 eye = texelFetch(eyes, ivec2(0), 0);
	int n = int(texelFetch(order, ivec2(gl_InstanceID, 0), 0).r + 0.5);
	int i = n / PIECES, corner = gl_VertexID % 6, side = gl_VertexID / 6;
	bool end = corner == 1 || corner == 2 || corner == 4, next = corner == 2 || corner == 4 || corner == 5;
	float t = (float(n % PIECES) + (end ? 1.0 : 0.0)) / float(PIECES);

	// The way it runs, and across it: the broad side of the ribbon lies as the
	// chain bends. Its sign flips from bead to bead in a strand; an oval looks
	// the same both ways, so only the two of one piece must agree.
	vec3 run = normalize(curve(i, t + 0.05) - curve(i, t - 0.05));
	vec3 a = normalize(cross(bead(i) - bead(i - 1), bead(i + 1) - bead(i)) + 1e-4);
	vec3 b = normalize(cross(bead(i + 1) - bead(i), bead(i + 2) - bead(i + 1)) + 1e-4);
	vec3 across = mix(a, dot(a, b) < 0.0 ? -b : b, t);
	across = normalize(across - dot(across, run) * run);
	vec3 up = cross(run, across);

	// Helices and strands are broad; loops, and all that is torn, are a string.
	float lostA = texelFetch(chain, ivec2(i, 0), 0).w, lostB = texelFetch(chain, ivec2(min(i + 1, BEADS - 1), 0), 0).w;
	astray = mix(lostA, lostB, t);
	float third = distance(bead(i - 1), bead(i + 2));
	float firm = max(smoothstep(6.4, 5.6, third), smoothstep(8.8, 9.8, third)) * smoothstep(0.7, 0.2, astray);
	vec2 cut = mix(vec2(0.55), vec2(1.9, 0.42), firm);

	float angle = 6.2831853 * float(side + (next ? 1 : 0)) / 8.0;
	place = curve(i, t) + across * cut.x * cos(angle) + up * cut.y * sin(angle);
	normal = across * cos(angle) / cut.x + up * sin(angle) / cut.y;

	vec3 v = seen(place, eye);
	gl_Position = vec4(v.xy * min(resolution.x, resolution.y) / resolution, 0.0, 1.0);
}
