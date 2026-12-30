// One drop of the ball's wall-hit burst (BALL-07). The node sits on the hit; the shader draws
// the drop flat to the screen, flying out of the hit along the fan (up, down, left or right on
// screen, whichever is nearest the wall's normal there), and runs its whole animation from
// `age`, which BallSparkBurst counts up.
//
// A drop has a tail pointing back at the hit and a round head away from it. It pops up with a
// little overshoot, stretches while it flies fast, slows to a drift, and fades as it drifts on,
// shrinking a little round its middle.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

// Set from BallBounceParticlesConfig by BallSparkMaterials.
uniform vec4 color : source_color = vec4(1.0);
uniform float width = 0.52;
uniform float tail_sharpness = 1.8;
uniform float stretch = 0.9;
uniform float drift_speed = 0.04;
uniform float size_at_end = 0.75;
uniform float pop_time = 0.12;
uniform float flight_time = 0.2;
uniform float hold_time = 0.1;
uniform float fade_time = 0.3;
// How far towards the camera the drop is drawn, so the ball at the hit never hides it.
uniform float lift = 0.05;

// Set per drop by BallSpark, from its BallSparkLayout.
instance uniform float age = 0.0;
instance uniform vec3 hit_normal = vec3(0.0, 0.0, 1.0);
// The drop's way off the fan's middle, in radians.
instance uniform float fan_angle = 0.0;
instance uniform float start_offset = 0.0;
instance uniform float travel = 0.0;
// How far the drop's way turns over its flight, in radians: left or right.
instance uniform float curve = 0.0;
instance uniform float length_m = 0.03;
// 0 for the softest hit, 1 for the hardest.
instance uniform float burst_strength = 1.0;

// The drop's length and width, in metres.
varying vec2 extent;
varying float fade;

float ease_out(float t) {
	return 1.0 - pow(1.0 - t, 3.0);
}

// Rises past 1 and settles back: a pop.
float ease_back(float t) {
	float c = 2.2;
	return 1.0 + (c + 1.0) * pow(t - 1.0, 3.0) + c * pow(t - 1.0, 2.0);
}

// The fan's middle on screen: the wall's normal as the camera sees it, snapped to the nearest
// of up, down, left and right. A wall faced head-on sends the fan up.
float fan_middle(vec3 normal_view) {
	vec2 on_screen = normal_view.xy;
	if (length(on_screen) < 0.001) {
		return 0.5 * PI;
	}
	float angle = atan(on_screen.y, on_screen.x);
	return round(angle / (0.5 * PI)) * 0.5 * PI;
}

// Where the drop is at `time`, from the hit: out along its way, which bends as it goes.
vec2 spark_place(float time, float fan) {
	float flight = clamp(time / flight_time, 0.0, 1.0);
	// The flight eases out into a slow drift that goes on while the drop fades.
	float flown = travel * ease_out(flight) + drift_speed * time;
	// The way turns while the drop flies, and is straight once it drifts.
	float angle = fan + fan_angle + curve * ease_out(flight);
	return vec2(cos(angle), sin(angle)) * (start_offset + flown);
}

// The drop's length and width at `time`: it pops up, is long and thin while it flies fast, and
// shrinks a little over its life.
vec2 spark_size(float time) {
	float flight = clamp(time / flight_time, 0.0, 1.0);
	float speed_left = (1.0 - flight) * (1.0 - flight) * burst_strength;
	float lifetime = flight_time + hold_time + fade_time;
	float pop = ease_back(clamp(time / pop_time, 0.0, 1.0));
	float shrink = 1.0 - (1.0 - size_at_end) * ease_out(clamp(time / lifetime, 0.0, 1.0));
	float scale = pop * shrink;
	float long_side = length_m * scale * (1.0 + stretch * speed_left);
	float short_side = length_m * width * scale * (1.0 - 0.35 * stretch * speed_left);
	return vec2(long_side, short_side);
}

// How much of the drop shows at `time`: all of it until the fade starts, then smoothly none.
float spark_fade(float time) {
	float faded = clamp((time - flight_time - hold_time) / fade_time, 0.0, 1.0);
	return 1.0 - faded * faded * (3.0 - 2.0 * faded);
}

// The hit as the camera sees it, lifted towards it. The node sits on the hit.
vec3 hit_on_screen(mat4 view_matrix, mat4 model_matrix) {
	vec3 hit_view = (view_matrix * vec4(model_matrix[3].xyz, 1.0)).xyz;
	return hit_view + vec3(0.0, 0.0, lift);
}

void vertex() {
	vec3 normal_view = (VIEW_MATRIX * vec4(hit_normal, 0.0)).xyz;
	float fan = fan_middle(normal_view);
	// The drop keeps pointing the way it set off, while its way bends a little.
	vec2 along = vec2(cos(fan + fan_angle), sin(fan + fan_angle));
	vec2 across = vec2(-along.y, along.x);
	extent = spark_size(age);
	fade = spark_fade(age);
	// The quad's x runs along the drop: -0.5 is its tail, by the hit.
	vec2 corner = VERTEX.xy;
	vec2 offset = spark_place(age, fan) + along * corner.x * extent.x + across * corner.y * extent.y;
	VERTEX = hit_on_screen(VIEW_MATRIX, MODEL_MATRIX) + vec3(offset, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

// Half the width of a drop at `along`, from 0 at its tail to 1 at its far end, as a share of the
// widest: the teardrop curve x = cos t, y = sin t sin^m(t / 2), widest where tan²(t / 2) = m + 1.
float drop_half_width(float along, float m) {
	float t = acos(clamp(1.0 - 2.0 * along, -1.0, 1.0));
	float widest = atan(sqrt(m + 1.0));
	float peak = 2.0 * cos(widest) * pow(sin(widest), m + 1.0);
	return sin(t) * pow(sin(0.5 * t), m) / peak;
}

void fragment() {
	// In metres across the drop, from its middle line.
	float across = abs(UV.y - 0.5) * extent.y;
	float distance = across - 0.5 * extent.y * drop_half_width(UV.x, tail_sharpness);
	float edge = fwidth(distance);
	float inside = 1.0 - smoothstep(-edge, edge, distance);
	if (inside * fade <= 0.0) {
		discard;
	}
	ALBEDO = color.rgb;
	ALPHA = color.a * inside * fade;
}
