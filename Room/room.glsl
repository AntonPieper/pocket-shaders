// The room: what is in it, what a ray meets, and how one looks into it.
// Change first: the things in meet(), their colours in paintOf().

const vec3 ROOM = vec3(1.0, 1.7, 2.2); // from its middle to its walls
const vec4 BALL = vec4(-0.4, -1.32, -0.75, 0.38); // middle and radius
const vec4 GLASS = vec4(0.42, -0.5, -0.6, 0.36);
const vec3 BLOCK = vec3(0.42, -1.28, -0.6); // under the glass ball
const vec3 BLOCK_SIZE = vec3(0.3, 0.42, 0.3); // middle to sides
const float LAMP_RADIUS = 0.12;

// The number of each thing.
const float WALLS = 1.0, MIRROR = 2.0, BLOCKS = 3.0, BALLS = 4.0, CRYSTAL = 5.0, LAMP = 6.0;

struct Seen {
	float thing; // its number; more if seen in the mirror or the glass
	vec3 at; // where
	vec3 normal; // which way its surface faces
	vec3 paint; // the part of the light it throws back
	float far; // how long the way was
};

// Random numbers (PCG), 0 to 1. Whole numbers need `highp int`: with
// fewer than 32 bits the same few numbers come again and again.
uint seed;
float random() {
	seed = seed * 747796405u + 2891336453u;
	uint word = ((seed >> ((seed >> 28u) + 4u)) ^ seed) * 277803737u;
	return float((word >> 22u) ^ word) / 4294967296.0;
}

// A random point on a ball of radius 1.
vec3 onBall() {
	float z = 2.0 * random() - 1.0, turn = 6.2831853 * random();
	return vec3(sqrt(1.0 - z * z) * vec2(cos(turn), sin(turn)), z);
}

// How far it is to a ball, or a lot.
float toBall(vec3 from, vec3 ray, vec4 ball) {
	vec3 way = from - ball.xyz;
	float b = dot(way, ray), under = b * b - dot(way, way) + ball.w * ball.w;
	float far = -b - sqrt(max(under, 0.0));
	return under > 0.0 && far > 0.0 ? far : 1e9;
}

// What a ray meets first: the thing's number, how far, its normal.
float meet(vec3 from, vec3 ray, vec3 lamp, out float far, out vec3 normal) {
	// The walls, from inside: the nearest of the three it runs towards.
	vec3 ahead = (sign(ray) * ROOM - from) / ray;
	far = min(ahead.x, min(ahead.y, ahead.z));
	normal = -sign(ray) * vec3(equal(ahead, vec3(far)));
	vec3 at = from + far * ray;
	float thing = normal.z > 0.5 && abs(at.x) < 0.75 && abs(at.y - 0.15) < 1.15 ? MIRROR : WALLS;

	// The block, from outside: the last of the three it enters.
	vec3 enter = (BLOCK - sign(ray) * BLOCK_SIZE - from) / ray;
	vec3 leave = (BLOCK + sign(ray) * BLOCK_SIZE - from) / ray;
	float near = max(enter.x, max(enter.y, enter.z));
	if (near > 0.0 && near < min(leave.x, min(leave.y, leave.z)) && near < far) {
		far = near;
		normal = -sign(ray) * vec3(equal(enter, vec3(near)));
		thing = BLOCKS;
	}
	vec4 balls[3] = vec4[3](BALL, GLASS, vec4(lamp, LAMP_RADIUS));
	for (int i = 0; i < 3; i++) {
		near = toBall(from, ray, balls[i]);
		if (near < far) {
			far = near;
			normal = (from + far * ray - balls[i].xyz) / balls[i].w;
			thing = BALLS + float(i);
		}
	}
	return thing;
}

