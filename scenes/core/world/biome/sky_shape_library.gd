class_name SkyShapeLibrary
extends FileLibrary
## The sky designs a biome can start from: the files that ship with the game and the ones
## saved on this device. A design is the shape of a sky under a name, known by its id, the
## name of its file without the extension. EDIT-13.

## Where the designs that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/skies"
## Where designs made on this device are saved.
const SAVED_DIRECTORY: String = "user://skies"


## A library of the designs in [param directories], later ones first when two share an id.
## The last one is where [method save] writes.
func _init(
	directories: PackedStringArray = PackedStringArray([SHIPPED_DIRECTORY, SAVED_DIRECTORY])
) -> void:
	super(SkyShapeConfig.store, directories)
