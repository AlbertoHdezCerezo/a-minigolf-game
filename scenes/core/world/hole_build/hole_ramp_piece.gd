class_name HoleRampPiece
extends HolePiece
## A stretch of a flexible ramp, between two sections of its shape. A ramp is long and may bend
## round in front of the ball: a cutout keeps or cuts each stretch on its own. TILE-14, SCN-07.

## A triangle smaller than this, in square metres, is no floor.
const _MIN_AREA: float = 0.0000001

## The shape of the whole ramp.
var shape: HoleRampShape
## Which stretch it is: it starts at the section with this number.
var section: int
## Where the ramp joins tiles, for its first and its last stretch. Null for the others.
var end: HoleRampEnd = null

## The two triangles of its floor, each as its three corners in the world.
var _triangles: Array[PackedVector3Array] = []
var _outline: PackedVector2Array


func _init(ramp: HoleRamp, ramp_shape: HoleRampShape, first_section: int, tile_size: float) -> void:
	shape = ramp_shape
	lowest_layer = mini(ramp.from.layer, ramp.to.layer)
	highest_layer = maxi(ramp.from.layer, ramp.to.layer)
	section = first_section
	if section == 0:
		end = ramp.from
	elif section == HoleRampShape.SEGMENTS - 1:
		end = ramp.to
	var left: Vector3 = shape.lefts[section]
	var right: Vector3 = shape.rights[section]
	var next_left: Vector3 = shape.lefts[section + 1]
	var next_right: Vector3 = shape.rights[section + 1]
	_triangles.append(PackedVector3Array([left, right, next_left]))
	_triangles.append(PackedVector3Array([next_left, next_right, right]))
	_outline = outline_round(
		[_on_ground(left), _on_ground(right), _on_ground(next_right), _on_ground(next_left)]
	)
	var middle: Vector3 = shape.centres[section].lerp(shape.centres[section + 1], 0.5)
	cells.append(Vector2i((Vector2(middle.x, middle.z) / tile_size).round()))


## The height of the floor there: the higher one where a tight bend folds it over itself. Beside
## the floor, it is as if the nearer triangle went on.
func floor_at(place: Vector2) -> float:
	var height: float = -INF
	var nearest: float = -INF
	for triangle: PackedVector3Array in _triangles:
		var weights: Vector3 = _weights(triangle, place)
		if not weights.is_finite():
			continue
		var here: float = (
			triangle[0].y * weights.x + triangle[1].y * weights.y + triangle[2].y * weights.z
		)
		# Below 0, how far outside the triangle the place is.
		var inside: float = minf(minf(weights.x, weights.y), minf(weights.z, 0.0))
		if inside > nearest or (is_equal_approx(inside, nearest) and here > height):
			nearest = inside
			height = here
	# A ramp of no length has no floor to measure.
	return height if is_finite(height) else shape.centres[section].y


func floor_over(_cell: Vector2i) -> PackedVector2Array:
	return _outline


## Whether [param place], on the ground of the world, is on it.
func covers(place: Vector2) -> bool:
	return _triangles.any(
		func(triangle: PackedVector3Array) -> bool:
			var weights: Vector3 = _weights(triangle, place)
			return weights.is_finite() and minf(weights.x, minf(weights.y, weights.z)) >= 0.0
	)


## The line where the ramp meets the tiles of [member end], from left to right.
func join() -> PackedVector3Array:
	var at: int = 0 if section == 0 else section + 1
	return PackedVector3Array([shape.lefts[at], shape.rights[at]])


## How much each corner of [param triangle] counts at [param place]: all from 0 to 1 inside it.
## Not finite for a triangle without area.
func _weights(triangle: PackedVector3Array, place: Vector2) -> Vector3:
	var first: Vector2 = _on_ground(triangle[0])
	var second: Vector2 = _on_ground(triangle[1])
	var third: Vector2 = _on_ground(triangle[2])
	var area: float = (second - first).cross(third - first)
	if absf(area) < _MIN_AREA:
		return Vector3.INF
	var by_second: float = (place - first).cross(third - first) / area
	var by_third: float = (second - first).cross(place - first) / area
	return Vector3(1.0 - by_second - by_third, by_second, by_third)


func _on_ground(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
