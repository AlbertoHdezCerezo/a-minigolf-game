class_name CourseTile
extends Resource
## One tile of the course library: a playing surface and its own walls, never the ground
## under it. It lies with its length along its own east (+X); a level turns it in quarter
## turns. Its border walls are switched edge by edge in the level; this only says which edges
## can carry one.

## What a tile is for, which is also how the editor's picker groups the library.
enum Kind {
	## Level floor: the floor itself, the tee and the cup.
	FLAT,
	## A change of direction.
	TURN,
	## A climb from the west edge up to the east edge.
	RAMP,
	## Something in the ball's way.
	OBSTACLE,
	## Water: the ball that falls in is lost.
	WATER,
}

## What stands on the tile besides its surface.
enum Marker {
	NONE,
	## The ball starts here.
	TEE,
	## The cup is cut into this tile.
	CUP,
}

## The name levels, commands and code know the tile by. Never changes once levels use it.
@export var id: StringName
## The key of the name people read in the editor.
@export var display_name: String
## The key of one line on what the tile does.
@export_multiline var description: String
## What the tile is for.
@export var kind: Kind = Kind.FLAT
## What stands on it.
@export var marker: Marker = Marker.NONE
## The cells it covers: along its east, and along its south.
@export var size: Vector2i = Vector2i.ONE
## The height steps it climbs from its west edge to its east edge.
@export_range(0, 8) var rise: int = 0
## The edges that can carry a border wall, before the tile is turned.
@export_flags("North:1", "East:2", "South:4", "West:8") var wall_sides: int = 0
## The named sets of walled edges worth picking in one go, before the tile is turned.
@export var wall_variants: Dictionary[String, int] = {}
## Walls that are part of the tile, as outlines on its floor (x, z) in metres from the centre
## of its first cell. Each stands as high as a border wall.
@export var blocks: Array[PackedVector2Array] = []


## Returns the edges that can carry a wall once the tile is turned [param turns] quarter turns.
func wall_sides_at(turns: int) -> int:
	return GridSide.rotated(wall_sides, turns)


## Returns the cells the tile covers once turned [param turns] quarter turns, as steps on the
## grid from the cell it is placed on.
func cells_at(turns: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for along: int in size.x:
		for across: int in size.y:
			cells.append(GridSide.rotated_cell(Vector2i(along, across), turns))
	return cells