vec3 paintOf(float thing, vec3 at, vec3 normal) {
	if (thing == LAMP) return vec3(16.0, 12.5, 9.0);
	if (thing == BLOCKS) return vec3(0.7, 0.68, 0.62);
	if (thing == BALLS) return vec3(0.85, 0.55, 0.12);
	if (normal.x > 0.5) return vec3(0.75, 0.1, 0.07); // the left wall
	if (normal.x < -0.5) return vec3(0.1, 0.35, 0.6); // the right one
	if (normal.y < 0.5) return vec3(0.78);
	vec2 tile = floor(at.xz * 4.0); // the floor
	return mod(tile.x + tile.y, 2.0) < 0.5 ? vec3(0.65, 0.6, 0.52) : vec3(0.28, 0.2, 0.15);
}

// What one sees along a ray: on through the mirror and the glass, up to
// the first thing that is neither.
Seen look(vec3 from, vec3 ray, vec3 lamp) {
	Seen seen = Seen(0.0, from, vec3(0.0), vec3(1.0), 0.0);
	float through = 0.0, far;
	for (int i = 0; i < 5; i++) {
		seen.thing = meet(seen.at, ray, lamp, far, seen.normal);
		seen.at += far * ray;
		seen.far += far;
		if (seen.thing == MIRROR) {
			ray = reflect(ray, seen.normal);
			seen.paint *= 0.9;
			through = 8.0;
		} else if (seen.thing == CRYSTAL) {
			// Bent on the way in, and by as much again on the way out.
			vec3 inside = refract(ray, seen.normal, 1.0 / 1.5);
			far = -2.0 * GLASS.w * dot(inside, seen.normal);
			seen.at += far * inside;
			seen.far += far;
			ray = -reflect(ray, inside);
			seen.paint *= vec3(0.9, 0.97, 0.94);
			through = 16.0;
		} else {
			break;
		}
		seen.at += 1e-3 * ray;
	}
	seen.paint *= paintOf(seen.thing, seen.at, seen.normal);
	seen.thing += through;
	return seen;
}

// The light of one path that arrives at a surface: at every stop what
// comes straight from the lamp, then on in a random direction, tinted by
// what it meets there.
vec3 path(Seen seen, vec3 lamp) {
	vec3 light = vec3(0.0), tint = vec3(1.0);
	for (int stop = 0; stop < 4; stop++) {
		vec3 from = seen.at + 1e-3 * seen.normal, normal;
		vec3 way = lamp + LAMP_RADIUS * onBall() - from;
		vec3 ray = normalize(way);
		float far, part = 1.0;
		float thing = meet(from, ray, lamp, far, normal);
		if (thing == CRYSTAL) { // its shadow is a pale one
			part = 0.6;
			from += (far - 2.0 * GLASS.w * dot(ray, normal) + 1e-3) * ray;
			thing = meet(from, ray, lamp, far, normal);
		}
		if (thing == LAMP) {
			light += tint * part * paintOf(LAMP, from, normal) * LAMP_RADIUS * LAMP_RADIUS
				* max(dot(ray, seen.normal), 0.0) / dot(way, way);
		}
		seen = look(seen.at + 1e-3 * seen.normal, normalize(seen.normal + onBall()), lamp);
		if (mod(seen.thing, 8.0) == LAMP) break; // counted above
		tint *= seen.paint;
	}
	return light;
}

// Where things lie for an eye: to its right, above it, and behind it.
mat3 eyeAxes(vec3 eye) {
	vec3 back = normalize(eye - vec3(0.0, -0.1, -1.0));
	vec3 right = normalize(vec3(back.z, 0.0, -back.x));
	return mat3(right, cross(back, right), back);
}
const float ZOOM = 1.45; // how far the picture is from the eye, its short side being 1

vec3 rayAt(vec2 pixel, vec2 size, vec3 eye) {
	return eyeAxes(eye) * normalize(vec3((pixel - 0.5 * size) / min(size.x, size.y), -ZOOM));
}

// The other way round: the pixel where an eye sees a point.
vec2 pixelOf(vec3 point, vec2 size, vec3 eye) {
	vec3 p = (point - eye) * eyeAxes(eye);
	return 0.5 * size - ZOOM * min(size.x, size.y) * p.xy / p.z;
}
