// What lies under the water: its colour, flat. The reflection is drawn on it and the
// surface over both.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

global uniform vec4 water_color : source_color;

void fragment() {
	ALBEDO = water_color.rgb;
}
