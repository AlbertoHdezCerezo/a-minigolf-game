class_name ColourPalette
extends Resource
## The colours of a biome, kept apart from it under a name: every colour of every part, and
## none of its numbers. A colour is known by its key, the part and the setting it is of, as
## "palette/flag_color". A palette may hold only some of them: applied to a biome, it copies
## in the colours it holds and leaves the rest, and no link is kept between the two.
## EDIT-13, ART-01.

## Where palettes are kept on the disk.
static var store := ColourPaletteStore.new()

## The key of every colour a biome has, in the order they are listed.
static var _keys: Array[StringName] = []

## The colours it holds, by their keys.
@export var colours: Dictionary[StringName, Color] = {}


## Returns the key of every colour a biome has, in the order of its parts and their
## settings.
static func keys() -> Array[StringName]:
	if _keys.is_empty():
		for section: StringName in BiomeFormat.SECTIONS:
			var part: EditableConfig = BiomeFormat.new_part(section)
			for property: Dictionary in part.get_editable_properties():
				var type: int = property["type"]
				var name: String = property["name"]
				if type == TYPE_COLOR:
					_keys.append(key_of(section, name))
	return _keys


## Returns the key of the colour [param setting] of the part [param section].
static func key_of(section: StringName, setting: StringName) -> StringName:
	return StringName("%s/%s" % [section, setting])


## Returns the part of a biome the colour [param key] is of.
static func section_of(key: StringName) -> StringName:
	return StringName(String(key).get_slice("/", 0))


## Returns the setting of its part the colour [param key] is.
static func setting_of(key: StringName) -> StringName:
	return StringName(String(key).get_slice("/", 1))


## Returns a palette of the colours of [param biome], called as it is. A part the biome
## leaves empty gives none.
static func of(biome: BiomeConfig) -> ColourPalette:
	var palette := ColourPalette.new()
	palette.resource_name = biome.resource_name
	for key: StringName in keys():
		var part: EditableConfig = biome.get(section_of(key))
		if part != null:
			var colour: Color = part.get(setting_of(key))
			palette.colours[key] = colour
	return palette


## Copies the colours it holds into [param biome]. The biome's numbers, the colours it
## does not hold and the parts the biome leaves empty stay as they are.
func apply_to(biome: BiomeConfig) -> void:
	for key: StringName in colours:
		var part: EditableConfig = biome.get(section_of(key))
		if part != null and key in keys():
			part.set_value(setting_of(key), colours[key])


## Whether [param biome] has every colour it holds, as a file would keep them. A palette
## that holds none matches no biome.
func matches(biome: BiomeConfig) -> bool:
	if colours.is_empty():
		return false
	return differs_at(ColourPalette.of(biome)).is_empty()


## Returns the keys of the colours it holds that [param other] does not hold the same, as
## a file would keep them.
func differs_at(other: ColourPalette) -> Array[StringName]:
	var changed: Array[StringName] = []
	for key: StringName in colours:
		var is_same: bool = (
			other.colours.has(key)
			and BiomeFormat.color_text(colours[key]) == BiomeFormat.color_text(other.colours[key])
		)
		if not is_same:
			changed.append(key)
	return changed


## Returns a palette with its name and its colours, to change apart from it.
func copy() -> ColourPalette:
	var palette := ColourPalette.new()
	palette.resource_name = resource_name
	palette.colours = colours.duplicate()
	return palette
