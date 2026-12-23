// How matter moves. Every cell has a speed. A frame is cut into runs, and a
// run carries everything that heads one way by one stride: 4, 2 and 1 cells
// down make every fall of up to 7 cells, and so for the other ways.
//
// What lies in line and heads the same way moves as one, like the wagons of
// a train, and what was before the train takes the place behind it. Both
// ends look at the same cells and come to the same result, so nothing is
// ever made or lost.

const float PULL = 0.1; // the weight, in cells a frame, faster every frame

ivec2 down; // the way that is most downwards, for all cells

// The hotter a gas, the lighter. The vapour of a metal is a gas too. In whole
// numbers, so that all who compare two cells find the same.
float weightOf(Cell c) {
	vec4 body = about(c.id, BODY);
	return c.kind == GAS ? float((isGas(body) ? whole(body.y) : 20) * 293 * 64 / max(c.heat, 60)) / 16320.0 : isGas(body) ? 5.0 * body.y : body.y; // a gas that became a liquid
}

float runny(Cell c) {
	return about(c.id, BODY).z;
}

float along(vec2 speed, ivec2 way) {
	return dot(speed, vec2(way));
}

float along(Cell c, ivec2 way) {
	return along(c.speed, way);
}

// How many cells it goes this frame along `way`. The same luck for all, so
// that what is equally fast stays together.
int strides(Cell c, ivec2 way) {
	bool isAcross = way != down && way != -down; // right and left take turns
	float v = along(c, way) * (isAcross ? 2.0 : 1.0);
	return v < (c.kind == POWDER ? 0.03 : c.kind == LIQUID && way == -down ? 0.2 : 0.15) ? 0 : // a pool at rest does not simmer
		 min(int(v + fract(float(frame / RUNS % 10946) * 0.618034)), way == -down ? 3 : 7);
}

bool heads(Cell c, ivec2 way, int stride) {
	return c.kind != SOLID && (strides(c, way) & stride) != 0;
}

// Can `a` take the place of `b`, going `way`? In a liquid the heavier goes
// down and the lighter up.
bool passes(Cell a, Cell b, ivec2 way) {
	if (b.kind >= POWDER) {
		return false;
	}
	if (b.kind == GAS && a.kind != GAS) {
		return true;
	}
	if (a.kind == GAS && b.kind == LIQUID) {
		return way == -down;
	}
	float more = weightOf(a) - weightOf(b);
	return b.kind == GAS || way != down && way != -down ? more != 0.0 : way == down ? more > 0.0 : more < 0.0;
}

// Is the way from `at` to the next stride free of what one cannot jump?
bool isOpen(ivec2 at, ivec2 way, int stride) {
	for (int i = 1; i < stride; ++i) {
		Cell c = cellAt(at + way * i);
		if (c.kind != GAS && !heads(c, way, stride)) {
			return false;
		}
	}
	return true;
}

// Can `a`, the first of a train, go where `b` is? Only the short stride
// goes through a liquid.
bool leads(Cell a, Cell b, ivec2 way, int stride) {
	return (stride == 1 || b.kind == GAS) && passes(a, b, way);
}

// Where the matter that is at `at` after the run came from.
ivec2 cameFrom(ivec2 at, Cell me, ivec2 way, int stride) {
	if (me.kind == SOLID) {
		return at;
	}
	ivec2 hop = way * stride;
	// How long a train can be: not the same in every line, or one saw where it ends.
	int most = 8 + int(8.0 * roll(at * ivec2(abs(way.yx)), frame).x);
	int ahead = 0; // how far before me the train ends
	if (heads(me, way, stride)) {
		Cell last = me;
		for (int i = 1; i <= most && ahead == 0; ++i) {
			ivec2 to = at + hop * i;
			Cell next = cellAt(to);
			if (!isOpen(to - hop, way, stride)) {
				return at;
			}
			if (heads(next, way, stride)) {
				last = next;
			} else if (leads(last, next, way, stride)) {
				ahead = i;
			} else {
				return at;
			}
		}
		if (ahead == 0) {
			return at;
		}
	}
	// I leave, or I am what lies before a train: does one follow?
	ivec2 from = at - hop;
	Cell next = cellAt(from);
	if (ahead < most && heads(next, way, stride) && isOpen(from, way, stride) && (ahead > 0 || leads(next, me, way, stride))) {
		return from;
	}
	return at + hop * ahead;
}

