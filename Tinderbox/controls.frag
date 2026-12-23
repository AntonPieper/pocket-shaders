#version 300 es
precision highp float;
precision highp int;

// The memory of the toolbox: what is chosen and what the fingers do, a
// few pixels that this file hands on to itself from frame to frame.
#pragma se target size=13x1

#pragma se input "controls.frag" frame=previous
uniform sampler2D controls;
#pragma se input "matter.frag" frame=previous
uniform sampler2D matter;
#pragma se input "shape.frag"
uniform sampler2D shape; // a quarter the width and height of the screen

#include "controls.glsl"
#include "layout.glsl"
#include "cell.glsl"

uniform vec2 resolution; // size of this picture
uniform int frame;
uniform vec4 mouse; // x, y of the first finger; w > 0 in the frame it came down
uniform int pointerCount;
uniform vec3 pointers[10];
uniform vec3 gravity; // m/s^2 along the phone's axes, points up; 0 without the sensor

out vec4 pixel;

// The first of several parts that lie from `first` on, or -1.
int among(int part, int first, int count) {
	return part >= first && part < first + count ? part - first : -1;
}

void press(inout Controls c, int part) {
	bool wasOpen = c.menu;
	c.held = part;
	c.menu = wasOpen && part >= SHEET && !(part >= TAB && part < VIEWS);
	if (wasOpen && part == ROOM) {
		c.held = SHEET; // a touch beside the menu only closes it
	}
	int i;
	if ((i = among(part, TAB, 6)) >= 0) {
		c.tab = i;
	} else if ((i = among(part, SLOT, 6)) >= 0) {
		c.material = 1 + c.tab * 6 + i;
		c.tool = DRAWS;
	} else if ((i = among(part, VIEWS, 3)) >= 0) {
		c.view = i;
	} else if ((i = among(part, SPEEDS, 3)) >= 0) {
		c.speed = i;
	} else if ((i = among(part, PULLS, 2)) >= 0) {
		c.tilts = i > 0;
	} else if (part == ERASE) {
		c.tool = c.tool == ERASES ? DRAWS : ERASES;
	} else if (part == INSPECT) {
		c.tool = c.tool == INSPECTS ? DRAWS : INSPECTS;
	} else if (part == STEP) {
		c.paused = true;
		c.command = ONE_STEP;
	} else if (part == PAUSE) {
		c.paused = !c.paused;
	} else if (part == FOLD) {
		c.folded = !c.folded;
	} else if (part == MENU) {
		c.menu = !wasOpen;
	} else if (part == WIPE || part == AGAIN) {
		c.command = part == WIPE ? EMPTY : BEGIN;
		c.menu = false;
	}
}

// Which way the display is turned. That it is, the window's shape says;
// gravity only tells left from right, and what is unclear changes nothing.
// Without the sensor, as in a browser, a wide window is no turned phone.
int turnOf(vec2 pixels, int was) {
	if (pixels.x < PHONE * pixels.y) {
		return 0;
	}
	bool isClear = abs(gravity.x) > max(4.0, 1.4 * abs(gravity.y));
	return was == 0 || isClear ? int(sign(gravity.x)) : was;
}

// Is this place of the window on the toolbox?
bool onToolbox(Frame f, vec2 at, Controls c) {
	int part = spotAt(at, f.window, c.menu, c.folded).part;
	return part != ROOM;
}

// Where finger k is in the window: 0..1.
vec2 fingerAt(int k) {
	return k < pointerCount ? pointers[k].xy / resolution : mouse.xy / resolution;
}

