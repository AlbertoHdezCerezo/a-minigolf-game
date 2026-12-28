// Dotted paper, for the background of a print: small round dots on a square grid (FRONT-06).
shader_type canvas_item;

// The size of what it is drawn on, how far apart the dots are, where the first one is and how
// large they are, in design pixels.
uniform vec2 size = vec2(100.0);
uniform float spacing = 16.0;
uniform vec2 first = vec2(14.0, 16.0);
uniform float radius = 0.95;
uniform vec4 dot_color : source_color = vec4(0.0, 0.0, 0.0, 0.2);

void fragment() {
	vec2 at = UV * size;
	vec2 from_dot = mod(at - first + spacing / 2.0, spacing) - spacing / 2.0;
	float edge = length(from_dot) - radius;
	float covered = clamp(0.5 - edge / fwidth(at.y), 0.0, 1.0);
	COLOR = mix(COLOR, vec4(dot_color.rgb, 1.0), covered * dot_color.a);
}
