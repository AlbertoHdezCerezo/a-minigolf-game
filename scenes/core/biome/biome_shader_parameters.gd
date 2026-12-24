@abstract class_name BiomeShaderParameters
## The biome's global shader parameters: the one place that names them and the one place that
## writes them. ARC-16.
##
## A global shader parameter is a value every shader can read, whatever material it belongs
## to. The biome uses them to reach the whole world at once: a part of the biome writes a
## value here, and every world shader that reads it changes, without the biome knowing which
## shaders there are.
##
## The path of one value, the height where the fog starts:
## [codeblock]
## DepthConfig.distance = 6.0                               # a setting of the biome
## Parameters.write(Parameters.DEPTH_DISTANCE, depth.distance)   # BiomeDepth hands it over
## global uniform float depth_distance;                   # painted_light.gdshaderinc reads it
## [/codeblock]
## There, [code]Parameters[/code] is this class, preloaded under a short name.
##
## Each parameter lives in three places that must agree:
## [br]- here, as a constant, so code never spells a name by hand;
## [br]- in the project settings (Shader Globals), which declare it, with its type and the
## value it has before any biome is shown;
## [br]- in a shader, as a [code]global uniform[/code] of the same name.
## [br]The specs check that every constant is declared, that every declared parameter is a
## constant, and that every one a shader reads is a constant. A parameter may wait for its
## shader: the trail colour does.
##
## Three things to know when writing:
## [br]- The value must be of the declared type: a Color for a color, a float for a float, a
## Vector2 for a vec2, a Vector3 for a vec3.
## [br]- A write is global and stays: it outlives the Biome that wrote it, until someone
## writes again. It does not change the project setting.
## [br]- The class is abstract because nothing ever makes one: it is used only through its
## constants and its two static functions.
##
## Only the parts of a Biome write, and only through [method write]: no other script calls
## the RenderingServer for these. To add a parameter, add its constant to its group and to
## [constant ALL], declare it in the project settings, and read it in the shader.

# Palette: the colours of each kind of surface. Written by BiomePalette. The ground, the
# floor and the walls have a colour for faces that point up, one for sides that face the
# light and one for sides that face away.
const GROUND_TOP_COLOR: StringName = &"ground_top_color"
const GROUND_LIT_COLOR: StringName = &"ground_lit_color"
const GROUND_SHADE_COLOR: StringName = &"ground_shade_color"
const FLOOR_TOP_COLOR: StringName = &"floor_top_color"
const FLOOR_LIT_COLOR: StringName = &"floor_lit_color"
const FLOOR_SHADE_COLOR: StringName = &"floor_shade_color"
const WALL_TOP_COLOR: StringName = &"wall_top_color"
const WALL_LIT_COLOR: StringName = &"wall_lit_color"
const WALL_SHADE_COLOR: StringName = &"wall_shade_color"
const TEE_COLOR: StringName = &"tee_color"
const CUP_COLOR: StringName = &"cup_color"
const FLAG_COLOR: StringName = &"flag_color"
const TRAIL_COLOR: StringName = &"trail_color"
const WATER_COLOR: StringName = &"water_color"
const WATER_DEEP_COLOR: StringName = &"water_deep_color"
const WATER_FOAM_COLOR: StringName = &"water_foam_color"
const WATER_REFLECTION_COLOR: StringName = &"water_reflection_color"

# Painted light: which sides are lit. Written by BiomeAmbient.
## Where the light comes from, flat on the ground (x, z), length 1.
const AMBIENT_LIGHT_DIRECTION: StringName = &"ambient_light_direction"

# Depth: the blocks' sides blending into a deep colour as they go down. Written by BiomeDepth.
## 0 switches the blend off.
const DEPTH_STRENGTH: StringName = &"depth_strength"
const DEPTH_COLOR: StringName = &"depth_color"
const DEPTH_TOP_HEIGHT: StringName = &"depth_top_height"
const DEPTH_DISTANCE: StringName = &"depth_distance"

# Sun: its shadows on the floors. Written by BiomeSun.
const SUN_SHADOW_TINT: StringName = &"sun_shadow_tint"
## 0 switches the shadows off.
const SUN_SHADOW_STRENGTH: StringName = &"sun_shadow_strength"

# Fog: the blocks under the hole fading into the sky. Written by BiomeFog.
## 0 switches the fog off.
const FOG_STRENGTH: StringName = &"fog_strength"
const FOG_TOP: StringName = &"fog_top"
const FOG_BOTTOM: StringName = &"fog_bottom"

# Sky: the background's settings, for the fog to fade into. Written by BiomeSky. The three
# colours are declared as plain numbers (vec3) and written as Vector3: the sky blends its
# colours as they are picked, and the fog must blend the very same numbers.
const SKY_TOP_COLOR: StringName = &"sky_top_color"
const SKY_CENTER_COLOR: StringName = &"sky_center_color"
const SKY_BOTTOM_COLOR: StringName = &"sky_bottom_color"
const SKY_CENTER_HEIGHT: StringName = &"sky_center_height"
## 0 paints the sky in bands by height, as the game shows it; 1 as a glow round the middle
## of the screen, as the level editor shows it.
const SKY_ROUNDNESS: StringName = &"sky_roundness"

# Wind: what the flag waves in. No part writes it yet: the values declared in the project
# settings stand until a biome has a wind of its own.
## Where the wind blows, flat on the ground.
const WIND_DIRECTION: StringName = &"wind_direction"
## 0 is still air.
const WIND_STRENGTH: StringName = &"wind_strength"

## Every parameter of the biome.
const ALL: Array[StringName] = [
	GROUND_TOP_COLOR,
	GROUND_LIT_COLOR,
	GROUND_SHADE_COLOR,
	FLOOR_TOP_COLOR,
	FLOOR_LIT_COLOR,
	FLOOR_SHADE_COLOR,
	WALL_TOP_COLOR,
	WALL_LIT_COLOR,
	WALL_SHADE_COLOR,
	TEE_COLOR,
	CUP_COLOR,
	FLAG_COLOR,
	TRAIL_COLOR,
	WATER_COLOR,
	WATER_DEEP_COLOR,
	WATER_FOAM_COLOR,
	WATER_REFLECTION_COLOR,
	AMBIENT_LIGHT_DIRECTION,
	DEPTH_STRENGTH,
	DEPTH_COLOR,
	DEPTH_TOP_HEIGHT,
	DEPTH_DISTANCE,
	SUN_SHADOW_TINT,
	SUN_SHADOW_STRENGTH,
	FOG_STRENGTH,
	FOG_TOP,
	FOG_BOTTOM,
	SKY_TOP_COLOR,
	SKY_CENTER_COLOR,
	SKY_BOTTOM_COLOR,
	SKY_CENTER_HEIGHT,
	SKY_ROUNDNESS,
	WIND_DIRECTION,
	WIND_STRENGTH,
]

# The value last written to each parameter. The RenderingServer cannot be asked for it
# without a screen, so it is remembered here. The specs read it: they check what the parts
# handed over, not what the shaders received.
static var _written: Dictionary[StringName, Variant] = {}


## Gives [param value] to every shader that reads [param parameter], which must be one of
## [constant ALL].
static func write(parameter: StringName, value: Variant) -> void:
	assert(ALL.has(parameter), "%s is not a biome shader parameter" % parameter)
	_written[parameter] = value
	RenderingServer.global_shader_parameter_set(parameter, value)


## The value last written to [param parameter], or null if nothing wrote it yet: the shaders
## then still read the value declared in the project settings.
static func read(parameter: StringName) -> Variant:
	return _written.get(parameter)
