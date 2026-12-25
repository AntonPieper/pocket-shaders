#version 300 es
precision highp float;
precision highp int;

/// The light on everything in the room, half as large as the screen.
///
/// Each pixel asks two questions a frame. What comes straight from the
/// lamp? And what does the room throw back from one random direction?
/// The second needs no long way from wall to wall: how much light falls
/// on the thing met there is what this picture held a frame ago. So light
/// goes one wall further with every frame, as often as it likes.
///
/// It is the light on a thing, not the thing's colour: that is smooth, and
/// the tiles of the floor stay sharp, because main.frag paints them last.

#pragma se pass scale=0.5
#pragma se input "eye.frag"
uniform sampler2D eye;
#pragma se input "eye.frag" frame=previous
uniform sampler2D eyeBefore;
#pragma se input self frame=previous output=lit
uniform sampler2D litBefore;
#pragma se input self frame=previous output=place
uniform sampler2D placeBefore;

#include "room.glsl"

uniform vec2 resolution; // size of this picture in pixels
uniform int frame; // frames drawn since load

#pragma se output format=rgba16f
layout(location = 0) out vec4 lit; // and how many frames are in it
#pragma se output format=rgba16f
layout(location = 1) out vec4 place; // the normal, and the thing's number

const float LONGEST = 32.0; // frames the light is the mean of; with more, 16 bits round it darker
const float MOVING = 6.0; // the same while the lamp moves
const vec3 UNSEEN = vec3(0.027, 0.019, 0.014); // on what the picture did not show falls about this much, beside the lamp's

// The light the last picture held for a surface; false if it did not
// show it. A wall, a side of the block and a ball bulge nowhere inwards:
// the same thing with the same normal at that pixel is the same place.
bool remembered(Seen seen, vec3 eyeThen, out vec3 light) {
	vec3 way = eyeThen - seen.at;
	ivec2 pixel = ivec2(floor(pixelOf(seen.at, resolution, eyeThen)));
	light = vec3(0.0);
	if (dot(way, seen.normal) <= 0.0 || dot(way, eyeAxes(eyeThen)[2]) <= 0.0) return false; // it faces away, or lies behind
	if (any(lessThan(pixel, ivec2(0))) || any(greaterThanEqual(pixel, ivec2(resolution)))) return false;
	vec4 other = texelFetch(placeBefore, pixel, 0);
	light = texelFetch(litBefore, pixel, 0).rgb;
	return other.w == mod(seen.thing, 8.0) && dot(other.xyz, seen.normal) > 0.9;
}

void main() {
	seed = uint(gl_FragCoord.x) + 4099u * uint(gl_FragCoord.y) + 16785407u * uint(frame);
	vec3 from = texelFetch(eye, ivec2(0, 0), 0).xyz;
	vec4 lamp = texelFetch(eye, ivec2(1, 0), 0);
	vec3 ray = rayAt(gl_FragCoord.xy, resolution, from);
	Seen seen = look(from, ray, lamp.xyz, 5);
	place = vec4(seen.normal, seen.thing);

	// Where was this point in the last frame? What the mirror shows lies
	// behind it, as far as the whole way was long. Of the four pixels
	// around, only those that showed the same thing have a say.
	vec3 eyeThen = texelFetch(eyeBefore, ivec2(0, 0), 0).xyz;
	vec2 was = pixelOf(from + seen.far * ray, resolution, eyeThen) - 0.5;
	vec4 history = vec4(0.0);
	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		ivec2 corner = ivec2(i & 1, i >> 1), pixel = ivec2(floor(was)) + corner;
		if (any(lessThan(pixel, ivec2(0))) || any(greaterThanEqual(pixel, ivec2(resolution)))) continue;
		vec4 other = texelFetch(placeBefore, pixel, 0);
		if (other.w != seen.thing || dot(other.xyz, seen.normal) < 0.9) continue;
		vec2 near = mix(1.0 - fract(was), fract(was), vec2(corner));
		history += near.x * near.y * texelFetch(litBefore, pixel, 0);
		sum += near.x * near.y;
	}
	history /= max(sum, 1e-3);
	float count = min(history.a, lamp.w > 1e-3 ? MOVING : LONGEST - 1.0) + 1.0;

	vec3 light = straight(seen, lamp.xyz);
	// One turn: for the light they throw back, the mirror and the glass ball
	// count as walls.
	Seen next = look(seen.at + 1e-3 * seen.normal, normalize(seen.normal + onBall()), lamp.xyz, 1);
	if (mod(next.thing, 8.0) != LAMP) { // the lamp is counted above
		vec3 there;
		if (frame == 0 || !remembered(next, eyeThen, there)) there = straight(next, lamp.xyz) + UNSEEN;
		light += next.paint * there;
	}
	lit = vec4(mix(history.rgb, light, 1.0 / count), count);
}
