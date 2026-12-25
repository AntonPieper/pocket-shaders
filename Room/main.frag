#version 300 es
precision highp float;
precision highp int;

/// A room lit by one lamp, and by what its walls throw back.
///
/// The red wall tints what stands beside it. Tilt to look around, drag the
/// lamp.
///
/// 1. `eye.frag`: where the eye and the lamp are, now and a frame ago
/// 2. `light.frag`: the light on everything, from the lamp and the walls
/// 3. `smooth.frag`: takes the specks out, never across an edge
/// 4. this file: paints the things, at full size, and puts the light on
///
/// `room.glsl` says what is in the room. Change first: its things.

#pragma se input "eye.frag"
uniform sampler2D eye;
#pragma se input "smooth.frag"
uniform sampler2D lit;
#pragma se input "light.frag" output=place
uniform sampler2D place;

#include "room.glsl"

uniform vec2 resolution; // size of the screen in pixels
out vec4 fragColor;

void main() {
	vec3 from = texelFetch(eye, ivec2(0, 0), 0).xyz, lamp = texelFetch(eye, ivec2(1, 0), 0).xyz;
	Seen seen = look(from, rayAt(gl_FragCoord.xy, resolution, from), lamp, 5);

	// The light is half as large. Of the four pixels around, those on the
	// same thing count; the tiny number keeps the mean of all if none is.
	ivec2 size = textureSize(lit, 0);
	vec2 at = gl_FragCoord.xy / resolution * vec2(size) - 0.5;
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		ivec2 corner = ivec2(i & 1, i >> 1), pixel = clamp(ivec2(floor(at)) + corner, ivec2(0), size - 1);
		vec4 other = texelFetch(place, pixel, 0);
		vec2 near = mix(1.0 - fract(at), fract(at), vec2(corner));
		float same = other.w == seen.thing ? pow(max(dot(other.xyz, seen.normal), 0.0), 16.0) : 0.0;
		sum += near.x * near.y * (same + 1e-4) * vec4(texelFetch(lit, pixel, 0).rgb, 1.0);
	}
	vec3 color = seen.paint;
	if (mod(seen.thing, 8.0) != LAMP) color *= sum.rgb / sum.a;

	color *= 9.0;
	color = color / (1.0 + color); // bright parts roll off softly
	color = pow(color, vec3(1.0 / 2.2)); // light to the screen's scale
	seed = uint(gl_FragCoord.x) + 4099u * uint(gl_FragCoord.y);
	fragColor = vec4(color + (random() - 0.5) / 255.0, 1.0); // against banding
}
