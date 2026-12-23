class_name CourseTileset
extends Resource
## The library of course tiles: every tile a hole can be built from, registered under its id,
## with the sizes of the grid they stand on. Levels name tiles by id; the bake and the editor
## look them up here.

## The sizes of the grid.
@export var grid: CourseGridData
## Every tile, in the order the editor lists them.
@export var tiles: Array[CourseTile] = []:
	set(value):
		tiles = value
		_by_id.clear()

var _by_id: Dictionary[StringName, CourseTile] = {}


## Returns the tile registered as [param id], or null when there is none.
func find(id: StringName) -> CourseTile:
	if _by_id.is_empty():
		for tile: CourseTile in tiles:
			_by_id[tile.id] = tile
	return _by_id.get(id)


## Whether a tile is registered as [param id].
func has(id: StringName) -> bool:
	return find(id) != null
