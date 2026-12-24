#version 300 es
precision highp float;
precision highp int;

// The memory of the toolbox: what is chosen and what the fingers do, a
// few pixels that this file hands on to itself from frame to frame.
#pragma se target size=17x1 fps=60

#pragma se input "controls.frag" frame=previous
uniform sampler2D controls;
#pragma se input "matter.frag" frame=previous
uniform sampler2D matter;
#pragma se input "shape.frag"
uniform sampler2D shape; // a quarter the width and height of the screen

#include "layout.glsl"
#include "controls.glsl"
#include "materials.glsl"
#include "switch.glsl"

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
	c.menu = wasOpen && part >= SHEET && part < GROUP;
	if (wasOpen && part == ROOM) {
		c.held = SHEET; // a touch beside the menu only closes it
	}
	int i;
	if ((i = among(part, VIEWS, 3)) >= 0) {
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
	} else if (part >= WIPE && part <= AGAIN) {
		c.command = part == WIPE ? EMPTY : part == DIG ? CAVES : BEGIN;
		c.menu = false;
	}
}

// The row of materials: a finger slides it, and let go it runs on and slows.
// What is under the finger is chosen only as it leaves, if it did not slide.
struct Row {
	float at, runs; // how far it is moved, and how fast, in units a frame
	float grip; // where the finger was
	int last[RECENT]; // the materials used last
};

const int AT_FIRST[RECENT] = int[RECENT](SAND, WATER, WOOD, FLAME, TNT, COPPER, BATTERY, LAMP);
const float KEEPS = 0.951; // of its speed, each frame: in a third of a second it slows to a third
const float SLIDES = 8.0; // units a finger moves before it slides the row

void choose(inout Controls c, inout Row row, int place) {
	c.material = materialAt(place);
	c.tool = DRAWS;
	if (place < RECENT) { // these stay where they are, or they would jump under the finger
		return;
	}
	int i = 0;
	while (i < RECENT - 1 && row.last[i] != c.material) {
		++i;
	}
	for (; i > 0; --i) {
		row.last[i] = row.last[i - 1];
	}
	row.last[0] = c.material;
}

