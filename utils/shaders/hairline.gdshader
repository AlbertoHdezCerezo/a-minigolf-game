// A line along the middle of its rect, as thin as it is told, also when that is less than a pixel:
// it is then as faint as the share of the pixel it covers, and never comes and goes (FRONT-01,
// RULE-07).
shader_type canvas_item;

// How thick the line is, and how high its rect, in the rect's own pixels.
uniform float thickness = 0.5;
uniform float height = 4.0;

void fragment() {
	float from_middle = (UV.y - 0.5) * height;
	float pixel = fwidth(UV.y) * height;
	float top = max(from_middle - pixel / 2.0, -thickness / 2.0);
	float foot = min(from_middle + pixel / 2.0, thickness / 2.0);
	COLOR.a *= clamp((foot - top) / pixel, 0.0, 1.0);
}
