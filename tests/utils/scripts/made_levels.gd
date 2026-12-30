extends RefCounted
## Levels a test makes, to be listed as the ones that ship are.

const HOLE: StringName = &"tower_stair"


## Returns a level called [param name], known as [param id].
static func level(id: StringName, name: String, is_locked: bool = false) -> Level:
	var made := Level.new()
	made.id = id
	made.name = name
	made.hole = HOLE
	made.is_locked = is_locked
	return made


## Saves [param levels] in the folder at [param path], and returns a library of them.
static func library_of(levels: Array[Level], path: String) -> LevelLibrary:
	var library := LevelLibrary.new(PackedStringArray([path]))
	for made: Level in levels:
		library.save(made.id, made)
	return library
