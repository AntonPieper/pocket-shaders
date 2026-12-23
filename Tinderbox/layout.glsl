// Where everything on the screen is. The drawing and the finger ask the
// same question here, so what is seen is what is touched.
//
// The world never changes: CELLS big, upright on the phone's glass, drawn
// whole. The toolbox is laid out for how the phone is held, so that one can
// read it. Lengths are in units, 400 to the short side of the screen, which
// makes one about a dp of a phone. y points up.
#ifndef LAYOUT_GLSL
#define LAYOUT_GLSL

const float SHORT = 400.0;
const float BELOW = 206.0; // height of the toolbox upright
const float BESIDE = 268.0; // width of the toolbox in landscape
const vec2 CELLS = vec2(180.0, 400.0); // the size= of matter.frag and world.frag
const float UNIT = SHORT / CELLS.x; // units to a cell
const vec2 WORLD = CELLS * UNIT;
const float PHONE = 1.65; // long to short side from which a screen is a phone

// The parts one can touch; those with a + come in several, one after
// the other.
const int NOTHING = 0, ROOM = 1, ERASE = 2, INSPECT = 3, SIZE = 4, STEP = 5, PAUSE = 6, MENU = 7, FOLD = 8, SHEET = 9, WIPE = 10, AGAIN = 11;
const int TAB = 20; // + 0..5
const int SLOT = 30; // + 0..5
const int VIEWS = 40; // + 0..2
const int SPEEDS = 50; // + 0..2
const int PULLS = 60; // + 0..1

struct Spot {
	int part;
	vec2 at; // from the middle of the part
	vec2 size;
};

vec2 screenIn(vec2 pixels) {
	return pixels * SHORT / min(pixels.x, pixels.y);
}

// p of a rectangle of `size`, after a quarter turn: 1, -1 or none.
vec2 turned(vec2 p, vec2 size, int turn) {
	return turn > 0 ? vec2(size.y - p.y, p.x) : turn < 0 ? vec2(p.y, size.x - p.x) : p;
}

// The screen as the app shows it (window), the phone's glass held upright,
// and as the person holding it sees it (user). All in units.
struct Frame {
	vec2 window, glass, user;
	int toGlass, toUser; // quarter turns from the window
	vec2 corner, span; // where the world lies on the glass
};

// `turn` is how the phone is held: 0 upright, 1 turned left, -1 right. Only
// the glass of a phone turns: a tablet or a browser stays as it is.
Frame frameOf(vec2 pixels, int turn, bool folded) {
	Frame f;
	f.window = screenIn(pixels);
	bool lies = turn != 0 && f.window.x >= PHONE * f.window.y; // the app turned too
	f.glass = lies ? f.window.yx : f.window;
	bool phone = f.glass.y >= PHONE * f.glass.x;
	f.toGlass = lies ? -turn : 0;
	f.toUser = lies || !phone ? 0 : turn;
	f.user = f.toUser == 0 ? f.window : f.window.yx;
	// On a phone the toolbox lies over the world; elsewhere beside it.
	vec2 low = vec2(0.0), high = f.glass;
	if (!folded && !phone) {
		if (f.glass.y >= f.glass.x) {
			low.y = BELOW;
		} else {
			high.x -= BESIDE;
		}
	}
	vec2 free = high - low;
	f.span = WORLD * min(free.x / WORLD.x, free.y / WORLD.y);
	f.corner = 0.5 * (low + high - f.span);
	return f;
}

// A place of the window in the world, 0..1 inside it.
vec2 toWorld(Frame f, vec2 window) {
	return (turned(window, f.window, f.toGlass) - f.corner) / f.span;
}

vec2 fromWorld(Frame f, vec2 uv) {
	return turned(f.corner + uv * f.span, f.glass, -f.toGlass);
}

// The floor the scene stands on, in cells: where the toolbox of an upright
// phone ends.
int floorOf(vec2 pixels) {
	vec2 glass = SHORT * vec2(1.0, max(pixels.x, pixels.y) / min(pixels.x, pixels.y));
	float high = BELOW;
	if (glass.y >= PHONE * glass.x) {
		float k = min(1.0, glass.y / WORLD.y);
		high = max(0.0, (BELOW - 0.5 * (glass.y - WORLD.y * k)) / k);
	}
	return int(high / UNIT + 0.5);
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

// The lower left corner of the menu's sheet.
vec2 sheetIn(vec2 screen) {
	return screen.y >= screen.x ? vec2(12.0, BELOW + 8.0) : vec2(screen.x - BESIDE - 384.0, 20.0);
}

const vec2 SHEET_SIZE = vec2(376.0, 236.0);

// The button that folds the toolbox away and back, in the lower right corner.
bool foldAt(vec2 p, vec2 screen, inout Spot spot) {
	return screen.y >= screen.x
		? block(p, vec2(346.0, 74.0), vec2(46.0, 50.0), ivec2(1), FOLD, spot)
		: block(p, vec2(screen.x - 68.0, 78.0), vec2(48.0, 50.0), ivec2(1), FOLD, spot);
}

// What is at p of the user's screen.
Spot spotAt(vec2 p, vec2 screen, bool menu, bool folded) {
	Spot spot = Spot(ROOM, vec2(0.0), vec2(0.0));
	if (folded) {
		foldAt(p, screen, spot);
		return spot;
	}
	if (menu) {
		vec2 q = p - sheetIn(screen);
		if (all(greaterThan(q, vec2(0.0))) && all(lessThan(q, SHEET_SIZE))) {
			spot = Spot(SHEET, q, SHEET_SIZE);
			block(q, vec2(88.0, 226.0), vec2(92.0, 52.0), ivec2(3, 1), VIEWS, spot)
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
