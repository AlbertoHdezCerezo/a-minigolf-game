@abstract class_name BiomeShaderParameters
## The world's global shader parameters, the biome's and the level's environment's: the one
## place that names them and the one place that writes them. ARC-16.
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
## Only the parts of a Biome and of a LevelEnvironment write, and only through [method write]:
## no other script calls the RenderingServer for these. To add a parameter, add its constant
## to its group and to [constant ALL], declare it in the project settings, and read it in the
## shader.

# Palette: the base colour of each kind of surface. Written by BiomePalette.
const FLOOR_COLOR: StringName = &"floor_color"
const WALL_COLOR: StringName = &"wall_color"
const TEE_COLOR: StringName = &"tee_color"
const CUP_COLOR: StringName = &"cup_color"
const FLAG_COLOR: StringName = &"flag_color"
const TRAIL_COLOR: StringName = &"trail_color"

# Ambient light: the tone of a face by the way it points, and of a shadow. Written by
# BiomeAmbient.
const AMBIENT_TOP_TINT: StringName = &"ambient_top_tint"
const AMBIENT_LIGHT_SIDE_TINT: StringName = &"ambient_light_side_tint"
const AMBIENT_SHADE_SIDE_TINT: StringName = &"ambient_shade_side_tint"
const AMBIENT_SHADOW_TINT: StringName = &"ambient_shadow_tint"

# Sun: where the level's sun stands, and its shadows on the floors. Written by LevelSun.
## A vector of length 1 pointing at the sun. Its flat part picks the lit walls.
const SUN_DIRECTION: StringName = &"sun_direction"
## 0 switches the shadows off: no sun, or no visible shadows.
const SUN_SHADOW_STRENGTH: StringName = &"sun_shadow_strength"

# Depth: walls darkening towards their base. Written by BiomeDepth.
## 0 switches the darkening off.
const DEPTH_STRENGTH: StringName = &"depth_strength"
const DEPTH_TINT: StringName = &"depth_tint"
const DEPTH_TOP_HEIGHT: StringName = &"depth_top_height"
const DEPTH_DISTANCE: StringName = &"depth_distance"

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

# Wind: what the flag waves in. Written by LevelWind.
## Where the wind blows to, flat on the ground.
const WIND_DIRECTION: StringName = &"wind_direction"
## 0 is still air. Declared as 1, a steady breeze, so a flag shown on its own flies level.
const WIND_STRENGTH: StringName = &"wind_strength"

## Every parameter of the world.
const ALL: Array[StringName] = [
	FLOOR_COLOR,
	WALL_COLOR,
	TEE_COLOR,
	CUP_COLOR,
	FLAG_COLOR,
	TRAIL_COLOR,
	AMBIENT_TOP_TINT,
	AMBIENT_LIGHT_SIDE_TINT,
	AMBIENT_SHADE_SIDE_TINT,
	AMBIENT_SHADOW_TINT,
	SUN_DIRECTION,
	SUN_SHADOW_STRENGTH,
	DEPTH_STRENGTH,
	DEPTH_TINT,
	DEPTH_TOP_HEIGHT,
	DEPTH_DISTANCE,
	FOG_STRENGTH,
	FOG_TOP,
	FOG_BOTTOM,
	SKY_TOP_COLOR,
	SKY_CENTER_COLOR,
	SKY_BOTTOM_COLOR,
	SKY_CENTER_HEIGHT,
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
