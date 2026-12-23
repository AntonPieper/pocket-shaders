// Where everything on the screen is. The drawing and the finger ask the
// same question here, so what is seen is what is touched.
//
// Lengths are in units, 400 to the short side of the screen, which makes
// one about a dp of a phone. y points up.
#ifndef LAYOUT_GLSL
#define LAYOUT_GLSL

const float SHORT = 400.0;
const float BELOW = 206.0; // height of the toolbox upright
const float BESIDE = 268.0; // width of the toolbox in landscape
const vec2 CELLS = vec2(384.0, 640.0); // the size= of matter, world and glow; of air and haze a quarter, of light and lamp about 0.3 in 16s
const float NEAREST = 20.0; // units to a cell, when one is closest

// The parts one can touch; those with a + come in several, one after
// the other.
const int NOTHING = 0, ROOM = 1, ERASE = 2, INSPECT = 3, SIZE = 4, STEP = 5, PAUSE = 6, MENU = 7, FOLD = 8, SHEET = 9, WIPE = 10, AGAIN = 11, WHOLE = 12;
const int TAB = 20; // + 0..5
const int SLOT = 30; // + 0..5
const int VIEWS = 40; // + 0..2
const int SPEEDS = 50; // + 0..2
const int PULLS = 60; // + 0..1
const int LIGHTS = 70; // + 0..1

struct Spot {
	int part;
	vec2 at; // from the middle of the part
	vec2 size;
};

vec2 screenIn(vec2 pixels) {
	return pixels * SHORT / min(pixels.x, pixels.y);
}

// The part of the screen the toolbox leaves free: its lower left and upper
// right corner. The view keeps to it also while the toolbox is folded, so
// that nothing jumps.
vec4 freeIn(vec2 screen) {
	return screen.y >= screen.x ? vec4(0.0, BELOW, screen) : vec4(0.0, 0.0, screen - vec2(BESIDE, 0.0));
}

// Which part of the world one sees, and how large.
struct View {
	vec2 middle; // the cell in the middle of the free part of the screen
	float scale; // units to a cell
};

// As large as it can be with the whole world on the screen, or as small as
// it can be with no bare rim beside it. Where that hides a twentieth of the
// world at most, it is the whole too.
float scaleOf(vec2 screen, bool whole) {
	vec4 free = freeIn(screen);
	vec2 k = (free.zw - free.xy) / CELLS;
	float least = min(k.x, k.y), most = max(k.x, k.y);
	return whole && most > 1.05 * least ? least : most;
}

// Within what makes sense: there is no bare rim where the world is larger
// than the screen; where it is smaller it stands on the ground, in the middle.
View kept(View v, vec2 screen) {
	vec4 free = freeIn(screen);
	v.scale = clamp(v.scale, scaleOf(screen, true), NEAREST);
	vec2 half_ = 0.5 * (free.zw - free.xy) / v.scale;
	v.middle = mix(clamp(v.middle, half_, max(CELLS - half_, half_)), vec2(0.5 * CELLS.x, half_.y),
		vec2(greaterThan(2.0 * half_, CELLS)));
	return v;
}

// A place of the screen as a cell and back. Beside the world the count goes on.
vec2 toCells(View v, vec2 screen, vec2 p) {
	vec4 free = freeIn(screen);
	return v.middle + (p - 0.5 * (free.xy + free.zw)) / v.scale;
}

vec2 fromCells(View v, vec2 screen, vec2 cell) {
	vec4 free = freeIn(screen);
	return 0.5 * (free.xy + free.zw) + (cell - v.middle) * v.scale;
}

// Is p in a block of columns x rows equal parts, counted from the upper
// left? `corner` is the block's upper left one.
bool block(vec2 p, vec2 corner, vec2 size, ivec2 count, int first, inout Spot spot) {
	vec2 q = vec2(p.x - corner.x, corner.y - p.y) / size;
	ivec2 i = ivec2(floor(q));
	if (any(lessThan(i, ivec2(0))) || any(greaterThanEqual(i, count))) {
		return false;
	}
	vec2 f = (fract(q) - 0.5) * size;
	spot = Spot(first + i.y * count.x + i.x, vec2(f.x, -f.y), size);
	return true;
}

