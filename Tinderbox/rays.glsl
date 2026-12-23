// How light is kept in a pixel, and how it goes through the world.

const float DENSE = 2.5; // what a wall swallows, a cell
const float POWER = 5.0; // a lamp lights more than it dazzles
const float GLARE = 15.0; // the most light a cell gives
const float BRIGHT = 12.0; // the most light there is at a place

// Less than one step of 8 bits, another for each pixel: it hides the steps.
float grain8() {
	return (fract(52.98 * fract(dot(gl_FragCoord.xy, vec2(0.0671, 0.00584)))) - 0.5) / 255.0;
}

// The roots, as 8 bits are coarse in the dark.
vec4 packLight(vec3 light) {
	return vec4(sqrt(min(light / BRIGHT, 1.0)) + grain8(), 1.0);
}

vec3 lightOf(vec4 pixel) {
	return pixel.rgb * pixel.rgb * BRIGHT;
}

// What shines covers its own colour. What is brighter than the screen keeps
// its hue at first, and goes white the brighter it is.
vec3 soft(vec3 rgb, vec3 own) {
	rgb = rgb * (1.0 - min(2.0 * max(own.r, own.g), 1.0)) + own;
	float most = max(max(rgb.r, rgb.g), max(rgb.b, 0.7));
	float shown = 0.7 + 0.3 * (1.0 - exp((0.7 - most) / 0.3));
	return mix(rgb * shown / most, min(rgb, 1.0), clamp(0.5 * (most - 0.7), 0.15, 0.85)) + grain8();
}

// As an eye gets used to the dark: what is dim is seen brighter.
vec3 seen(vec3 light) {
	return pow(light, vec3(0.85)) * pow(max(max(light.r, light.g), max(light.b, 1e-3)), -0.2);
}
