class_name CourseTileLibrary
extends Resource
## The library of course tiles: every tile a hole can be built from, registered under its id,
## with the sizes of the grid they stand on. Levels name tiles by id; the bake and the editor
## look them up here.

## The sizes of the grid.
@export var grid: CourseGridData
## Every tile, in the order the editor lists them.
@export var tiles: Array[CourseTile] = []


## Returns the tile registered as [param id], or null when there is none.
func find(id: StringName) -> CourseTile:
	for tile: CourseTile in tiles:
		if tile != null and tile.id == id:
			return tile
	return null
