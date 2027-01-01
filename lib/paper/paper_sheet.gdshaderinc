// The body of the sheet shaders: a sheet of paper, card or sticker, flat or solid, with its
// picture on the front. The shaders that include it differ in what they write to the depth
// buffer (FRONT-06). A shader that defines one of these before including it adds a part of a
// notebook or of a strip: STRIP, it lies on a strip of photos; TURNS, it turns over the wire
// with the cover; WIRED, it is punched for the wire; TONED, a cover's gradient; COVERED, a cover
// lies on it and lifts.
#include "paper.gdshaderinc"
#ifdef TURNS
#include "notebook/turn.gdshaderinc"
#endif
#ifdef STRIP
#include "strip/strip.gdshaderinc"
#endif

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
// The part of the picture that fills the sheet: where it starts, and its size.
uniform vec4 picture_part = vec4(0.0, 0.0, 1.0, 1.0);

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

// How thick each sheet of a block of paper is. 0: it is one piece.
uniform float leaf = 0.0;
// How much of it shows, from 0 to 1.
uniform float shown = 1.0;
#ifdef STRIP
// How dark the ends of the strip get, how far it has been pulled along, and a colour laid over it
// with its strength: a photo that is still developing.
uniform float strip_shade = 0.04;
uniform float strip_pulled = 0.0;
uniform vec4 veil = vec4(0.0);
// How high the sheet this one is the shadow of stands. 0: it is no shadow.
uniform float shadow_lift = 0.0;
#endif
#ifdef TURNS
uniform vec4 back_color = vec4(1.0);
#endif
#ifdef WIRED
// The holes: the first from the side, how far apart, how far down, and how far the wire's shadow
// goes sideways on its way to the edge.
uniform vec4 holes = vec4(22.0, 27.5, 18.0, 0.35);
uniform vec4 hole_color = vec4(0.23, 0.2, 0.29, 1.0);
#endif
#ifdef TONED
// From the corner in the light, by way of the middle, to the deep corner.
uniform vec3 light_tone = vec3(1.0);
uniform vec3 middle_tone = vec3(1.0);
uniform vec3 deep_tone = vec3(1.0);
#endif
#ifdef COVERED
// How far the cover has turned, 0 to 1, and how long it is.
uniform float turned = 0.0;
uniform float cover_length = 1.0;
// The tint of its corner away from the light: the paper gets there little by little.
uniform vec3 page_tint = vec3(1.0);
#endif

varying vec3 facing;
varying vec3 own_normal;
varying vec2 point;
varying float height;
varying float past;
#ifdef STRIP
varying float down_the_strip;
#endif

