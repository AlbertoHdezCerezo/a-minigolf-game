class_name ColourPaletteLibrary
extends FileLibrary
## The palettes there are to pick from: the ones saved on this device, each a file of its
## own, and the colours of the biomes that ship with the game, read from the biome files so
## they are kept once. A palette is known by its id, a [StorageId]: the name of its file, or
## of the biome it is the colours of. Only a saved one can be changed or deleted; one with
## the id of a game's takes its place. EDIT-13.

## Where palettes made on this device are saved.
const SAVED_DIRECTORY: String = "user://palettes"

var _biomes: BiomeLibrary


## A library of the palettes saved in [param directory] and of the colours of the biomes
## of [param biomes]: the game's own, unless it is given others.
func _init(directory: String = SAVED_DIRECTORY, biomes: BiomeLibrary = null) -> void:
	super(ColourPalette.store, PackedStringArray([directory]))
	_biomes = biomes
	if _biomes == null:
		_biomes = BiomeLibrary.new(PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY]))


## The ids of every palette, in alphabetical order.
func ids() -> Array[StringName]:
	var found: Array[StringName] = super()
	for id: StringName in _biomes.ids():
		if id not in found:
			found.append(id)
	_sort(found)
	return found


## Whether there is a palette known as [param id], saved or of a biome.
func has(id: StringName) -> bool:
	return super(id) or _biomes.has(id)


## Reads the palette [param id].
func read(id: StringName) -> Parsed:
	if is_saved(id):
		return super(id)
	var biome: Parsed = _biomes.read(id)
	if biome.value == null:
		return biome
	var config: BiomeConfig = biome.value
	return Parsed.of(ColourPalette.of(config))
