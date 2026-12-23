// The dark glass of a window over the editor: what is behind the window shows through it
// blurred, under a tint. The blur is a cheap one: a few looks at a small copy of the screen.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.031, 0.031, 0.047, 0.55);
// How far the blur reaches, in the units the window is laid out in.
uniform float blur = 28.0;

// Where a pixel is on the glass, in the units the window is laid out in.
varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	// How far apart the looks are, in pixels of the screen, and the copy of the screen whose
	// pixels are about that large. A little more than the blur's reach: nine looks spread
	// that far blur about as much as a true blur of that reach.
	float reach = 1.25 * blur / max(fwidth(place.x), 0.0001);
	float copy = max(log2(reach), 0.0);
	vec3 behind = vec3(0.0);
	float weights = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 step = vec2(float(x), float(y));
			float weight = exp(-0.5 * dot(step, step));
			vec2 at = SCREEN_UV + step * reach * SCREEN_PIXEL_SIZE;
			behind += textureLod(screen, at, copy).rgb * weight;
			weights += weight;
		}
	}
	COLOR = vec4(mix(behind / weights, tint.rgb, tint.a), COLOR.a);
}
