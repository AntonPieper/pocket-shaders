// Game state as pixels: a small pass whose pixels are the variables.
// Only the state pass writes the slots, one vec4 each, from the slots of
// the frame before; every pass may read them.
//
//   // state.frag
//   #pragma se pass size=16x1
//   #pragma se output format=rgba16f
//   #pragma se input self frame=previous
//   uniform sampler2D last;
//   #pragma se input "main.frag" frame=previous   // only for its size
//   uniform sampler2D screen;
//   (include "../lib/state.glsl" with the usual include line)
//   const int SCORE = 1;                       // a name for a slot
//   void main() {
//     int slot = stSlot();
//     vec4 v = stLoad(last, slot);
//     if (stFresh(last)) v = vec4(0.0);          // after any reset
//     if (slot == ST_SYSTEM) v = stSystem(last, screen, timeDelta);
//     if (slot == SCORE) v.x += 1.0;
//     fragColor = v;
//   }
//   // anywhere else, with an input of "state.frag":  stLoad(state, SCORE).x
//
// Slot 0 is the library's (ST_SYSTEM): the seconds since the last reset and
// the size of the screen in pixels. In rgba16f, whole numbers are exact to
// 2048 and a clock summed in a slot stops after about 64 s.
// Restart, a new build, a turn of the phone and a lost GL context empty
// every pass; stFresh() is then true for one frame.
//
// MIT licence. Needs #version 300 es.
// stRandom is "Hash without Sine", (c) 2014 David Hoskins, MIT licence.

#ifndef LIB_STATE_GLSL
#define LIB_STATE_GLSL

const int ST_SYSTEM = 0;
const float ST_MAGIC = 3.0; // in slot 0 once the state has run a frame; exact in every float format

// The slot this pixel of the state pass writes.
int stSlot() {
	return int(gl_FragCoord.x);
}

// A slot of a state picture: exact, never filtered.
vec4 stLoad(sampler2D state, int slot) {
	return texelFetch(state, ivec2(slot, 0), 0);
}

// True in the first frame after a reset: the last frame was empty.
bool stFresh(sampler2D last) {
	return stLoad(last, ST_SYSTEM).x != ST_MAGIC;
}

// The new slot 0: magic, seconds since the reset, screen width and height.
// `screen` is any input that has the size of the screen, read for its size
// alone (textureSize), so no pixel of it is fetched.
vec4 stSystem(sampler2D last, sampler2D screen, float dt) {
	vec4 s = stLoad(last, ST_SYSTEM);
	float t = stFresh(last) ? 0.0 : s.y + dt;
	return vec4(ST_MAGIC, t, vec2(textureSize(screen, 0)));
}

// The size of the screen as the state saw it in its last frame (slot 0).
vec2 stScreen(sampler2D state) {
	return stLoad(state, ST_SYSTEM).zw;
}

// Seconds since the last reset.
float stClock(sampler2D state) {
	return stLoad(state, ST_SYSTEM).y;
}

// A finger in pixels of the screen. A pass of another size gets `pointers`
// in its own pixels; `resolution` is that pass's size.
vec2 stFinger(vec3 pointer, vec2 resolution, vec2 screen) {
	return pointer.xy / resolution * screen;
}

// Edges of something held, from its value last frame and now:
// x: held now, y: began this frame, z: ended this frame, w: seconds held.
vec4 stEdge(vec4 last, bool down, float dt) {
	bool was = last.x > 0.5;
	return vec4(down ? 1.0 : 0.0,
		down && !was ? 1.0 : 0.0,
		!down && was ? 1.0 : 0.0,
		down ? (was ? last.w + dt : 0.0) : 0.0);
}

// A number in 0..1 that is the same for the same two numbers.
float stRandom(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

#endif
