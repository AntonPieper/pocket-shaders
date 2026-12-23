#version 300 es
precision highp float;
precision highp int;

// The memory of the toolbox: what is chosen and what the fingers do, a
// few pixels that this file hands on to itself from frame to frame.
#pragma se target size=12x1 fps=60

#pragma se input "controls.frag" frame=previous
uniform sampler2D controls;
#pragma se input "matter.frag" frame=previous
uniform sampler2D matter;
#pragma se input "shape.frag"
uniform sampler2D shape; // a quarter the width and height of the screen

#include "layout.glsl"
#include "controls.glsl"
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
		c.look = i;
	} else if ((i = among(part, SPEEDS, 3)) >= 0) {
		c.speed = i;
	} else if ((i = among(part, PULLS, 2)) >= 0) {
		c.tilts = i > 0;
	} else if ((i = among(part, LIGHTS, 2)) >= 0) {
		c.day = i > 0;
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
	} else if (part == WHOLE) {
		c.view.scale = 0.01; // kept() makes it as large as fits
	} else if (part == MENU) {
		c.menu = !wasOpen;
	} else if (part == WIPE || part == AGAIN) {
		c.command = part == WIPE ? EMPTY : BEGIN;
		c.menu = false;
	}
}

const float PHONE = 1.65; // long to short side from which a screen is a phone

// Which way the display is turned. That it is, the window's shape says;
// gravity only tells left from right, and what is unclear changes nothing.
// Only Tilt asks for it.
int turnOf(vec2 pixels, int was) {
	if (pixels.x < PHONE * pixels.y) {
		return 0;
	}
	bool isClear = abs(gravity.x) > max(4.0, 1.4 * abs(gravity.y));
	return was == 0 || isClear ? int(sign(gravity.x)) : was;
}

// gravity goes along the axes of the phone, and the world turns with the
// display.
vec2 downhill(Controls c) {
	if (!c.tilts || dot(gravity, gravity) < 1.0) {
		return vec2(0.0, -1.0);
	}
	vec2 g = gravity.xy / 9.81;
	return c.turn > 0 ? vec2(g.y, -g.x) : c.turn < 0 ? vec2(-g.y, g.x) : -g;
}

// Where finger k is, in units of the screen.
vec2 fingerAt(int k, vec2 screen) {
	return (k < pointerCount ? pointers[k].xy : mouse.xy) / resolution * screen;
}

int partAt(vec2 p, vec2 screen, Controls c) {
	return spotAt(p, screen, c.menu, c.folded, c.isWhole).part;
}

void main() {
	int i = int(gl_FragCoord.x);
	Controls c = readControls();
	vec2 pixels = vec2(textureSize(shape, 0)), screen = screenIn(pixels);
	vec4 stroke = strokeOf();
	vec2 grips[2] = vec2[2](pairAt(9) * CELLS, pairAt(10) * CELLS);
	if (frame == 0) {
		// A nearly square screen has no room for both: it starts folded.
		bool square = max(pixels.x, pixels.y) < 1.2 * min(pixels.x, pixels.y);
		c = Controls(1, 0, DRAWS, 12.0, false, NORMAL, 2, false, false, NOTHING, 0, 0, false, square, false, 0, vec2(0.0, -1.0), RESTS, 0, false,
			View(vec2(0.5 * CELLS.x, 0.0), scaleOf(screen, false)));
	}
	c.turn = turnOf(pixels, c.turn);
	c.pull = downhill(c);
	int before = c.fingers;
	c.fingers = pointerCount;
	vec2 finger = fingerAt(0, screen);

	c.command = 0;
	if (mouse.w > 0.0) {
		press(c, partAt(finger, screen, c));
		c.hand = c.held == ROOM ? WAITS : RESTS;
		c.waited = 0;
		stroke = toCells(c.view, screen, finger).xyxy;
	} else if (pointerCount == 0) {
		c.held = NOTHING;
		c.hand = c.hand == WAITS ? LEAVES : RESTS; // a tap was too short to be anything but a dot
	}
	if (c.held == SIZE) {
		// The knob takes the middle of the finger, along the whole track.
		bool upright = screen.y >= screen.x;
		float track = upright ? 154.0 : screen.x - BESIDE + 104.0;
		float reach = upright ? 36.0 : 72.0;
		float along = clamp((finger.x - track) / reach * 0.5 + 0.5, 0.0, 1.0);
		c.size = floor(mix(2.0, 40.0, along * along) + 0.5);
	}

	// One finger draws, two take hold of the world: what is under them stays
	// under them. As the second comes a little later, the first waits for it
	// a moment, or until it moves; what it drew meanwhile is not lost.
	if (c.held == ROOM) {
		if (pointerCount >= 2) {
			vec2 a = fingerAt(0, screen), b = fingerAt(1, screen);
			if (c.hand != MOVES || before != pointerCount) {
				grips = vec2[2](toCells(c.view, screen, a), toCells(c.view, screen, b));
			}
			c.hand = MOVES;
			c.view.scale = clamp(distance(a, b) / max(distance(grips[0], grips[1]), 0.1), scaleOf(screen, true), NEAREST);
			c.view.middle += 0.5 * (grips[0] + grips[1]) - toCells(c.view, screen, 0.5 * (a + b));
		} else if (c.hand == WAITS && (++c.waited > 7 || distance(fromCells(c.view, screen, stroke.xy), finger) > 5.0)) {
			c.hand = STROKES;
		}
	}
	c.view = kept(c.view, screen);
	c.isWhole = c.view.scale < 1.02 * scaleOf(screen, true);

	// Where the finger is, and what lies there, for the line at the top.
	bool wasOver = c.over;
	c.over = c.hand != RESTS && partAt(finger, screen, c) != ROOM;
	ivec4 found = ivec4(0);
	if (c.hand == WAITS || c.hand == STROKES || c.hand == LEAVES) {
		vec2 now = toCells(c.view, screen, finger);
		if (c.hand == STROKES) {
			stroke = vec4(now, wasOver ? now : c.waited > 0 ? stroke.zw : stroke.xy);
		}
		ivec2 at = ivec2(floor(now));
		if (all(greaterThanEqual(at, ivec2(0))) && all(lessThan(at, ivec2(CELLS)))) {
			Cell under = unpack(texelFetch(matter, at, 0));
			found = ivec4(under.id, under.heat & 255, under.heat >> 8, c.tool == INSPECTS || under.id != 0);
		}
	}
	if (c.hand == STROKES) {
		c.waited = 0;
	}

	ivec4 state;
	switch (i) {
	case 0: state = ivec4(c.material, c.tab, c.tool, c.size); break;
	case 1: state = ivec4(c.paused, c.look, c.speed, c.tilts); break;
	case 2: state = ivec4(c.menu, c.held, c.command, c.fingers); break;
	case 3: state = found; break;
	case 4: state = ivec4(int(c.folded) | int(c.isWhole) << 1 | (c.turn + 1) << 2 | int(c.day) << 4, c.hand, c.waited, c.over); break;
	case 5: state = stateOf(c.view.middle / CELLS); break;
	case 6: state = stateOf(vec2(c.view.scale / NEAREST, 0.0)); break;
	case 7: state = stateOf(stroke.xy / CELLS); break;
	case 8: state = stateOf(stroke.zw / CELLS); break;
	case 9: state = stateOf(grips[0] / CELLS); break;
	case 10: state = stateOf(grips[1] / CELLS); break;
	case 11: state = stateOf(c.pull * 0.5 + 0.5); break;
	}
	pixel = vec4(state) / 255.0;
}