void main() {
	int i = int(gl_FragCoord.x);
	Controls c = readControls();
	vec2 pixels = vec2(textureSize(shape, 0));
	if (frame == 0) {
		// A nearly square screen has no room for both: it starts folded.
		bool square = max(pixels.x, pixels.y) < 1.2 * min(pixels.x, pixels.y);
		c = Controls(1, 0, DRAWS, 12.0, false, NORMAL, 2, false, false, NOTHING, 0, 0, square, 0, 0, 0, 0, 0);
	}
	int was = c.turn;
	bool wasFolded = c.folded;
	c.turn = turnOf(pixels, c.turn);
	Frame f = frameOf(pixels, c.turn, c.folded);
	vec2 finger = mouse.xy / resolution;

	c.command = 0;
	if (mouse.w > 0.0) {
		press(c, spotAt(finger * f.window, f.window, c.menu, c.folded).part);
		f = frameOf(pixels, c.turn, c.folded);
	} else if (pointerCount == 0) {
		c.held = NOTHING;
	}
	if (c.held == SIZE) {
		// The knob takes the middle of the finger, along the whole track.
		bool upright = f.window.y >= f.window.x;
		float track = upright ? 154.0 : f.window.x - BESIDE + 104.0;
		float reach = upright ? 36.0 : 72.0;
		float along = clamp((finger.x * f.window.x - track) / reach * 0.5 + 0.5, 0.0, 1.0);
		c.size = floor(mix(2.0, 40.0, along * along) + 0.5);
	}
	int before = frame == 0 ? 0 : c.fingers;
	c.fingers = c.held == ROOM ? max(1, min(pointerCount, FINGERS)) : 0;

	// A finger draws if it did not begin on the toolbox and has not just
	// been on it. When their number changes nobody knows which is which:
	// one that is near where a finger was takes over how that one began.
	int born = 0, over = 0;
	for (int k = 0; k < c.fingers; ++k) {
		vec2 at = fingerAt(k) * f.window;
		bool on = onToolbox(f, at, c);
		bool began = on;
		if (mouse.w <= 0.0) {
			vec2 uv = toWorld(f, at);
			float near = 0.1;
			for (int j = 0; j < before; ++j) {
				float far = distance(strokeOf(j).xy * WORLD, uv * WORLD) / WORLD.x;
				if (before == c.fingers ? j == k : far < near) {
					near = far;
					began = (c.born >> j & 1) > 0;
				}
			}
		}
		born |= int(began) << k;
		over |= int(on) << k;
	}
	c.draws = ~(born | over | (before == c.fingers ? c.over : 0)) & ((1 << c.fingers) - 1);
	c.born = born;
	c.over = over;

	// What lies under the finger, for the line at the top.
	ivec4 found = ivec4(0);
	if (c.held == ROOM) {
		vec2 uv = toWorld(f, finger * f.window);
		if (all(greaterThanEqual(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)))) {
			Cell under = unpack(texelFetch(matter, ivec2(uv * CELLS), 0));
			found = ivec4(under.id, under.heat & 255, under.heat >> 8, c.tool == INSPECTS || under.id != 0);
		}
	}

	ivec4 state;
	if (i == 0) {
		state = ivec4(c.material, c.tab, c.tool, c.size);
	} else if (i == 1) {
		state = ivec4(c.paused, c.view, c.speed, c.tilts);
	} else if (i == 2) {
		state = ivec4(c.menu, c.held, c.command, c.fingers);
	} else if (i == 3) {
		state = found;
	} else if (i == 12) {
		state = ivec4(int(c.folded) | (c.turn + 1) << 1, c.born, c.over | c.draws << 4, floorOf(pixels));
	} else {
		// Where the fingers are, then where they were. When their number
		// changes, or the world moves on the screen, they begin where they are.
		int k = (i - 4) % FINGERS;
		vec2 at = toWorld(f, fingerAt(k) * f.window);
		ivec2 now = ivec2(clamp(at * 0.5 + 0.25, 0.0, 1.0) * 65535.0);
		bool goesOn = before == c.fingers && mouse.w <= 0.0 && c.turn == was && c.folded == wasFolded;
		state = i >= 4 + FINGERS && goesOn
			? stateAt(4 + k)
			: ivec4(now.x >> 8, now.x & 255, now.y >> 8, now.y & 255);
	}
	pixel = vec4(state) / 255.0;
}
