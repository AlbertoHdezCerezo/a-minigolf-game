// Uncovers words from their top down, along a soft edge (FRONT-01).
shader_type canvas_item;

// How far down the edge is, and how soft, in the words' own pixels.
uniform float edge = 0.0;
uniform float softness = 1.0;

varying float down;

void vertex() {
	down = VERTEX.y;
}

void fragment() {
	COLOR.a *= 1.0 - smoothstep(edge - softness, edge, down);
}