const vec2 SHEET_SIZE = vec2(376.0, 290.0);

// The lower left corner of the menu's sheet.
vec2 sheetIn(vec2 screen) {
	return screen.y >= screen.x ? vec2(12.0, min(BELOW, screen.y - SHEET_SIZE.y - 12.0) + 8.0) : vec2(screen.x - BESIDE - 384.0, 20.0);
}

// The button that folds the toolbox away and back, in the lower right corner.
bool foldAt(vec2 p, vec2 screen, inout Spot spot) {
	return screen.y >= screen.x
		? block(p, vec2(346.0, 74.0), vec2(46.0, 50.0), ivec2(1), FOLD, spot)
		: block(p, vec2(screen.x - 68.0, 78.0), vec2(48.0, 50.0), ivec2(1), FOLD, spot);
}

// What is at p of the screen. The button that shows the whole world is there
// only while one does not see it, below the app's line.
Spot spotAt(vec2 p, vec2 screen, bool menu, bool folded, bool isWhole) {
	Spot spot = Spot(ROOM, vec2(0.0), vec2(0.0));
	if (!isWhole) {
		block(p, vec2((folded ? screen.x : freeIn(screen).z) - 60.0, screen.y - 40.0), vec2(48.0), ivec2(1), WHOLE, spot);
	}
	if (folded) {
		foldAt(p, screen, spot);
		return spot;
	}
	if (menu) {
		vec2 q = p - sheetIn(screen);
		if (all(greaterThan(q, vec2(0.0))) && all(lessThan(q, SHEET_SIZE))) {
			spot = Spot(SHEET, q, SHEET_SIZE);
			block(q, vec2(88.0, 280.0), vec2(92.0, 52.0), ivec2(3, 1), VIEWS, spot)
				|| block(q, vec2(88.0, 226.0), vec2(138.0, 52.0), ivec2(2, 1), LIGHTS, spot)
				|| block(q, vec2(88.0, 172.0), vec2(92.0, 52.0), ivec2(3, 1), SPEEDS, spot)
				|| block(q, vec2(88.0, 118.0), vec2(138.0, 52.0), ivec2(2, 1), PULLS, spot)
				|| block(q, vec2(12.0, 60.0), vec2(176.0, 50.0), ivec2(2, 1), WIPE, spot);
			return spot;
		}
	}
	bool upright = screen.y >= screen.x;
	if (upright ? p.y >= BELOW : p.x < screen.x - BESIDE) {
		return spot;
	}
	spot = Spot(NOTHING, vec2(0.0), vec2(0.0));
	if (foldAt(p, screen, spot)) {
		return spot;
	}
	if (upright) {
		block(p, vec2(8.0, 202.0), vec2(64.0, 44.0), ivec2(6, 1), TAB, spot)
			|| block(p, vec2(8.0, 156.0), vec2(64.0, 76.0), ivec2(6, 1), SLOT, spot)
			|| block(p, vec2(8.0, 74.0), vec2(46.0, 50.0), ivec2(2, 1), ERASE, spot)
			|| block(p, vec2(100.0, 74.0), vec2(108.0, 50.0), ivec2(1), SIZE, spot)
			|| block(p, vec2(208.0, 74.0), vec2(46.0, 50.0), ivec2(3, 1), STEP, spot);
	} else {
		float left = screen.x - BESIDE + 8.0;
		block(p, vec2(left, 380.0), vec2(80.0, 44.0), ivec2(3, 2), TAB, spot)
			|| block(p, vec2(left, 288.0), vec2(80.0, 76.0), ivec2(3, 2), SLOT, spot)
			|| block(p, vec2(left, 130.0), vec2(192.0, 48.0), ivec2(1), SIZE, spot)
			|| block(p, vec2(left + 192.0, 130.0), vec2(48.0, 48.0), ivec2(1), MENU, spot)
			|| block(p, vec2(left, 78.0), vec2(48.0, 50.0), ivec2(2, 1), ERASE, spot)
			|| block(p, vec2(left + 96.0, 78.0), vec2(48.0, 50.0), ivec2(2, 1), STEP, spot);
	}
	return spot;
}

#endif
