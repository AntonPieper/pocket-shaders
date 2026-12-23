// What becomes of matter. The cells meet in pairs: each step a cell has one
// partner, and in four steps each of its neighbours was it once. Both look at
// the same two cells and throw the same dice, so both know what happens, and
// what one gives the other gets: heat and matter are never made or lost but
// where a rule says so.

// With whom a cell meets in a step.
ivec2 partner(ivec2 at, int step_) {
	ivec2 way = step_ % 2 == 0 ? ivec2(1, 0) : ivec2(0, 1);
	return ((step_ % 2 == 0 ? at.x : at.y) + step_ / 2) % 2 == 0 ? at + way : at - way;
}

// How a gas passes heat to a gas, and to what it streams along: roots, as in the table.
const float STIRS = 0.07, STREAMS = 0.125;

// Heat flows to where there is less. It goes over in portions that are whole
// kelvins for both; what is less than one, the dice decide.
void warm(inout Cell c, inout Cell b, vec4 mine, vec4 yours, float dice) {
	// A gas takes little heat, whatever it is.
	int takes = c.kind == GAS ? 1 : whole(mine.y), others = b.kind == GAS ? 1 : whole(yours.y), portion = max(takes, others);
	float conduct = min(mine.x, yours.x);
	if (conduct > 0.0 && (c.kind == GAS || b.kind == GAS)) {
		conduct = c.kind == b.kind ? STIRS : STREAMS;
	}
	float even = float(takes * others) / float(takes + others); // more would turn it round
	float flow = abs(float(b.heat - c.heat)) * min(48.0 * conduct * conduct, even);
	int much = int(flow / float(portion) + dice) * portion * sign(b.heat - c.heat);
	ivec2 next = ivec2(c.heat + much / takes, b.heat - much / others);
	if (all(greaterThanEqual(next, ivec2(0))) && all(lessThan(next, ivec2(4096)))) {
		c.heat = next.x;
		b.heat = next.y;
	}
}

// How a material moves when it is that hot.
int kindAt(int id, int heat) {
	vec4 states = about(id, STATES);
	int melts = two(states.xy), boils = two(states.zw), kind = kindOf(id);
	return boils > 0 && heat > boils ? GAS
		: melts > 0 && heat > melts || kind == GAS && boils > 0 ? LIQUID
		: kind == LIQUID && melts > 0 ? SOLID : kind;
}

// The cell as something else, or as itself but hotter.
Cell become(Cell c, int id, float gain, float most, float luck) {
	c.heat = clamp(c.heat + gainOf(gain), 0, max(c.heat, whole(most) * 16));
	if (id != c.id) {
		c.id = id;
		c.kind = kindAt(id, c.heat);
		c.data = 0;
		c.shade = int(luck * 16.0);
		c.press = 0.0;
	}
	return c;
}

// Melting and boiling take heat: a cell that is `over` its point falls back
// to it, and turns the more likely the more heat that was.
bool turns(inout Cell c, int point, float takes, float dice) {
	bool isTurned = dice * takes < float(abs(c.heat - point));
	c.heat = point;
	return isTurned;
}

// A change of one cell alone, from the row `row` of the table.
Cell changed(Cell c, int point, int row, vec4 dice) {
	vec4 change = about(c.id, row);
	int often = whole(change.x);
	vec4 heat = row == WHEN_HOT ? about(c.id, TAKES) : vec4(0.0, 0.0, 1.0, 128.0 / 255.0);
	int gain = gainOf(heat.w), most = whole(heat.z) * 16;
	if (gain > 0 && c.heat < most) { // it heats itself, and by that what is beside it, until it is gone
		c.heat = min(c.heat + gain / 4, most);
	}
	if (often > 128) {
		if (!turns(c, point, float(often - 128) * 16.0, dice.x)) {
			return c;
		}
	} else if (dice.x * 127.0 * 127.0 >= float(often * often)) {
		return c;
	}
	return become(c, whole(dice.y * float(whole(change.w)) < 1.0 ? change.z : change.y), heat.w, heat.z, dice.z);
}

