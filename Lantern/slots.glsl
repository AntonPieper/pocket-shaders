// The names of Lantern's state slots and what both passes must agree on:
// sizes, and where the controls stand. Included by the state pass and by
// the pass that draws.

#ifndef LANTERN_SLOTS_GLSL
#define LANTERN_SLOTS_GLSL

#include "../lib/hud.glsl"

uniform vec4 coveredEdges; // what lies over the picture, in the pass's pixels

// Slot 0 is the library's (ST_SYSTEM).
const int MODE = 1; // x: TITLE, PLAYING or OVER; y: seconds in it; w: seconds hail passes through
const int SCORE = 2; // x: score, y: lives, z: best of this session
const int PLAYER = 3; // x, y in units of the short side; z: seconds since the flare; w: seconds until the next
const int STICK = 4; // hudStick
const int BUTTON = 5; // hudButton
const int FIRST_OBJECT = 6; // then OBJECTS slots: x, y, kind, a random number
const int OBJECTS = 10;

const float TITLE = 0.0;
const float PLAYING = 1.0;
const float OVER = 2.0;
const float LIVES = 3.0;
const float MOTH = 1.0;
const float HAIL = 2.0;

const float LANTERN_SIZE = 0.045; // units of the short side
const float OBJECT_SIZE = 0.03;
const float FLARE_TIME = 0.35; // seconds the flare grows
const float FLARE_REACH = 0.32;
const float FLARE_WAIT = 4.0; // seconds until the next
const float PLAY_LOW = 0.42; // the lantern stays above the controls
const float PLAY_HIGH = 0.62; // and below this share of the height

// In what `safe` (the screen's pixels, hudCovered) leaves free.
vec2 stickAt(vec2 screen, vec4 safe) { return safe.xy + hudPlace(hudFree(screen, safe), vec2(0.0, 0.0), vec2(0.21, 0.2)); }
float stickRadius(vec2 screen) { return 0.12 * hudUnit(screen); }
vec2 buttonAt(vec2 screen, vec4 safe) { return safe.xy + hudPlace(hudFree(screen, safe), vec2(1.0, 0.0), vec2(0.2, 0.2)); }
float buttonRadius(vec2 screen) { return 0.1 * hudUnit(screen); }

#endif
