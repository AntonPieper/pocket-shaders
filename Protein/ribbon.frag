#version 300 es
precision highp float;
precision highp int;

/// The ribbon, lit by the lamp in its own heart.
#pragma se pass scale=1
#pragma se input "chain.frag" output=place
uniform highp sampler2D chain;
#pragma se input "eye.frag"
uniform highp sampler2D eyes;
#include "view.glsl"

in vec3 place;
in vec3 normal;
in float astray;
#pragma se output format=rgba16f
out vec4 light; // and in alpha how much it covers

const vec3 GREEN = vec3(0.12, 1.0, 0.30);

void main() {
	if (!gl_FrontFacing) discard; // the far side of the tube
	vec4 eye = texelFetch(eyes, ivec2(0), 0);
	vec3 n = normalize(normal), v = seen(n, vec4(eye.x, 1.0, 0.0, 0.0));
	vec3 body = mix(vec3(0.10, 0.42, 0.26), vec3(0.85, 0.45, 0.22), smoothstep(0.2, 0.9, astray));

	// The lamp: the group of atoms at the core, brighter the nearer.
	vec3 to = texelFetch(chain, ivec2(CORE, 0), 0).xyz - place;
	float near = 1.0 / (1.0 + 0.012 * dot(to, to));
	float faces = 0.45 + 0.55 * dot(n, normalize(to + 0.001)); // it shines through a little
	vec3 lamp = 5.0 * eye.z * GREEN * near * max(faces, 0.12);

	// And a cool light from above the shoulder, so that the dark chain shows.
	float key = max(dot(v, normalize(vec3(-0.4, 0.7, 0.6))), 0.0);
	float rim = pow(1.0 - max(v.z, 0.0), 3.0);
	float depth = clamp(0.62 + 0.55 * seen(place, eye).z, 0.12, 1.0); // farther is darker
	vec3 c = body * (0.10 + 0.75 * key) * depth + body * lamp + 0.25 * rim * depth * vec3(0.35, 0.6, 0.8);
	c += pow(max(dot(v, normalize(vec3(-0.25, 0.45, 0.86))), 0.0), 60.0) * 0.5 * depth;
	light = vec4(c, 1.0);
}
