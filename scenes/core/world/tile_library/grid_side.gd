@abstract class_name GridSide
## The four sides of a grid cell, as flags, and how they turn with a tile. North is towards
## -Z, east towards +X. A set of sides is the sum of their flags. A tile turns in quarter
## turns, clockwise seen from above: one turn takes its east side to the south.

## Towards -Z.
const NORTH: int = 1 << 0
## Towards +X.
const EAST: int = 1 << 1
## Towards +Z.
const SOUTH: int = 1 << 2
## Towards -X.
const WEST: int = 1 << 3
## Every side, clockwise from the north.
const SIDES: Array[int] = [NORTH, EAST, SOUTH, WEST]
## The four sides together.
const EVERY_SIDE: int = NORTH | EAST | SOUTH | WEST
## The quarter turns in a full turn.
const TURNS: int = 4

const _NAMES: Dictionary[int, String] = {
	NORTH: "north",
	EAST: "east",
	SOUTH: "south",
	WEST: "west",
}
const _OFFSETS: Dictionary[int, Vector2i] = {
	NORTH: Vector2i(0, -1),
	EAST: Vector2i(1, 0),
	SOUTH: Vector2i(0, 1),
	WEST: Vector2i(-1, 0),
}


## Returns [param sides] after [param turns] quarter turns clockwise.
static func rotated(sides: int, turns: int) -> int:
	var steps: int = posmod(turns, TURNS)
	var kept: int = sides & EVERY_SIDE
	return ((kept << steps) | (kept >> (TURNS - steps))) & EVERY_SIDE


## Returns the side across from [param side].
static func opposite(side: int) -> int:
	return rotated(side, 2)


## Returns the neighbour cell on [param side], as a step on the grid (x, z).
static func offset(side: int) -> Vector2i:
	return _OFFSETS.get(side, Vector2i.ZERO)


## Returns [param cell], a step on the grid from a tile's anchor, after [param turns] quarter
## turns clockwise round the anchor.
static func rotated_cell(cell: Vector2i, turns: int) -> Vector2i:
	var turned: Vector2i = cell
	for turn: int in posmod(turns, TURNS):
		turned = Vector2i(-turned.y, turned.x)
	return turned


## Returns the name of one side, as level files spell it, or an empty string.
static func name_of(side: int) -> String:
	return _NAMES.get(side, "")


## Returns the side a level file calls [param side_name], or 0 when there is none.
static func from_name(side_name: String) -> int:
	var side: Variant = _NAMES.find_key(side_name)
	return side if side != null else 0


## Returns the names of the sides in [param sides], clockwise from the north.
static func names_of(sides: int) -> PackedStringArray:
	var names := PackedStringArray()
	for side: int in SIDES:
		if sides & side != 0:
			names.append(_NAMES[side])
	return names
