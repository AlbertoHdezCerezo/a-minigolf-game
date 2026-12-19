// The flash of the ball's wall-hit burst (BALL-07): a disc on the hit, flat to the screen, that
// grows and fades out fast. It runs from `age`, which BallSparkBurst counts up.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

#include "ball_spark_screen.gdshaderinc"

// Set from BallBounceParticlesConfig by BallSparkMaterials.
uniform vec4 color : source_color = vec4(1.0);
uniform float flash_radius = 0.0168;
uniform float flash_time = 0.07;

// Set by BallSparkFlash.
instance uniform float age = 0.0;

varying float radius;
varying float fade;

void vertex() {
	float done = clamp(age / flash_time, 0.0, 1.0);
	radius = flash_radius * (1.0 + done);
	fade = 1.0 - done;
	VERTEX = hit_on_screen(VIEW_MATRIX, MODEL_MATRIX) + vec3(VERTEX.xy * radius * 2.0, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float distance = length((UV - 0.5) * 2.0) * radius - radius;
	float inside = coverage(distance, fwidth(distance));
	if (inside * fade <= 0.0) {
		discard;
	}
	ALBEDO = color.rgb;
	ALPHA = color.a * inside * fade;
}
