// What the fingers do to the world.

float toLine(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return distance(p, a + d * clamp(dot(p - a, d) / max(dot(d, d), 1e-4), 0.0, 1.0));
}

Cell draw(ivec2 at, Cell here, Controls c) {
	// The brush keeps its size on the screen, under the finger: who comes
	// closer draws finer.
	vec4 stroke = strokeOf();
	float reach = max(c.size / c.view.scale, stroke.xy == stroke.zw ? 0.0 : 0.5); // a line has no gaps
	bool touched = (c.hand == STROKES || c.hand == LEAVES) && !c.over
		&& (toLine(vec2(at) + 0.5, stroke.xy, stroke.zw) < reach || at == ivec2(floor(stroke.xy)));
	if (!touched || c.tool == INSPECTS) {
		return here;
	}
	if (c.tool == ERASES) {
		return fresh(AIR, 0.0);
	}
	int id = c.material;
	vec4 dice = roll(at, frame + 7);
	if (id == WARM || id == CHILL) {
		here.heat = clamp(here.heat + (id == WARM ? 25 : -12), 40, 3000);
		return here;
	}
	if ((id == SPARK || id == FIRE) && here.id != AIR) {
		if (id == SPARK && about(here.id, HEAT).z > 0.0 && here.id != BATTERY) {
			here.data = charge(here.id);
		} else if (about(here.id, BURN).x > 0.0) {
			here.lit = true;
		}
		return here;
	}
	// Loose matter trickles into what is free, a solid takes any place
	// that is not solid already.
	vec4 body = about(id, BODY), old = about(here.id, BODY);
	bool fits = isSolid(body) ? !isSolid(old) : isGas(old) && here.id != id;
	float often = isSolid(body) ? 1.0 : isPowder(body) ? 0.12 : isLiquid(body) ? 0.45 : 0.25;
	if (fits && dice.x < often) {
		return fresh(id, dice.y);
	}
	return here;
}
