class_name LevelLibrary
extends FileLibrary
## The levels that ship with the game. A course names a level by its id, the name of its file
## (CourseLevel). LVL-07, ARC-27.

## Where the levels that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/levels"


## A library of the levels in [param directories], later ones first when two share an id.
func _init(directories: PackedStringArray = PackedStringArray([SHIPPED_DIRECTORY])) -> void:
	super(Level.store, directories)


## Reads the level [param id], which then knows its id.
func read(id: StringName) -> Parsed:
	var parsed: Parsed = super(id)
	if parsed.value != null:
		var level: Level = parsed.value
		level.id = id
	return parsed
