// The direction arrow: a shaft and a head, from the left edge of the quad along its local X.
// A length shorter than the head shrinks the head with it, so the arrow can pop in from
// nothing. ShotHudDirectionArrow sets the parameters (SHOT-05, ARC-13).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

#include "res://scenes/core/shot_hud/shot_hud_part.gdshaderinc"

// From the arrow's start to its tip.
uniform float arrow_length = 0.1;
uniform float shaft_width = 0.008;
// The head's width and length.
uniform vec2 head_size = vec2(0.03, 0.03);

void vertex() {
	POSITION = in_front_of_everything(
			PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), IN_SHADOW_PASS);
}

void fragment() {
	vec2 at = plane_position(UV);
	float along = at.x + size.x * 0.5;
	float across = abs(at.y);
	float head_length = min(head_size.y, arrow_length);
	float head_width = head_size.x * head_length / max(head_size.y, 0.0001);
	float head_start = arrow_length - head_length;
	float to_shaft = max(across - shaft_width * 0.5, along - head_start);
	float head_half = head_width * 0.5 * (arrow_length - along) / max(head_length, 0.0001);
	float to_head = max(across - head_half, head_start - along);
	ALBEDO = color.rgb;
	ALPHA = drawn_alpha(
			color.a * opacity * armed * max(coverage(to_shaft), coverage(to_head)),
			IN_SHADOW_PASS);
}
