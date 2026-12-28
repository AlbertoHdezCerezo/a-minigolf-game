// The body of the sheet shaders: a sheet of paper, card or sticker, flat or solid, with its
// picture on the front. The shaders that include it differ in what they write to the depth
// buffer (FRONT-06).

#include "paper.gdshaderinc"

// How big a tile of the grain is, in design pixels, and the scales the ink reads it at.
const float GRAIN_SIZE = 180.0;
const float FIBRES = 95.0;
const float TOOTH = 61.0;
const float PATCHES = 520.0;
// The grain's own average, so that what is read of it goes both ways from zero.
const float GRAIN_MIDDLE = 0.84;
// The perceived brightness of a colour.
const vec3 BRIGHTNESS = vec3(0.3, 0.59, 0.11);
// Faces whose normal points less at the player than this are the sides of a solid sheet, and
// those that point more than FRONT its front.
const float SIDE = 0.35;
const float FRONT = 0.9;
// Which way the reflections cross a sticker.
const vec2 SHEEN_ACROSS = vec2(0.8, 0.6);

uniform vec3 hollow_tint = vec3(1.0);

uniform vec2 size = vec2(100.0);
// The radius of the corners of a flat sheet. A solid one is cut to its shape already.
uniform float corner_radius = 0.0;
uniform bool is_solid = false;
uniform vec4 color = vec4(1.0);
uniform vec4 side_color = vec4(1.0);

// The picture, already multiplied by its alpha, as a viewport draws it.
uniform sampler2D picture : filter_linear, repeat_disable, hint_default_transparent;
uniform bool has_picture = false;

uniform sampler2D grain_texture : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float grain = 0.0;
// How worn the ink is, and the colour of the paper that shows through it.
uniform float ink_wear = 0.0;

// How a corner stands off the page (a PaperCurl), and how far the long sides bow up.
uniform vec4 curl = vec4(0.5, 0.5, 0.5, 0.0);
uniform float arch = 0.0;
// What this sheet is stuck to, whose bend it follows: where on it, how it is turned there
// (cosine, sine, both times its scale there), its size and its own bend.
uniform vec4 ground = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec2 ground_size = vec2(1.0);
uniform vec4 ground_curl = vec4(0.5, 0.5, 0.5, 0.0);
uniform float ground_arch = 0.0;

// How dark the hollow under a curl is, how clearly a bend shows in the light, and how bright
// the reflections are.
uniform float crease = 0.0;
uniform float bend_shading = 0.0;
uniform float sheen = 0.0;

varying vec3 facing;
varying vec3 own_normal;
varying vec2 point;

void vertex() {
	point = VERTEX.xy;
	own_normal = NORMAL;
	vec3 rise = bent(place_on(point, size), size, curl, arch);
	rise += bent_by_ground(point, ground, ground_size, ground_curl, ground_arch);
	vec3 up = normalize(vec3(-rise.yz, 1.0));
	VERTEX = vec3(point, rise.x) + up * VERTEX.z;
	facing = normalize(MODEL_NORMAL_MATRIX * (up * NORMAL.z + vec3(NORMAL.xy, 0.0)));
}

float grain_at(vec2 at) {
	return texture(grain_texture, at).r - GRAIN_MIDDLE;
}

// Ink on paper: its edge follows the fibres, the paper's tooth shows through its dark parts,
// and it takes unevenly.
vec4 printed(vec4 clean, vec2 uv) {
	float fibres = grain_at(point / FIBRES);
	float tooth = grain_at(point.yx / TOOTH + 0.37);
	float patches = grain_at(point / PATCHES + 0.11);
	vec4 ink = texture(picture, uv + vec2(fibres, -tooth) * 2.4 * ink_wear / size);
	if (ink.a < 0.98 || clean.a < 0.98) {
		ink = clean;
	}
	float worn = 0.13 + smoothstep(-0.03, 0.16, fibres + tooth * 0.6) * 0.42 + patches * 1.3;
	worn = clamp(worn, 0.0, 0.6) * ink_wear;
	float darkness = dot(color.rgb, BRIGHTNESS) - dot(ink.rgb, BRIGHTNESS) / max(ink.a, 0.01);
	ink.rgb = mix(ink.rgb, color.rgb * ink.a, clamp(darkness * 2.2, 0.0, 1.0) * worn);
	return ink;
}

// Two windows reflected in a sticker: flat bands off its corners that cross it only as it leans.
float reflections(vec2 uv, vec3 normal) {
	vec2 from_middle = vec2(uv.x - 0.5, 0.5 - uv.y);
	float at = abs(dot(from_middle, SHEEN_ACROSS) * 0.3 + dot(normal.xy, SHEEN_ACROSS) * 1.5);
	return (
		smoothstep(0.150, 0.158, at) - smoothstep(0.215, 0.223, at)
		+ smoothstep(0.240, 0.246, at) - smoothstep(0.262, 0.268, at)
	);
}

// The colour of the sheet at this pixel, multiplied by its alpha.
vec4 sheet_color(vec2 uv) {
	vec4 paint = vec4(color.rgb * color.a, color.a);
	if (has_picture) {
		paint = texture(picture, uv);
		if (ink_wear > 0.0) {
			paint = printed(paint, uv);
		}
	}
	bool is_side = is_solid && own_normal.z < SIDE;
	if (is_side) {
		paint = vec4(side_color.rgb, 1.0);
	} else if (is_solid) {
		// The rounded edge of the picture is as opaque as the sheet it is on.
		paint = paint.a > 0.3 ? vec4(paint.rgb / paint.a, 1.0) : vec4(side_color.rgb, 1.0);
	} else {
		paint *= inside(box_distance(point, size / 2.0, corner_radius));
	}
	paint.rgb *= 1.0 - grain * (1.0 - texture(grain_texture, point / GRAIN_SIZE).rgb);

	vec3 normal = normalize(facing);
	vec3 light = paper_light(normal);
	if (!is_side) {
		float along = along_curl(place_on(point, size), curl);
		float hollow = smoothstep(-0.45, 0.15, along) * (1.0 - smoothstep(0.15, 0.8, along));
		light *= mix(vec3(1.0), hollow_tint, hollow * crease);
		light *= 1.0 + bend_shading * dot(normal.xy, LIGHT_FROM);
	}
	paint.rgb *= light;
	if (sheen > 0.0 && own_normal.z > FRONT) {
		paint.rgb = mix(paint.rgb, vec3(paint.a), reflections(uv, normal) * sheen);
	}
	return paint;
}
