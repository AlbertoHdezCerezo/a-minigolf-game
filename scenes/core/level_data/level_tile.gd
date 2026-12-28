class_name LevelTile
extends RefCounted
## One tile placed in a level: which tile of the library, how it is turned and which of its
## edges carry a border wall. Walls are switched by hand, edge by edge, and stored here as
## sides of the world (GridSide), so they read the same however the tile is turned.
##
## A placed tile is never changed: another takes its place. Copies of a level share their tiles.

## The id of the tile in the library.
var tile: StringName
## Quarter turns clockwise, 0 to 3.
var turns: int = 0
## The sides of the world whose edge carries a wall, as GridSide flags.
var walls: int = 0


func _init(tile_id: StringName = &"", quarter_turns: int = 0, walled_sides: int = 0) -> void:
	tile = tile_id
	turns = quarter_turns
	walls = walled_sides


## Whether [param other] is the same tile placed the same way.
func equals(other: LevelTile) -> bool:
	return other != null and tile == other.tile and turns == other.turns and walls == other.walls
