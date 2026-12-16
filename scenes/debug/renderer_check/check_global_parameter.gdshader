// #15 check 2: a global shader parameter declared in the project settings reaches a
// spatial shader, and runtime writes to it do too (ARC-16).
shader_type spatial;

global uniform vec4 debug_check_color;

void fragment() {
	ALBEDO = debug_check_color.rgb;
}