// Powder and liquid that rest on something slip off it, down to the side
// `way`, if there is room. Powder that is not runny stays in some places, so
// that its heap is steep.
bool canSlip(ivec2 at, ivec2 way) {
	Cell c = cellAt(at), b = cellAt(at + down);
	if (c.kind == SOLID || c.kind == GAS || along(b, down) > 2.0 // the ground falls too
		|| c.kind == POWDER && roll(at, 11).x > 1.6 * runny(c)) {
		return false;
	}
	return !passes(c, b, down) && passes(c, cellAt(at + way), way) && passes(c, cellAt(at + way + down), down);
}

// Two that slip one after the other would meet: the lower goes first.
bool slips(ivec2 at, ivec2 way) {
	return canSlip(at, way) && !canSlip(at + way + down, way);
}

Cell slide(ivec2 at, ivec2 way) {
	if (slips(at, way)) {
		return cellAt(at + way + down);
	}
	ivec2 from = at - way - down;
	if (!slips(from, way)) {
		return cellAt(at);
	}
	Cell c = cellAt(from);
	c.speed = 0.5 * c.speed + 0.7 * vec2(way) + 0.5 * vec2(down);
	return c;
}

// The wind, and in z the pressure of the air there.
const float WEIGHS = 3.0; // a pressure of the air of 1, as press of a liquid
vec3 skyAt(ivec2 at) {
	vec4 sky = isRoom(at) ? texelFetch(air, at / 4, 0) : vec4(0.0);
	return sky == vec4(0.0) ? vec3(0.0) : vec3(windOf(sky), pressureOf(sky));
}

// The liquids: where they are squeezed the press rises, and they go from
// where it is high to where it is low. So a flood spreads, a jet leaves a
// deep hole faster, and vessels that are connected stand equally high.
Cell flow(ivec2 at) {
	Cell c = cellAt(at);
	if (c.kind != LIQUID) {
		return c;
	}
	float weight = weightOf(c) * 2.55; // water has 1
	vec4 press, speed; // right, left, above, below
	ivec4 kinds; // of the four beside it
	vec2 all = vec2(0.0);
	for (int i = 0; i < 4; ++i) {
		ivec2 way = i < 2 ? ivec2(1 - 2 * i, 0) : ivec2(0, 5 - 2 * i);
		Cell b = cellAt(at + way);
		kinds[i] = b.kind;
		// A gap of one cell is not the end of the liquid.
		bool isEnd = b.kind == GAS && cellAt(at + 2 * way).kind != LIQUID;
		press[i] = b.kind == LIQUID ? b.press : isEnd ? WEIGHS * skyAt(at + 2 * way).z : c.press;
		speed[i] = b.kind >= POWDER ? 0.0 : along(b.kind == LIQUID ? b.speed : c.speed, abs(way));
		all += b.id == c.id ? b.speed : c.speed;
	}
	c.press = mix(c.press, 0.25 * dot(press, vec4(1.0)), 0.5) - 0.25 * weight * (speed.x - speed.y + speed.z - speed.w);
	bvec4 bare = equal(kinds, ivec4(GAS));
	if (!(bare.x && bare.y)) {
		c.speed = mix(c.speed, 0.25 * all, mix(0.7, 0.4, runny(c)));
	}
	c.speed -= 0.25 / weight * vec2(press.x - press.y, press.z - press.w);
	// What is thick is slow where it is held, not where it falls: there is no
	// press then. Slow water comes to rest.
	float thick = 1.0 - 0.1 * clamp(0.3 * c.press, 0.0, 1.0);
	c.speed *= mix(thick, length(c.speed) < 0.3 ? 0.98 : 1.0, runny(c));
	float fall = along(c, down);
	int to = down.x > 0 ? 0 : down.x < 0 ? 1 : down.y > 0 ? 2 : 3;
	int under = kinds[to], over = kinds[to ^ 1];
	if (abs(fall) < 0.2 && under == GAS && over == LIQUID) { // a bubble rises
		c.speed += vec2(down) * (2.0 * runny(c) - fall);
	}
	// The last step of a surface runs off along it, until it falls or meets another.
	ivec2 side = abs(down.yx);
	bool right = kinds[(to ^ 2) & 2] == GAS, left = kinds[(to ^ 2) & 2 | 1] == GAS;
	if (over == GAS && under == LIQUID && left != right && roll(at, frame).x < 0.03) {
		c.speed += vec2(side) * ((right ? 1.5 : -1.5) * runny(c) - along(c, side));
	}
	return c;
}

