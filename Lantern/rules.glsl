// The rules of Lantern: everything that changes from frame to frame.
// Included by a state.frag, which declares its target and inputs (an
// include may not); this file is the rest of that pass, main included.
//
// Each pixel of the state pass writes one slot (slots.glsl). All of them
// read the same last frame and work out the same new player, stick and
// button, so they agree on what happened without talking to each other.

precision highp float;
precision highp int;

#include "slots.glsl"

uniform vec2 resolution; // the state pass: 16 x 1
uniform float timeDelta; // seconds since the last frame
uniform float time; // seconds since the start: the dice, which stored time would round in 16-bit floats
uniform int pointerCount; // fingers on the screen, 0..10
uniform vec3 pointers[10]; // in pixels of this pass, so stFinger() makes them the screen's

out vec4 fragColor;

// What every pixel works out first.
vec2 gScreen; // pixels
float gUnit; // short side in pixels
vec2 gWorld; // the screen in units of its short side
float gDt;
vec4 gMode; // last frame's
vec4 gScore; // last frame's
vec4 gStick; // this frame's
vec4 gButton; // this frame's
vec4 gPlayer; // this frame's
bool gStart; // a game begins in this frame

float random(int slot, float salt) {
	return stRandom(vec2(float(slot) * 17.0 + salt, fract(time * 0.013) * 997.0 + salt * 3.0));
}

// An object put back above the top, out of sight, at a random height so
// they do not come in rows. More of them are hail as the score grows.
vec4 spawn(int slot) {
	float hail = clamp(0.35 + gScore.x * 0.01, 0.35, 0.6);
	return vec4(mix(0.06, gWorld.x - 0.06, random(slot, 1.0)),
		gWorld.y + 0.1 + random(slot, 2.0) * 1.2,
		random(slot, 3.0) < hail ? HAIL : MOTH,
		random(slot, 4.0));
}

float level() {
	return min(2.5, 1.0 + gScore.x * 0.04);
}

// The object of a slot in this frame, and what it did:
// 0 nothing, 1 caught (a moth), 2 struck the lantern (hail), 3 burnt by the flare.
vec4 objectStep(int slot, out int event) {
	event = 0;
	vec4 o = stLoad(last, slot);
	if (gStart || o.z == 0.0) {
		return spawn(slot);
	}
	float speed = (o.z == MOTH ? 0.22 : 0.34) * (1.0 + 0.5 * o.w) * level();
	o.y -= speed * gDt;
	if (o.z == MOTH) { // moths flutter
		o.x += sin(time * (3.0 + 2.0 * o.w) + o.w * 40.0) * 0.25 * gDt;
		o.x = clamp(o.x, 0.03, gWorld.x - 0.03);
	}
	if (gMode.x == PLAYING) {
		float flareAge = gPlayer.z;
		if (o.z == HAIL && flareAge < FLARE_TIME &&
				distance(o.xy, gPlayer.xy) < FLARE_REACH * flareAge / FLARE_TIME) {
			event = 3;
		} else if (distance(o.xy, gPlayer.xy) < LANTERN_SIZE + OBJECT_SIZE) {
			if (o.z == MOTH) event = 1;
			else if (gMode.w <= 0.0) event = 2;
		}
	}
	if (event != 0 || o.y < -0.05) {
		return spawn(slot);
	}
	return o;
}

void main() {
	int slot = stSlot();
	vec4 v = stLoad(last, slot);
	bool fresh = stFresh(last);
	vec4 system = stSystem(last, screenPicture, timeDelta);
	gScreen = system.zw;
	gUnit = hudUnit(gScreen);
	gWorld = gScreen / gUnit;
	gDt = min(timeDelta, 0.05); // a long stall does not throw things across the screen
	gMode = fresh ? vec4(TITLE, 0.0, 0.0, 0.0) : stLoad(last, MODE);
	gScore = fresh ? vec4(0.0, LIVES, 0.0, 0.0) : stLoad(last, SCORE);

	vec4 safe = hudCovered(coveredEdges, resolution, gScreen);
	gStick = hudStick(stLoad(last, STICK), stickAt(gScreen, safe), stickRadius(gScreen),
		pointers, pointerCount, resolution, gScreen, timeDelta);
	gButton = hudButton(stLoad(last, BUTTON), buttonAt(gScreen, safe), buttonRadius(gScreen),
		pointers, pointerCount, resolution, gScreen, timeDelta);
	gStart = gMode.x != PLAYING && gButton.y > 0.5 && gMode.y > 0.8;

	// The lantern: x, y in units; z seconds since its flare; w seconds until
	// the next flare.
	gPlayer = fresh ? vec4(0.0) : stLoad(last, PLAYER);
	if (fresh || gStart) {
		gPlayer = vec4(gWorld.x * 0.5, PLAY_LOW + 0.1, 99.0, 0.0);
	} else if (gMode.x == PLAYING) {
		gPlayer.xy += gStick.xy * 1.2 * gDt;
		gPlayer.xy = clamp(gPlayer.xy, vec2(LANTERN_SIZE, PLAY_LOW),
			vec2(gWorld.x - LANTERN_SIZE, gWorld.y * PLAY_HIGH));
		gPlayer.z += gDt;
		gPlayer.w = max(0.0, gPlayer.w - gDt);
		if (gButton.y > 0.5 && gPlayer.w <= 0.0) {
			gPlayer.z = 0.0;
			gPlayer.w = FLARE_WAIT;
		}
	}

	if (slot == ST_SYSTEM) {
		v = system;
	} else if (slot == STICK) {
		v = gStick;
	} else if (slot == BUTTON) {
		v = gButton;
	} else if (slot == PLAYER) {
		v = gPlayer;
	} else if (slot == MODE || slot == SCORE) {
		// Count what every object did in this frame.
		int caught = 0;
		bool struck = false;
		for (int i = FIRST_OBJECT; i < FIRST_OBJECT + OBJECTS; ++i) {
			int event;
			objectStep(i, event);
			caught += event == 1 ? 1 : 0;
			struck = struck || event == 2;
		}
		vec4 s = gScore;
		vec4 m = gMode;
		m.y += gDt;
		m.w = max(0.0, m.w - gDt);
		if (gStart) {
			s = vec4(0.0, LIVES, s.z, 0.0);
			m = vec4(PLAYING, 0.0, 0.0, 0.0);
		} else if (m.x == PLAYING) {
			s.x += float(caught);
			if (struck) {
				s.y -= 1.0;
				m.w = 1.5; // a moment in which hail passes through
			}
			if (s.y <= 0.0) {
				m = vec4(OVER, 0.0, 0.0, 0.0);
			}
			s.z = max(s.z, s.x); // best of this session: gone after a reset
		}
		v = slot == MODE ? m : s;
	} else if (slot >= FIRST_OBJECT && slot < FIRST_OBJECT + OBJECTS) {
		int event;
		v = objectStep(slot, event);
	}
	fragColor = v;
}
