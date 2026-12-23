#version 300 es
precision highp float;
precision highp int;

// The world, a pixel for a cell, whatever the screen. Each frame it is drawn
// RUNS times: main() says what each of them does. The size is written here,
// in world.frag and as CELLS in layout.glsl, and a quarter of it in air.frag,
// light.frag and haze.frag.
#pragma se target size=448x576 fps=60 steps=16

#pragma se input "matter.frag" frame=previous
uniform sampler2D cells;
#pragma se input "matter.frag" frame=previous output=way
uniform sampler2D ways;
#pragma se input "air.frag"
uniform sampler2D air;
#pragma se input "table.frag"
uniform sampler2D table;
#pragma se input "pairs.frag"
uniform sampler2D pairs;
#pragma se input "controls.frag"
uniform sampler2D controls;

uniform int frame; // runs since the start
uniform vec3 gravity; // m/s^2 along the phone's axes, points up; 0 without the sensor

layout(location = 0) out vec4 what;
layout(location = 1) out vec4 way;

const int RUNS = 16; // the steps= above

#include "cell.glsl"
#include "air.glsl"
#include "materials.glsl"
#include "table.glsl"
#include "layout.glsl"
#include "controls.glsl"

// A cell; around the world there is a wall.
Cell cellAt(ivec2 at) {
	if (any(lessThan(at, ivec2(0))) || any(greaterThanEqual(at, ivec2(CELLS)))) {
		return Cell(EDGE, SOLID, 293, 0, 0, vec2(0.0), 0.0);
	}
	return unpack(texelFetch(cells, at, 0), texelFetch(ways, at, 0));
}

// A new cell of a material, as hot as it is by nature. A spring keeps in its
// shade and data what it gives.
Cell fresh(int id, float luck) {
	return Cell(id, kindOf(id), two(about(id, START).xy), 0, id == SPRING ? 0 : int(luck * 16.0), vec2(0.0), 0.0);
}

// Where down is, as long as the sine of the tilt.
vec2 downhill(bool tilts) {
	if (!tilts || dot(gravity, gravity) < 1.0) {
		return vec2(0.0, -1.0);
	}
	return -gravity.xy / 9.81;
}

#include "move.glsl"
#include "react.glsl"
#include "draw.glsl"
#include "scene.glsl"

Cell next(ivec2 at, Controls c) {
	int run = frame % RUNS;
	if (frame == 0 || run == 0 && c.command == BEGIN) {
		return scene(at, c.floor);
	}
	if (run == 0 && c.command == EMPTY) {
		return fresh(isFloor(at, c.floor) ? STONE : AIR, 0.0);
	}
	int moment = frame / RUNS, wait = c.speed == 2 ? 1 : c.speed == 1 ? 2 : 6; // frames for one
	if (c.paused ? c.command != ONE_STEP : moment % wait != 0) {
		return cellAt(at);
	}
	vec2 pull = downhill(c.tilts);
	down = abs(pull.x) > abs(pull.y) ? ivec2(pull.x < 0.0 ? -1 : 1, 0) : ivec2(0, pull.y < 0.0 ? -1 : 1);
	ivec2 side = ivec2(abs(down.yx)) * (moment % 2 * 2 - 1);
	switch (run) {
	case 1: return move(at, down, 4, pull);
	case 2: return move(at, down, 2, pull);
	case 3: return move(at, down, 1, pull);
	case 5: return move(at, side, 4, pull);
	case 6: return move(at, side, 2, pull);
	case 7: return move(at, side, 1, pull);
	case 8: return slide(at, side);
	case 10: return move(at, -down, 2, pull);
	case 11: return move(at, -down, 1, pull);
	case 12: return slide(at, -side);
	case 4: case 9: case 13: case 15: return flow(at);
	}
	return react(at, moment / wait * 2 + run / 14); // runs 0 and 14
}

void main() {
	ivec2 at = ivec2(gl_FragCoord.xy);
	Controls c = readControls();
	Cell cell = next(at, c);
	if (frame % RUNS == 0) {
		cell = draw(at, cell, c);
	}
	what = packWhat(cell);
	way = packWay(cell, roll(ivec2(0), frame).xy); // the same dice for all: what is equally fast stays so
}
