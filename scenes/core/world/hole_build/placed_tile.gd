class_name PlacedTile
extends HolePiece
## One tile where a hole puts it: turns points of the tile into places in the world, and says
## how high its floor is there. ARC-05, LVL-04.

## What the tile is.
var tile: CourseTile
## The cell of the hole it is placed on.
var cell: Vector2i
## The layer of the hole it is on.
var layer: int
## Quarter turns clockwise, 0 to 3.
var turns: int
## The sides of the world whose edge carries a wall: those the hole switched on that
## the tile can carry.
var walled: int

var _origin: Vector3
var _length: float
var _climb: float
var _tile_size: float
## How far under its floor its water is.
var _depth: float


func _init(
	course_tile: CourseTile, placed: HoleTile, at: Vector2i, on_layer: int, grid: CourseGridData
) -> void:
	tile = course_tile
	_tile_size = grid.tile_size
	_depth = grid.water_depth if tile.kind == CourseTile.Kind.WATER else 0.0
	cell = at
	layer = on_layer
	lowest_layer = layer
	highest_layer = layer
	turns = posmod(placed.turns, GridSide.TURNS)
	walled = placed.walls & course_tile.wall_sides_at(turns)
	for step: Vector2i in course_tile.cells_at(turns):
		cells.append(at + step)
	_origin = Vector3(at.x * grid.tile_size, layer * grid.height_step, at.y * grid.tile_size)
	_length = course_tile.size.x * grid.tile_size
	_climb = course_tile.rise * grid.height_step
	# A tile starts half a cell west of the centre of its first cell.
	_origin.y += _climb * 0.5 * grid.tile_size / _length


## The height of the tile's floor at [param point] of the tile (x, z): it climbs evenly
## from its west edge to its east edge.
func height(point: Vector2) -> float:
	return _origin.y + _climb * point.x / _length


## The heights of the floor at each of [param points].
func heights(points: PackedVector2Array) -> PackedFloat64Array:
	var result := PackedFloat64Array()
	for point: Vector2 in points:
		result.append(height(point))
	return result


## [param points] of the tile as places on the ground of the world (x, z).
func outline(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Vector2 in points:
		var turned: Vector2 = point
		for turn: int in turns:
			turned = Vector2(-turned.y, turned.x)
		result.append(Vector2(_origin.x, _origin.z) + turned)
	return result


func floor_at(place: Vector2) -> float:
	return height(in_tile(PackedVector2Array([place]))[0])


## The height of its top at [param place], on the ground of the world: its floor, or its water.
func top_at(place: Vector2) -> float:
	return floor_at(place) - _depth


func floor_over(covered: Vector2i) -> PackedVector2Array:
	var half: float = _tile_size * 0.5
	var centre: Vector2 = Vector2(covered) * _tile_size
	return PackedVector2Array(
		[
			centre + Vector2(-half, -half),
			centre + Vector2(half, -half),
			centre + Vector2(half, half),
			centre + Vector2(-half, half),
		]
	)


## [param places] on the ground of the world (x, z) as points of the tile.
func in_tile(places: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for place: Vector2 in places:
		var point: Vector2 = place - Vector2(_origin.x, _origin.z)
		for turn: int in turns:
			point = Vector2(point.y, -point.x)
		result.append(point)
	return result


## The corner of the tile between two of its sides, given together as [param sides]:
## a point of the tile.
func corner(sides: int, tile_size: float) -> Vector2:
	var half: float = tile_size * 0.5
	return Vector2(
		-half if sides & GridSide.WEST != 0 else tile.size.x * tile_size - half,
		-half if sides & GridSide.NORTH != 0 else tile.size.y * tile_size - half
	)


## The cell of the hole that holds the corner of the tile between [param sides].
func corner_cell(sides: int) -> Vector2i:
	var step := Vector2i(
		0 if sides & GridSide.WEST != 0 else tile.size.x - 1,
		0 if sides & GridSide.NORTH != 0 else tile.size.y - 1
	)
	return cell + GridSide.rotated_cell(step, turns)


## [param point] of the tile, on its floor, as a place in the world.
func in_space(point: Vector2) -> Vector3:
	var on_ground: Vector2 = outline(PackedVector2Array([point]))[0]
	return Vector3(on_ground.x, height(point), on_ground.y)