// The number of a fresh charge; it counts down, and only near 0 the wire
// takes the next. It is fresh for four steps, one for each neighbour, and
// stays longer than that, so a charge runs on and never back.
int charge(int id) {
	return id == LAMP ? 60 : 12;
}

bool carries(Cell c, float wire) {
	return whole(wire) < 255 && c.heat >= whole(wire) * 16;
}

bool isCharged(Cell c) {
	return c.id == BATTERY || c.id == SPARK || c.data > charge(c.id) - 4;
}

void conduct(inout Cell c, Cell b, vec4 mine, vec4 yours) {
	c.data = max(c.data - 1, 0);
	bool isWrongWay = c.id == SILICON_P && b.id == SILICON_N; // a one-way street
	if (c.data > charge(c.id) - 12 || isWrongWay || !(carries(b, yours.z) || b.id == SPARK) || !isCharged(b)) {
		return;
	}
	c.data = charge(c.id);
	int warms = (whole(mine.w) - 128) * 4;
	int low = c.id == COOLER ? 90 : 0, high = c.id == HEATER ? 1300 : 4000;
	c.heat = clamp(c.heat + warms, min(c.heat, low), max(c.heat, high));
}

// What gives and takes without end, and what grows. True if that was all.
bool isServed(inout Cell c, Cell b, ivec2 way, vec4 dice) {
	if (b.id == EDGE && c.kind == GAS || b.id == DRAIN && c.kind != SOLID) {
		c = fresh(AIR, 0.0); // around the world there is fresh air
		return true;
	}
	if (c.id == SPRING && c.data == 0 && c.shade == 0 && b.kind != SOLID && b.id != AIR) {
		c.data = b.id & 63;
		c.shade = b.id >> 6;
	}
	if (b.id == SPRING && c.id == AIR && b.data + b.shade > 0 && dice.x < 0.2) {
		c = fresh(b.data | b.shade << 6, dice.y);
		return true;
	}
	return false;
}

// Does the plant `b`, that lies on the side `way` of the air at `at`, grow there?
bool grows(ivec2 at, ivec2 way, Cell b, vec4 dice) {
	if (b.data == 0 || way == -down || way != down && b.shade % 4 != 1 + way.x + way.y || dice.x > 0.05) {
		return false;
	}
	int others = 0;
	for (int i = 0; i < 9; ++i) {
		others += int(cellAt(at + ivec2(i % 3, i / 3) - 1).id == PLANT);
	}
	return others <= 2;
}

// A plant drinks what water is beside it. The sap climbs, and where it comes
// to the air it is the next piece: straight up, or aside in some places, but
// not where others are near.
void grow(inout Cell c, inout Cell b, ivec2 at, ivec2 way, vec4 dice) {
	bool isUp = way == down, isDown = way == -down; // does c lie above b?
	if (c.id == PLANT && b.id == PLANT) {
		int flows = isUp ? (b.data + 1) / 2 : isDown ? -(c.data + 1) / 2 : (b.data - c.data) / 2;
		if (max(c.data + flows, b.data - flows) < 64) {
			c.data += flows;
			b.data -= flows;
		}
	} else if (c.id == PLANT && (b.id == WATER && c.data < 56 && dice.x < 0.05)) {
		c.data += 8;
	} else if (b.id == PLANT && c.id == WATER && b.data < 56 && dice.x < 0.05) {
		c = become(c, AIR, 0.5, 1.0, 0.0);
	} else if (b.id == PLANT && c.id == AIR && grows(at, way, b, dice)) {
		c = become(c, PLANT, 0.5, 1.0, dice.z);
		c.speed = vec2(0.0);
	} else if (c.id == PLANT && b.id == AIR && grows(at + way, -way, c, dice)) {
		c.data -= 1;
	}
}

