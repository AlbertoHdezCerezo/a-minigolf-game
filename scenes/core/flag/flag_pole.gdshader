// The flag's pole in its own colour, bright whichever way it faces, fading into the fog like the
// rest of the hole (ART-01, SCN-06). The pole is not one of the biome's colours: like the ball,
// it carries its own.
shader_type spatial;
render_mode unshaded;

#include "res://scenes/core/biome/painted_light.gdshaderinc"

uniform vec4 pole_color : source_color = vec4(1.0);

void fragment() {
	float world_height = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	vec3 color = pole_color.rgb * ambient_top_tint.rgb;
	ALBEDO = into_fog(color, fog_amount(world_height), SCREEN_UV);
}
