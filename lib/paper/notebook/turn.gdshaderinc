// A cover turning over the wire of its notebook, and what is stuck to it (FRONT-02, FRONT-06).
// The wire is the notebook's origin; the cover hangs from it.

const int STEPS = 32;

// Whether the thing turns with the cover. The page does not, but reads how far the cover has.
uniform bool turns = false;
// How far the cover has turned: 0 it lies closed, 1 it lies behind the pages.
uniform float turned = 0.0;
uniform float cover_length = 1.0;
// How much it bends on its way.
uniform float turn_bend = 0.42;
// How high it lies when closed, and when it lies behind.
uniform float closed_height = 0.8;
uniform float behind_height = -37.0;
// The middle of the thing on the cover: across, up from the wire, and how high it lies on it.
uniform vec3 cover_place = vec3(0.0);
// How the thing is turned on the cover (cosine, sine).
uniform vec2 cover_angle = vec2(1.0, 0.0);

// Moves a point of a thing that lies on the cover to where it is as the cover turns, and turns
// its normal too. `rise` is how the thing itself bends there, as bent() gives.
void turn_over_the_wire(inout vec3 vertex, inout vec3 normal, vec3 rise) {
	mat2 on_cover = mat2(cover_angle, vec2(-cover_angle.y, cover_angle.x));
	vec2 at = on_cover * vertex.xy + cover_place.xy;
	vec2 sideways = on_cover * normal.xy;
	// Walk down the cover from the wire, a short step at a time.
	float angle = turned * TAU;
	float bend = turn_bend * (
		turned < 0.5 ? 0.85 * sin(2.0 * angle) : -0.6 * sin(angle - PI)
	);
	float stride = -at.y / float(STEPS);
	float slope = angle;
	vec2 walked = vec2(0.0, mix(closed_height, behind_height, turned));
	for (int index = 0; index < STEPS; index++) {
		float along = max((float(index) + 0.5) * stride / cover_length, 0.0);
		slope = angle + bend * pow(along, 1.6);
		walked += vec2(-cos(slope), sin(slope)) * stride;
	}
	vec3 out_of_cover = vec3(0.0, sin(slope), cos(slope));
	vec3 up_cover = vec3(0.0, cos(slope), -sin(slope));
	float height = cover_place.z + vertex.z + rise.x;
	vertex = vec3(at.x, walked.x, walked.y) + out_of_cover * height;
	vec3 front = normalize(out_of_cover - vec3(rise.y, 0.0, 0.0) - up_cover * rise.z);
	normal = normalize(front * normal.z + vec3(sideways.x, 0.0, 0.0) + up_cover * sideways.y);
}
