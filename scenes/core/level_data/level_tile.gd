class_name LevelTile
extends RefCounted
## One tile placed in a level: which tile of the library, how it is turned and which of its
## edges carry a border wall. Walls are switched by hand, edge by edge, and stored here as
## sides of the world (GridSide), so they read the same however the tile is turned.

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


## Returns a tile placed the same way.
func duplicate() -> LevelTile:
	return LevelTile.new(tile, turns, walls)


## Whether [param other] is the same tile placed the same way.
func equals(other: LevelTile) -> bool:
	return other != null and tile == other.tile and turns == other.turns and walls == other.walls
