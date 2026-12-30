class_name BiomeConfig
extends EditableConfig
## A biome: the place around the hole, made of one small config per feature. A feature left
## empty is hidden. Each part sends its own changed; swapping a whole part sends this config's
## changed, so whoever listens to the old part picks up the new one. ARC-04, SCN-05, SCN-06,
## ART-01, SND-02.

## How short the blend between two colours of the sky gets at least, in screen heights.
const _HARD_EDGE: float = 0.001

## Where biomes are kept on the disk.
static var store := BiomeStore.new()
## How a copy gets what is not simply duplicated: a new part for one that is empty.
static var copied_by: Dictionary[StringName, Callable] = _parts_copied_by()

## The colours of the background behind the hole.
@export var sky: SkyConfig
## How the sky's colours run over the screen. Left empty, the sky is a plain fade.
@export var sky_shape: SkyShapeConfig
## The painted tones of the faces and of the shadows.
@export var ambient: AmbientConfig
## The darkening of walls towards their base.
@export var depth: DepthConfig
## The colours of the hole's surfaces.
@export var palette: PaletteConfig
## The fog below the hole.
@export var fog: FogConfig
## What the place sounds like: the id of a [Soundscape]. Left empty, it is silent.
@export var soundscape: StringName


static func _parts_copied_by() -> Dictionary[StringName, Callable]:
	var made: Dictionary[StringName, Callable] = {}
	for section: StringName in BiomeFormat.SECTIONS:
		made[section] = func(biome: BiomeConfig) -> EditableConfig:
			var part: EditableConfig = biome.get(section)
			return part.duplicate() if part != null else BiomeFormat.new_part(section)
	return made


## Returns its sky as a gradient from the top colour down to the bottom one, with the
## centre colour at its height: what a sample of the sky shows. None, without a sky or
## its shape.
func sky_gradient() -> Gradient:
	if sky == null or sky_shape == null:
		return null
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0 - sky_shape.center_height, 1.0])
	gradient.colors = PackedColorArray([sky.top_color, sky.center_color, sky.bottom_color])
	return gradient


## Returns the colour of its sky [param height] up the screen: 0 at the bottom, 1 at the top. It is
## near enough to choose an ink by: a sky that leans, repeats or has a disc is read as a plain one.
func sky_color_at(height: float) -> Color:
	if sky_shape == null:
		return sky.top_color
	# As sky_gradient() of sky_gradient.gdshaderinc blends them.
	var center: float = sky_shape.center_height
	var below_span: float = maxf(center * sky_shape.bottom_reach, _HARD_EDGE)
	var above_span: float = maxf((1.0 - center) * sky_shape.top_reach, _HARD_EDGE)
	var below: float = clampf((height - center) / below_span + 1.0, 0.0, 1.0)
	var above: float = clampf((height - center) / above_span, 0.0, 1.0)
	return sky.bottom_color.lerp(sky.center_color, below).lerp(sky.top_color, above)


## Returns a biome like this one that shares nothing with it: its name, its soundscape,
## and a copy of each of its parts. A part it leaves empty is a new one in the copy.
func copy() -> BiomeConfig:
	return Duplicator.duplicate_of(self)


## Returns the settings [param other] has another value for, each as "part/setting", as a
## file would keep them: two biomes that would be saved the same differ nowhere. The kind
## of the sky's shape is "sky_shape/kind".
func differs_at(other: BiomeConfig) -> Array[StringName]:
	var mine: Dictionary = BiomeFormat.values_of(self)
	var theirs: Dictionary = BiomeFormat.values_of(other)
	var differing: Array[StringName] = []
	for section: String in mine:
		var here: Dictionary = mine[section]
		var there: Dictionary = theirs[section]
		for setting: String in here:
			if not there.has(setting) or not _is_same(here[setting], there[setting]):
				differing.append(StringName("%s/%s" % [section, setting]))
		for setting: String in there:
			if not here.has(setting):
				differing.append(StringName("%s/%s" % [section, setting]))
	return differing


func _is_same(one: Variant, other: Variant) -> bool:
	if one is float and other is float:
		var first: float = one
		var second: float = other
		return is_equal_approx(first, second)
	return one == other
