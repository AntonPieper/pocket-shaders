#version 300 es
precision highp float;

// The light as it is shown: the last that light.frag has finished.
#pragma se target size=224x288 fps=60

#pragma se input "lamp.frag" frame=previous
uniform sampler2D before;
#pragma se input "light.frag"
uniform sampler2D rays;

out vec4 pixel;

void main() {
	ivec2 at = ivec2(gl_FragCoord.xy);
	vec4 now = texelFetch(rays, at, 0);
	pixel = now.a > 0.5 ? now : texelFetch(before, at, 0);
}
