#version 300 es
precision highp float;

#pragma se draw points vertices=1135 blend=add
#pragma se input "depth.frag"
uniform highp sampler2D depths;
flat out float number;

void main() {
	int all = textureSize(depths, 0).x, behind = 0;
	float mine = texelFetch(depths, ivec2(gl_VertexID, 0), 0).r;
	for (int i = 0; i < all; ++i) {
		float other = texelFetch(depths, ivec2(i, 0), 0).r;
		if (other < mine || (other == mine && i < gl_VertexID)) ++behind;
	}
	number = float(gl_VertexID);
	gl_Position = vec4((2.0 * float(behind) + 1.0) / float(all) - 1.0, 0.0, 0.0, 1.0);
	gl_PointSize = 1.0;
}
