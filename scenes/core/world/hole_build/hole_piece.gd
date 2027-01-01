@abstract class_name HolePiece
extends RefCounted
## A piece of a built hole that the ball can lie on: a tile where the hole puts it
## (PlacedTile), or a stretch of a flexible ramp (HoleRampPiece). Its ground and its walls are
## the two parts of the hole a cutout keeps whole or cuts. SCN-07.

## The cells whose ground is under it. A stretch of a ramp has one: the cell under its middle.
var cells: Array[Vector2i] = []
## Its place among the pieces of a build, from 1. 0 while it is in none.
var number: int = 0
## The layer of the hole it stands on, or that of its low end.
var lowest_layer: int = 0
## The layer of its high end, for a flexible ramp: the same as the lowest for a tile.
var highest_layer: int = 0
## The number of its ground, with the floor on it, among the parts of a build.
var ground_part: int:
	get:
		return number * 2 - 1
## The number of its walls among the parts of a build.
var walls_part: int:
	get:
		return number * 2
## The outlines of its walls, on the ground of the world, as built: each of them convex.
var walls: Array[PackedVector2Array] = []

## The height of its floor at [param place], a place on the ground of the world (x, z).
@abstract func floor_at(place: Vector2) -> float

## The convex outline of its floor over [param cell], one of its cells, on the ground of the
## world.
@abstract func floor_over(cell: Vector2i) -> PackedVector2Array


## Returns the convex outline round [param points].
static func outline_round(points: PackedVector2Array) -> PackedVector2Array:
	var outline: PackedVector2Array = Geometry2D.convex_hull(points)
	# The engine repeats the first point at the end.
	outline.resize(maxi(outline.size() - 1, 0))
	return outline