// Is the wall broken by the pressure? Inside it there is no air: ask where
// it is thin.
bool isBroken(ivec2 at, float strength, vec4 dice) {
	ivec2 from = clamp(at + ivec2(dice.xy * 9.0) - 4, ivec2(0), ivec2(CELLS) - 1);
	vec4 there = texelFetch(air, from / 4, 0);
	return there != vec4(0.0) && pressureOf(there) > STORM * strength * (0.7 + dice.z);
}

Cell react(ivec2 at, int step_) {
	ivec2 to = partner(at, step_);
	Cell c = cellAt(at), b = cellAt(to);
	vec4 both = roll(min(at, to), frame), own = roll(at + 4096, frame);
	vec4 mine = about(c.id, HEAT), yours = about(b.id, HEAT);

	if (isServed(c, b, to - at, both)) {
		return c;
	}
	warm(c, b, mine, yours, both.x);
	if (c.id == PLANT || b.id == PLANT) {
		grow(c, b, at, to - at, both.zwxy);
	}

	// The two of them
	vec4 rule = texelFetch(pairs, ivec2(c.id, b.id), 0);
	int code = whole(rule.x);
	bool isHot = (code > 127 ? c.heat : b.heat) >= whole(rule.y) * 16;
	bool isRight = c.id != b.id || carries(c, mine.z) && carries(b, yours.z) && (isCharged(c) || isCharged(b));
	if (isHot && isRight && both.y < rule.z * rule.z) {
		bool isSecond = c.id == b.id && any(lessThan(to, at));
		vec4 rest = texelFetch(pairs, ivec2(c.id + 100, b.id), 0);
		int id = isSecond ? whole(rest.w) : code & 127;
		return become(c, (isSecond || c.id != b.id) && own.x * float(whole(rest.y)) < 1.0 ? whole(rest.x) : id, rule.w, rest.z, own.y);
	}

	// They change places: gases mix, and so does what mixes with water.
	bool isMixed = c.kind == GAS ? b.kind == GAS && both.z < 0.5
		: about(c.id, START).w * about(b.id, START).w > 0.0 && both.z < 0.3;
	if (isMixed && c.id != b.id) {
		return b;
	}

	// It alone
	vec4 limits = about(c.id, LIMITS), states = about(c.id, STATES), stress = about(c.id, BREAK);
	int above = two(limits.xy), below = two(limits.zw), melts = two(states.xy), boils = two(states.zw);
	if (stress.x > 0.0 && c.kind >= kindOf(c.id) && isBroken(at, stress.x, own)) {
		return become(c, whole(stress.y), stress.z, 1.0, own.w);
	}
	if (c.heat > above) {
		return changed(c, above, WHEN_HOT, own);
	}
	bool canSet = c.kind != LIQUID || b.kind == SOLID; // only on something that stays, else drops would hang in the air
	if (c.heat < below && canSet) {
		return changed(c, below, WHEN_COLD, own);
	}
	if (boils > 0) {
		float takes = about(c.id, TAKES).y * 4080.0;
		if (c.kind != GAS && c.heat > boils && turns(c, boils, takes, own.x)) {
			c.kind = GAS;
		} else if (c.kind == GAS && c.heat < boils - 5 && turns(c, boils - 5, takes, own.x)) {
			c.kind = LIQUID;
		}
	}
	if (melts > 0) {
		float takes = about(c.id, TAKES).x * 4080.0;
		if (c.kind >= POWDER && c.heat > melts && turns(c, melts, takes, own.x)) {
			c.kind = LIQUID;
		} else if (c.kind == LIQUID && c.heat < melts - 5 && canSet && turns(c, melts - 5, takes, own.x)) {
			c.kind = SOLID;
		}
	}

	if (c.id != BATTERY && carries(c, mine.z)) {
		conduct(c, b, mine, yours);
	}
	return c;
}
