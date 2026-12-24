// What a splash throws up: the colour of the foam, flat.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

global uniform vec4 water_foam_color : source_color;

void fragment() {
	ALBEDO = water_foam_color.rgb;
}
