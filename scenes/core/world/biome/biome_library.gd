class_name BiomeLibrary
extends FileLibrary
## The biomes the game can show: the files that ship with the game and the ones saved on this
## device. A biome is known by its id, the name of its file without the extension. A saved
## biome with the id of a shipped one takes its place. An id is a [StorageId].

## Where the biomes that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/biomes"
## Where biomes made on this device are saved.
const SAVED_DIRECTORY: String = "user://biomes"
## The biome a level shows when it names none, or one that is not there.
const DEFAULT: StringName = &"rose_terrace"


## A library of the biomes in [param directories], later ones first when two share an id. The
## last one is where [method save] writes.
func _init(
	directories: PackedStringArray = PackedStringArray([SHIPPED_DIRECTORY, SAVED_DIRECTORY])
) -> void:
	super(BiomeConfig.store, directories)
