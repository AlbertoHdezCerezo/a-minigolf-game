class_name KeptPartsFinder
extends RefCounted
## Finds which parts of a hole stay whole in the ball's cutout: the floor the ball can go on
## to, as far as it shows in the circle, with the ground under it and its walls. SCN-07.
##
## [codeblock]
## var finder := KeptPartsFinder.new(build.tiles, hole, grid)
## cutout.kept_parts = finder.find(ball, points, top, view_ray, radius)
## [/codeblock]
##
## It goes from the tile under the ball to those the ball reaches from it
## (ReachableTilesFinder). A tile whose ground hides the ball is cut and ends the way; walls
## that hide the ball are cut without their tile.
##
## Everything is measured on the ground, as the cutout's shader does: a point of the hole is
## slid along the camera's view until it is as high as the ball.

var _reachable: ReachableTilesFinder
var _grounds: Dictionary[PlacedTile, Array] = {}
var _walls: Dictionary[PlacedTile, Array] = {}


## Takes the tiles of a build and the hole they are from.
func _init(tiles: Array[PlacedTile], hole: HoleData, grid: CourseGridData) -> void:
	_reachable = ReachableTilesFinder.new(tiles, grid)
	var half: float = grid.tile_size * 0.5
	var square: PackedVector2Array = [
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)
	]
	for tile: PlacedTile in tiles:
		var grounds: Array[_Block] = []
		for cell: Vector2i in tile.cells:
			var outline: PackedVector2Array = (
				Transform2D(0.0, Vector2(cell) * grid.tile_size) * square
			)
			var depth: float = INF if hole.has_ground(cell) else grid.height_step
			grounds.append(_Block.new(tile, outline, 0.0, depth))
		_grounds[tile] = grounds
		var walls: Array[_Block] = []
		for outline: PackedVector2Array in tile.walls:
			for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(outline):
				walls.append(_Block.new(tile, piece, grid.wall_height, grid.wall_height))
		_walls[tile] = walls


## Returns the numbers of the parts that stay whole for a ball at [param ball], seen along
## [param view_ray]. [param points] are the points of the ball that must show, [param top] is
## the height of its top and [param radius] the radius of the circle.
func find(
	ball: Vector3, points: PackedVector3Array, top: float, view_ray: Vector3, radius: float
) -> Array[int]:
	var parts: Array[int] = []
	# By its top, so a ball that drops into the cup is on the cup's tile until it is all in.
	var start: PlacedTile = _reachable.find_under(Vector3(ball.x, top, ball.z))
	# A camera that doesn't look down sees no circle on the ground.
	if start == null or view_ray.y >= 0.0:
		return parts
	# Only what is higher than the ball is ever cut.
	var seen := PackedVector2Array()
	for point: Vector3 in points:
		seen.append(_slide(point, top, view_ray))
	var hides: Callable = func(block: _Block) -> bool: return block.hides(seen, top, view_ray)
	var shows: Callable = func(block: _Block) -> bool:
		return block.shows_near(ball, view_ray, radius)
	var can_enter: Callable = func(tile: PlacedTile) -> bool:
		return _grounds[tile].any(shows) and not _grounds[tile].any(hides)
	for tile: PlacedTile in _reachable.find_from(start, can_enter):
		parts.append(tile.ground_part)
		if not _walls[tile].any(hides):
			parts.append(tile.walls_part)
	return parts


## Where [param point] is on the ground once slid along [param view_ray] to [param height].
static func _slide(point: Vector3, height: float, view_ray: Vector3) -> Vector2:
	var slid: Vector3 = point + view_ray * ((height - point.y) / view_ray.y)
	return Vector2(slid.x, slid.z)


## A piece of a tile, with a convex outline: ground under a floor, or a wall on it.
class _Block:
	extends RefCounted
	var _outline: PackedVector2Array
	var _tops := PackedFloat64Array()
	var _depth: float

	## Its top is [param rise] above the floor of [param tile], and it is [param depth] deep.
	func _init(tile: PlacedTile, outline: PackedVector2Array, rise: float, depth: float) -> void:
		_outline = outline
		_depth = depth
		for corner: Vector2 in outline:
			_tops.append(tile.floor_at(corner) + rise)

	## Whether the part of the block above [param height] stands between the camera and one of
	## [param places], which are on the ground at that height.
	func hides(places: PackedVector2Array, height: float, view_ray: Vector3) -> bool:
		var silhouette := PackedVector2Array()
		for index: int in _outline.size():
			var next: int = (index + 1) % _outline.size()
			if _tops[index] > height:
				silhouette.append(_corner(index, _tops[index], height, view_ray))
				var bottom: float = maxf(_tops[index] - _depth, height)
				silhouette.append(_corner(index, bottom, height, view_ray))
			# Where the top and the bottom of the block go through that height.
			for drop: float in [0.0, _depth]:
				var above: float = _tops[index] - drop - height
				var next_above: float = _tops[next] - drop - height
				if above * next_above < 0.0:
					var share: float = above / (above - next_above)
					silhouette.append(_outline[index].lerp(_outline[next], share))
		var hull: PackedVector2Array = Geometry2D.convex_hull(silhouette)
		for place: Vector2 in places:
			if hull.size() > 2 and Geometry2D.is_point_in_polygon(place, hull):
				return true
		return false

	## Whether the top of the block shows within [param radius] of [param centre].
	func shows_near(centre: Vector3, view_ray: Vector3, radius: float) -> bool:
		var place := Vector2(centre.x, centre.z)
		var shape := PackedVector2Array()
		for index: int in _outline.size():
			shape.append(_corner(index, _tops[index], centre.y, view_ray))
		if Geometry2D.is_point_in_polygon(place, shape):
			return true
		for index: int in shape.size():
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
				place, shape[index], shape[(index + 1) % shape.size()]
			)
			if nearest.distance_to(place) < radius:
				return true
		return false

	func _corner(index: int, at: float, height: float, view_ray: Vector3) -> Vector2:
		var corner: Vector2 = _outline[index]
		return KeptPartsFinder._slide(Vector3(corner.x, at, corner.y), height, view_ray)