void vertex() {
	point = VERTEX.xy;
	own_normal = NORMAL;
	height = VERTEX.z;
	vec3 rise = bent(place_on(point, size), size, curl, arch);
#ifdef TURNS
	turn_over_the_wire(VERTEX, NORMAL, rise);
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
#elif defined(STRIP)
	// A shadow lies flat, each point as far off as the sheet stands high there.
	if (shadow_lift > 0.0) {
		VERTEX.xy += FALL * (shadow_lift + rise.x);
		rise = vec3(0.0);
	}
	VERTEX.z += rise.x;
	NORMAL = normalize(vec3(-rise.yz, 1.0));
	down_the_strip = lie_on_the_strip(VERTEX, NORMAL);
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
#else
	rise += bent_by_ground(point, ground, ground_size, ground_curl, ground_arch);
	vec3 up = normalize(vec3(-rise.yz, 1.0));
	VERTEX = vec3(point, rise.x) + up * VERTEX.z;
	facing = normalize(MODEL_NORMAL_MATRIX * (up * NORMAL.z + vec3(NORMAL.xy, 0.0)));
#endif
	past = dot((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, hidden_past.xyz) - hidden_past.w;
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

// How far `uv` is from the corner in the light, 0, to the deep corner, 1.
float depth_at(vec2 uv) {
	return clamp(uv.x * 0.42 + uv.y * 0.58, 0.0, 1.0);
}

// The sky's dither, against bands in a gradient.
float dither(vec2 pixel) {
	return (fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
}

#ifdef TONED
// One smooth curve through the three tones.
vec3 toned(vec2 uv, vec2 pixel) {
	float deep = depth_at(uv);
	float light = 1.0 - deep;
	return (
		light_tone * light * light + middle_tone * 2.0 * light * deep + deep_tone * deep * deep
		+ dither(pixel)
	);
}
#endif

#ifdef WIRED
// Punched holes, and the wire's shadow running from each to the edge.
vec3 punched(vec3 paint) {
	float down = size.y / 2.0 - point.y;
	float across = point.x + size.x / 2.0 - holes.x;
	float last = floor((size.x - 2.0 * holes.x) / holes.y + 0.5);
	across -= clamp(floor(across / holes.y + 0.5), 0.0, last) * holes.y;
	float pixel = fwidth(down);
	float shade = across - 1.5 - (holes.z - down) * holes.w;
	shade = min(abs(shade - 3.0), abs(shade + 3.0));
	shade = (1.0 - smoothstep(1.7 - pixel, 1.7 + pixel, shade)) * step(down, holes.z);
	float edge = box_distance(vec2(across, down - holes.z), vec2(5.6, 3.4), 2.4);
	paint *= mix(vec3(1.0), hollow_tint, shade);
	return mix(paint, hole_color.rgb, 1.0 - smoothstep(-pixel, pixel, edge));
}
#endif

// The colour of the sheet at `uv`, shown at `pixel` of the screen, multiplied by its alpha.
vec4 sheet_color(vec2 uv, vec2 pixel) {
	if (past > 0.0) {
		return vec4(0.0);
	}
	vec4 paint = vec4(color.rgb * color.a, color.a);
#ifdef TONED
	paint = vec4(toned(uv, pixel), 1.0);
#endif
	if (has_picture) {
		paint = texture(picture, picture_part.xy + uv * picture_part.zw);
		if (ink_wear > 0.0) {
			paint = printed(paint, uv);
		}
	}
#ifdef COVERED
	paint.rgb = paint.rgb * mix(vec3(1.0), page_tint, depth_at(uv)) + dither(pixel);
#endif
	bool is_side = is_solid && own_normal.z < SIDE;
	if (is_side) {
		paint = vec4(side_color.rgb, 1.0);
		if (leaf > 0.0) {
			paint.rgb *= 1.0 - 0.17 * step(0.5, fract(height / leaf));
		}
#ifdef TURNS
		if (own_normal.z < -0.5) {
			paint = vec4(back_color.rgb, 1.0);
		}
#endif
	} else if (is_solid) {
		// The rounded edge of the picture is as opaque as the sheet it is on.
		paint = paint.a > 0.3 ? vec4(paint.rgb / paint.a, 1.0) : vec4(side_color.rgb, 1.0);
	} else {
		paint *= inside(box_distance(point, size / 2.0, corner_radius));
	}
	vec2 on_grain = point;
#ifdef STRIP
	paint.rgb = mix(paint.rgb, veil.rgb * paint.a, veil.a);
	on_grain.y += strip_pulled;
#endif
	paint.rgb *= 1.0 - grain * (1.0 - texture(grain_texture, on_grain / GRAIN_SIZE).rgb);

	vec3 normal = normalize(facing);
	vec3 light = paper_light(normal);
	if (!is_side) {
		float along = along_curl(place_on(point, size), curl);
		float hollow = smoothstep(-0.45, 0.15, along) * (1.0 - smoothstep(0.15, 0.8, along));
		light *= mix(vec3(1.0), hollow_tint, hollow * crease);
		light *= 1.0 + bend_shading * dot(normal.xy, LIGHT_FROM);
	}
#ifdef STRIP
	light *= 1.0 - strip_shade * smoothstep(170.0, 520.0, abs(down_the_strip));
#endif
#ifdef WIRED
	if (own_normal.z > 0.5) {
		paint.rgb = punched(paint.rgb);
	}
#endif
#ifdef COVERED
	// The shadow of the cover as it lifts: one clean edge, as on the level's floor.
	float reach = cover_length * max(cos(turned * TAU), 0.0);
	float shaded = 1.0 - smoothstep(reach - 2.0, reach + 2.0, size.y / 2.0 - point.y);
	light *= mix(vec3(1.0), hollow_tint, shaded * (1.0 - smoothstep(0.12, 0.27, turned)));
#endif
	paint.rgb *= light;
	if (sheen > 0.0 && own_normal.z > FRONT) {
		paint.rgb = mix(paint.rgb, vec3(paint.a), reflections(uv, normal) * sheen);
	}
	return paint * shown;
}