// Does it float up through a liquid?
bool rises(Cell c, ivec2 at) {
	Cell above = cellAt(at - down);
	return above.kind == LIQUID && passes(c, above, -down);
}

// The weight, the wind and what brakes: once a frame. `b` lies below.
void push(inout Cell c, Cell b, ivec2 at, vec2 pull, vec4 dice) {
	vec2 wind = 3.0 * skyAt(at).xy;
	float weight = weightOf(c) * 255.0;
	if (c.kind == GAS) {
		float lift = 8.0 * (AIR_WEIGHT - weight) / AIR_WEIGHT;
		c.speed = mix(c.speed, wind - pull * lift + (dice.xy - 0.5) * (1.5 + 4.0 * vec2(abs(down.yx))), 0.25);
		return;
	}
	if (b.kind != LIQUID && rises(c, at)) {
		b = cellAt(at - down); // it lies on the ground and floats up
	}
	bool isDeep = b.kind == LIQUID && c.kind == POWDER;
	float light = 60.0 / weight;
	float drag = min(0.05 * light * light * light, 0.2) * (1.0 + dot(wind, wind));
	c.speed = mix(c.speed, wind, min(drag, 0.5));
	c.speed += PULL * pull * (isDeep ? 1.0 - weightOf(b) * 255.0 / weight : 1.0);
	if (isDeep) {
		c.speed *= 0.9;
	}
}

// Powder stopped by what lies below: a part of the fall goes to the sides.
void land(inout Cell c, Cell b, vec4 dice) {
	float fall = along(c, down);
	float ahead = b.kind == POWDER ? max(along(b, down), 0.0) : 0.0;
	vec2 beside = c.speed - fall * vec2(down);
	if (ahead > 0.0) {
		// It runs into something slower: off to a side, or all would queue in a pillar.
		beside += vec2(-down.yx) * (dice.x - 0.5) * max(fall - ahead - 0.2, 0.0);
		fall = min(fall, ahead) + PULL;
	} else if (fall > 0.6) {
		beside += vec2(-down.yx) * sign(dice.x - 0.5) * fall * 0.35 * dice.y * runny(c);
		fall *= -0.12 * dice.z;
	} else if (fall >= 0.0) {
		fall = 0.0;
		vec2 his = b.speed - along(b, down) * vec2(down); // it rubs on what lies below
		beside = mix(his, beside, 0.75 * runny(c));
	}
	c.speed = beside + fall * vec2(down);
}

// When the ground of a heap goes, the whole heap goes with it.
void follow(inout Cell c, ivec2 at, int stride) {
	if (c.kind != POWDER) {
		return;
	}
	float mine = along(c, down), more = along(cellAt(at + down * stride), down) - mine;
	if (more < 0.05 || mine < 0.0) { // or it is on its way up
		return;
	}
	for (int i = 1; i <= stride; ++i) {
		if (cellAt(at + down * i).kind != POWDER) {
			return;
		}
	}
	c.speed += more * vec2(down);
}

Cell move(ivec2 at, ivec2 way, int stride, vec2 pull) {
	Cell me = cellAt(at);
	ivec2 from = cameFrom(at, me, way, stride);
	Cell c = cellAt(from);
	if (c.id == AIR || c.kind == SOLID) {
		return c;
	}
	bool stays = from == at;
	if (way == down) {
		if (stays) {
			follow(c, at, stride);
		}
		if (stride == 1) {
			Cell b = cellAt(at + down);
			if (stays && c.kind == POWDER && !passes(c, b, down) && !rises(c, at)) {
				land(c, b, roll(at, frame));
			} else {
				push(c, b, at, pull, roll(at + 4096, frame));
			}
		}
	} else if (stays && stride == 1) {
		Cell next = cellAt(at + way);
		float more = along(c, way) - max(along(next, way), 0.0);
		if (more > 0.0 && c.kind != GAS && next.kind >= POWDER) { // it hits something slower
			c.speed -= vec2(way) * more * (c.kind == LIQUID ? 1.3 : 1.0);
		}
	}
	return c;
}
