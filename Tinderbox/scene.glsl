// The world of the Demo, in units from the left end of its floor. It lives
// by itself: a kettle that boils on a battery, lamps on another, a fall that
// waters a garden, and a fuse that burns towards some dynamite.

// Is p on the line from a to b, `thick` to each side? A line has two
// cells at least, so that a charge finds its way along a slant.
const float UNIT = 400.0 / CELLS.x; // to a cell
const int FLOOR = 3; // cells

bool on(vec2 p, vec2 a, vec2 b, float thick) {
	return toLine(p, a, b) < max(thick, UNIT);
}

bool inside(vec2 p, vec2 low, vec2 high) {
	return all(greaterThan(p, low)) && all(lessThan(p, high));
}

bool isFloor(ivec2 at) {
	return at.y < FLOOR;
}

Cell scene(ivec2 at) {
	if (isFloor(at)) {
		return fresh(STONE, roll(at, 1).y);
	}
	vec2 p = (vec2(at - ivec2(0, FLOOR)) + 0.5) * UNIT;
	vec2 size = (CELLS - vec2(0.0, FLOOR)) * UNIT;
	vec4 dice = roll(at, 1);
	int id = AIR;

	// The kettle: glass with a bottom of steel on a heater. The battery hangs
	// at the wall, far from it: near the heater it would burst.
	vec2 k = p - vec2(0.27 * size.x, 0.0);
	if (inside(k, vec2(-56.0, 46.0), vec2(56.0, 130.0))) id = GLASS;
	if (inside(k, vec2(-50.0, 52.0), vec2(50.0, 131.0))) id = k.y < 104.0 ? WATER : AIR;
	if (inside(k, vec2(-50.0, 46.0), vec2(50.0, 52.0))) id = STEEL;
	if (inside(k, vec2(-46.0, 36.0), vec2(46.0, 46.0))) id = HEATER;
	if (inside(k, vec2(-56.0, 0.0), vec2(-46.0, 46.0)) || inside(k, vec2(46.0, 0.0), vec2(56.0, 46.0))) id = STONE;
	if (inside(k, vec2(-56.0, 130.0), vec2(-38.0, 140.0))) id = GLASS;
	if (inside(k, vec2(-50.0, 128.0), vec2(-40.0, 132.0))) id = SPRING;
	vec2 wall = vec2(9.0 - 0.27 * size.x, 8.0);
	if (on(k, wall, vec2(wall.x, 60.0), 2.2) || on(k, wall, vec2(0.0, 8.0), 2.2) || on(k, vec2(0.0, 8.0), vec2(0.0, 36.0), 2.5)) id = COPPER;
	if (inside(p, vec2(0.0, 60.0), vec2(20.0, 104.0))) id = BATTERY;

	// The lamps, on a wire that hangs from wall to wall, fed in the middle: a
	// battery hangs below, and a switch between. The wire starts with no charge:
	// charges set into it circle for ever, and no switch stops them.
	vec2 h = p - vec2(0.5 * size.x, size.y - 133.0); // from where the wire hangs lowest
	if (inside(h, vec2(-12.0, -92.0), vec2(12.0, -72.0))) id = BATTERY;
	if (on(h, vec2(0.0, -72.0), vec2(0.0, -4.0), 2.2)) id = COPPER;
	if (inside(h, vec2(-13.0, -52.0), vec2(13.0, -30.0))) id = SWITCH;
	float x = p.x / size.x;
	float wire = size.y - 96.0 - 150.0 * x * (1.0 - x); // clear of the app's line
	if (abs(p.y - wire) < max(2.2, UNIT)) {
		id = COPPER;
	}
	float lamp = (fract(x * 5.0) - 0.5) * size.x / 5.0;
	if (distance(vec2(lamp, p.y), vec2(0.0, wire - 9.0)) < 8.5) id = LAMP;

	// The garden: a pond between sandy banks, fed by a spring on a ledge.
	vec2 g = p - vec2(0.74 * size.x, 0.0);
	float ground = 34.0 + 26.0 * smoothstep(34.0, 80.0, abs(g.x - 4.0)) + 4.0 * sin(0.13 * p.x);
	if (g.x > -0.24 * size.x) {
		if (p.y < ground - 12.0) id = STONE;
		else if (p.y < ground) id = SAND;
		else if (p.y < 56.0) id = WATER;
		else if (p.y < ground + 2.0 * UNIT && abs(g.x) > 50.0 && dice.x < 0.2) id = SEED;
	}
	else if (g.x > -0.24 * size.x - 14.0 && p.y < 6.0) id = DRAIN;
	vec2 l = p - vec2(size.x, 0.52 * size.y);
	if (on(l, vec2(0.0, 6.0), vec2(-86.0, -4.0), 5.0)) id = STONE;
	if (inside(l, vec2(-24.0, 14.0), vec2(-12.0, 24.0))) id = SPRING;
	if (on(l, vec2(-134.0, -0.18 * size.y), vec2(-64.0, -0.18 * size.y - 8.0), 4.0)) id = STONE; // and a second one, that leads it back
	if (inside(p - vec2(size.x, 58.0), vec2(-8.0, 0.0), vec2(0.0, 8.0))) id = DRAIN;

	// The dynamite, on a shelf under sand, and its fuse.
	vec2 d = p - vec2(5.0, 0.28 * size.y);
	float shelf = min(0.46 * size.x, 200.0);
	if (inside(d, vec2(6.2, -7.0), vec2(shelf, 0.0))) id = STONE;
	if (inside(d, vec2(8.0, 0.0), vec2(shelf - 40.0, 36.0 - 0.14 * abs(d.x - 40.0)))) id = SAND;
	if (inside(d, vec2(12.0, 0.0), vec2(42.0, 28.0))) id = TNT;
	if (inside(d, vec2(42.0, 0.0), vec2(74.0, 16.0))) id = GUNPOWDER;
	bool isFuse = on(d, vec2(70.0, 8.0), vec2(shelf - 24.0, 8.0), 2.2) || on(d, vec2(shelf - 24.0, 8.0), vec2(shelf - 24.0, 52.0), 2.2)
		|| on(d, vec2(shelf - 24.0, 52.0), vec2(20.0, 52.0), 2.2);
	if (isFuse) id = FUSE;

	Cell cell = fresh(id, dice.y);
	if (id == SPRING) cell.data = WATER;
	if (isFuse && distance(d, vec2(20.0, 52.0)) < 4.0) cell.heat = 700;
	if (id == WATER && k.x < 60.0) cell.heat = 372; // the kettle is nearly there
	return cell;
}
