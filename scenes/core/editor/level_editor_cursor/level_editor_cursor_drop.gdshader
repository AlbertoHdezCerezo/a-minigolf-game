// A dashed line of the level editor's cursor, straight down from a corner of the tile to what
// is below. Drawn on a mesh one unit wide that goes one unit down, as long as LevelEditorCursor
// stretches it. It looks as wide at any zoom. EDIT-04.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// How far towards the camera the line is, in metres, so the corner of a block it runs along
// does not hide it.
const float CLEARANCE = 0.01;

uniform vec4 color : source_color = vec4(1.0);
// In pixels of the screen.
uniform float width = 1.5;
// A dash and the gap after it, in metres, and how much of them is the dash.
uniform float dash_length = 0.02;
uniform float dash_share = 0.55;

// How far down the line the fragment is, in metres.
varying float down;

void vertex() {
	down = -VERTEX.y * length(MODEL_MATRIX[1].xyz);
	vec4 place = MODELVIEW_MATRIX * vec4(0.0, VERTEX.y, 0.0, 1.0);
	place.z += CLEARANCE;
	POSITION = PROJECTION_MATRIX * place;
	// Straight down in the world is straight down on the screen.
	POSITION.x += VERTEX.x * width * 2.0 / VIEWPORT_SIZE.x * POSITION.w;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = fract(down / dash_length) < dash_share ? color.a : 0.0;
}
