// How Lantern looks, without its HUD: the night, the moths, the hail, the
// lantern and its flare. The includer defines, before including this:
//   vec4 sceneObject(int i);  // i in 0..OBJECTS-1: x, y in units, kind, random
//   vec4 scenePlayer();       // x, y in units; z seconds since the flare
//   float sceneBlink();       // > 0 while hail passes through the lantern

#ifndef LANTERN_LOOK_GLSL
#define LANTERN_LOOK_GLSL

float lookHash(vec2 p) {
	return stRandom(p);
}

// The night: a sky, a few stars, hills.
vec3 lookSky(vec2 w, vec2 world, float t) {
	float h = w.y / world.y;
	vec3 c = mix(vec3(0.10, 0.06, 0.16), vec3(0.02, 0.03, 0.09), h);
	vec2 cell = floor(w * 40.0);
	float star = step(0.985, lookHash(cell));
	vec2 f = fract(w * 40.0) - 0.5;
	c += star * smoothstep(0.12, 0.0, length(f)) *
		(0.5 + 0.5 * sin(t * 2.0 + lookHash(cell + 3.0) * 30.0)) * vec3(0.8, 0.85, 1.0);
	float hill = 0.30 + 0.05 * sin(w.x * 5.0 + 1.0) + 0.03 * sin(w.x * 13.0);
	c = mix(c, vec3(0.03, 0.05, 0.06), smoothstep(hill + 0.004, hill - 0.004, w.y));
	return c;
}

// Everything at the point w (units of the short side); px is a pixel in units.
vec3 lookScene(vec2 w, vec2 world, float px, float t) {
	vec3 c = lookSky(w, world, t);
	vec4 player = scenePlayer();
	vec3 warm = vec3(1.0, 0.72, 0.32);

	// the lantern's light on the world
	float d = distance(w, player.xy);
	c += warm * 0.10 / (1.0 + 60.0 * d * d);

	for (int i = 0; i < OBJECTS; ++i) {
		vec4 o = sceneObject(i);
		vec2 q = w - o.xy;
		if (o.z == MOTH) {
			float flap = abs(sin(t * 18.0 + o.w * 20.0));
			vec2 wing = vec2(abs(q.x) - 0.016, q.y) / vec2(0.016, 0.012 * (0.3 + 0.7 * flap));
			float body = max(length(wing) - 1.0, 0.0) * 0.012;
			float m = smoothstep(px, 0.0, body);
			c = mix(c, vec3(0.95, 0.88, 0.70), m);
			c += vec3(1.0, 0.8, 0.5) * 0.004 / (dot(q, q) + 0.002) * 0.08;
		} else if (o.z == HAIL) {
			float r = length(q) - OBJECT_SIZE * 0.8;
			vec2 tail = vec2(q.x, max(q.y, 0.0) * 0.25);
			float streak = smoothstep(0.012, 0.0, length(tail)) * smoothstep(0.12, 0.0, q.y) * step(0.0, q.y);
			c += vec3(0.4, 0.6, 0.9) * streak * 0.35;
			c = mix(c, vec3(0.75, 0.88, 1.0), smoothstep(px, -px, r));
		}
	}

	// the lantern: a warm body in a halo, blinking while struck
	float blink = sceneBlink() > 0.0 ? step(0.5, fract(t * 8.0)) : 1.0;
	c += warm * blink * 0.06 / (0.002 + d * d) * 0.02;
	c = mix(c, vec3(1.0, 0.9, 0.6) * blink + c * (1.0 - blink),
		smoothstep(px, -px, d - LANTERN_SIZE * 0.6));

	// the flare: a ring that grows and fades
	if (player.z < FLARE_TIME * 2.0) {
		float r = FLARE_REACH * min(player.z / FLARE_TIME, 1.0);
		float fade = 1.0 - player.z / (FLARE_TIME * 2.0);
		c += warm * fade * smoothstep(0.02, 0.0, abs(d - r)) * 0.9;
	}
	return c;
}

#endif
