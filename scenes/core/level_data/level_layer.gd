class_name LevelLayer
extends RefCounted
## One layer of a level: the tiles that stand at one height, by the grid cell (x, z) each is
## placed on. A tile longer than one cell is stored once, on its first cell.

## The tiles of the layer, by cell.
var tiles: Dictionary[Vector2i, LevelTile] = {}