void slide(inout Controls c, inout Row row, float finger, vec2 screen) {
	int lines = linesIn(screen);
	if (lines != c.lines) { // the display turned: the same group
		row.at = startOf(int(groupAt(row.at + 0.35 * TILE.x * 5.0 / float(c.lines), c.lines)), lines) - RIM;
		c.lines = lines;
	}
	float end = startOf(MARKS, lines) + RIM - windowIn(screen).y;
	if (mouse.w > 0.0 && c.held >= GROUP) {
		if (abs(row.runs) > 0.5) {
			c.held = ROW; // a touch on a running row only stops it
		}
		row.runs = 0.0;
		row.grip = finger;
	} else if (pointerCount == 0 && c.held >= SLOT) {
		choose(c, row, c.held - SLOT);
	} else if (pointerCount == 0 && c.held >= GROUP) {
		// All it will run is speed / (1 - KEEPS), so it comes to rest just there.
		row.runs = (min(startOf(c.held - GROUP, lines) - RIM, end) - row.at) * (1.0 - KEEPS);
	} else if (c.held >= GROUP && abs(finger - row.grip) > SLIDES) {
		c.held = c.held >= SLOT ? ROW : BAR;
		row.grip = finger;
	}
	float inside = clamp(row.at, -RIM, end);
	if (pointerCount > 0 && (c.held == ROW || c.held == BAR)) {
		float way = row.grip - finger;
		if (c.held == BAR) {
			way *= startOf(MARKS, lines) / (float(MARKS) * MARK.x); // from end to end, as the row
		}
		way *= row.at == inside ? 1.0 : 0.4; // past the ends it goes heavily
		row.at += way;
		row.runs = mix(row.runs, way, 0.4);
		row.grip = finger;
	} else {
		row.at = mix(row.at, inside, 0.2) + row.runs;
		row.runs *= row.at == clamp(row.at, -RIM, end) ? KEEPS : 0.6;
		row.runs = abs(row.runs) < 0.01 ? 0.0 : row.runs;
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
	return spotAt(p, screen, rowAt(), c.menu, c.folded, c.isWhole).part;
}

const float TAP = 8.0; // units around the finger in which a tap meets a switch, and it may slip
const int LINGERS = 90; // frames the top line stays after a switch was tapped

// The cell of a switch nearest to p, within `reach` cells; or -1.
ivec2 switchNear(vec2 p, float reach) {
	reach = max(reach, 0.71); // the cell it is on, however close one is
	int r = int(ceil(reach));
	ivec2 found = ivec2(-1), middle = ivec2(floor(p));
	for (int y = -r; y <= r; ++y) {
		for (int x = -r; x <= r; ++x) {
			ivec2 at = middle + ivec2(x, y);
			float far = distance(vec2(at) + 0.5, p);
			if (far <= reach && all(greaterThanEqual(at, ivec2(0))) && all(lessThan(at, ivec2(CELLS)))
					&& unpack(texelFetch(matter, at, 0)).id == SWITCH) {
				found = at;
				reach = far;
			}
		}
	}
	return found;
}

// What the top line says of a cell: its material, its heat, whether it is
// shown, and of a switch whether it is open.
ivec4 foundIn(Cell c, bool shown) {
	return ivec4(c.id, c.heat & 255, c.heat >> 8 | int(isCut(c)) << 4, shown);
}

void main() {
	int i = int(gl_FragCoord.x);
	Controls c = readControls();
	vec2 pixels = vec2(textureSize(shape, 0)), screen = screenIn(pixels);
	vec4 stroke = strokeOf();
	// Field by field: PowerVR compiles no constructor of a struct that holds an array.
	Row row;
	row.at = rowAt(); row.runs = numberAt(13); row.grip = numberAt(14);
	for (int i = 0; i < RECENT; ++i) {
		row.last[i] = materialAt(i);
	}
	vec2 grips[2] = vec2[2](pairAt(9) * CELLS, pairAt(10) * CELLS);
	if (frame == 0) {
		// A nearly square screen has no room for both: it starts folded.
		bool square = max(pixels.x, pixels.y) < 1.2 * min(pixels.x, pixels.y);
		row.at = -RIM; row.runs = 0.0; row.grip = 0.0;
		for (int i = 0; i < RECENT; ++i) {
			row.last[i] = AT_FIRST[i];
		}
		c = Controls(SAND, linesIn(screen), DRAWS, 12.0, false, NORMAL, 2, false, false, NOTHING, 0, 0, false, square, false, 0, vec2(0.0, -1.0), RESTS, 0, false,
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
	}
	slide(c, row, finger.x, screen);
	if (mouse.w <= 0.0 && pointerCount == 0) {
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
		} else if (c.hand == WAITS) {
			// Beside a switch the finger may rest and slip as one does in a slow tap.
			bool beside = c.tool == DRAWS && switchNear(stroke.xy, TAP / c.view.scale).x >= 0;
			if (++c.waited > (beside ? 24 : 7) || distance(fromCells(c.view, screen, stroke.xy), finger) > (beside ? TAP : 5.0)) {
				c.hand = STROKES;
			}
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
			found = foundIn(under, c.tool == INSPECTS || under.id != 0);
		}
	}
	if (c.hand == STROKES) {
		c.waited = 0;
	}
	// A tap that meets a switch operates it and draws nothing.
	if (c.hand == LEAVES && !c.over && c.tool == DRAWS) {
		ivec2 hit = switchNear(stroke.xy, TAP / c.view.scale);
		if (hit.x >= 0) {
			c.hand = SWITCHES;
			stroke = (vec2(hit) + 0.5).xyxy;
			found = foundIn(unpack(texelFetch(matter, hit, 0)), true);
			found.w = LINGERS;
		}
	}
	// The line stays a moment after the tap, and says what the switch is now.
	if (c.hand == RESTS && stateAt(3).w > 1) {
		Cell tapped = unpack(texelFetch(matter, ivec2(floor(stroke.xy)), 0));
		if (tapped.id == SWITCH) {
			found = foundIn(tapped, true);
			found.w = stateAt(3).w - 1;
		}
	}

	ivec4 state;
	switch (i) {
	case 0: state = ivec4(c.material, c.lines, c.tool, c.size); break;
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
	case 12: state = bytesOf(row.at); break;
	case 13: state = bytesOf(row.runs); break;
	case 14: state = bytesOf(row.grip); break;
	case 15: state = ivec4(row.last[0], row.last[1], row.last[2], row.last[3]); break;
	case 16: state = ivec4(row.last[4], row.last[5], row.last[6], row.last[7]); break;
	}
	pixel = vec4(state) / 255.0;
}
