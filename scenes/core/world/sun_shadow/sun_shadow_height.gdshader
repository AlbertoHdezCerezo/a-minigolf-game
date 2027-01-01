// How high a thing that casts a shadow is, for SunShadowMap: 0 where the lowest height is, 1 where
// the reach ends. Written as two digits, in red and green. A texel with nothing on it stays 0.
//
// The renderer takes the colours to linear and back with two curves that do not quite match in
// the dark: bytes under 56 come back changed. So a digit goes from 0 to 191, written 63 higher.
// sun_shadow.gdshaderinc reads them.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

const float DIGITS = 192.0;
const float FIRST_BYTE = 63.0;

// The lowest height and the reach, in metres.
uniform highp vec2 heights;

varying highp float world_height;

void vertex() {
	world_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	highp float share = clamp((world_height - heights.x) / heights.y, 0.0, 1.0);
	highp float value = floor(share * (DIGITS * DIGITS - 1.0) + 0.5);
	highp float high = floor(value / DIGITS);
	ALBEDO = (vec3(high, value - high * DIGITS, 0.0) + FIRST_BYTE) / 255.0;
}
