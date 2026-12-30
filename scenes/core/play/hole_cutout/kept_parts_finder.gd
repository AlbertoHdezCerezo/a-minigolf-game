class_name KeptPartsFinder
extends RefCounted
## Finds which parts of a hole stay whole in the ball's cutout: the floor the ball can go on
## to, as far as it shows in the circle, with the ground under it and its walls. SCN-07.
##
## [codeblock]
## var finder := KeptPartsFinder.new(build, hole, grid)
## cutout.kept_parts = finder.find(ball, points, top, view_ray, radius)
## [/codeblock]
##
## It goes from the tile under the ball to those the ball reaches from it
## (ReachableTilesFinder), stretches of flexible ramps among them. One whose ground hides the
## ball is cut and ends the way; walls that hide the ball are cut without the floor they are on.
##
## Everything is measured on the ground, as the cutout's shader does: a point of the hole is
## slid along the camera's view until it is as high as the ball.

var _reachable: ReachableTilesFinder
var _grounds: Dictionary[HolePiece, Array] = {}
var _walls: Dictionary[HolePiece, Array] = {}


## Takes a build and the hole it is made from.
func _init(build: HoleBuild, hole: HoleData, grid: CourseGridData) -> void:
	_reachable = ReachableTilesFinder.new(build.tiles, build.ramps, grid)
	var pieces: Array[HolePiece] = []
	pieces.assign(build.tiles)
	pieces.append_array(build.ramps)
	for piece: HolePiece in pieces:
		var grounds: Array[_Block] = []
		for cell: Vector2i in piece.cells:
			var depth: float = INF if hole.has_ground(cell) else grid.height_step
			grounds.append(_Block.new(piece, piece.floor_over(cell), 0.0, depth))
		_grounds[piece] = grounds
		var walls: Array[_Block] = []
		for outline: PackedVector2Array in piece.walls:
			walls.append(_Block.new(piece, outline, grid.wall_height, grid.wall_height))
		_walls[piece] = walls


## Returns the numbers of the parts that stay whole for a ball at [param ball], seen along
## [param view_ray]. [param points] are the points of the ball that must show, [param top] is
## the height of its top and [param radius] the radius of the circle.
func find(
	ball: Vector3, points: PackedVector3Array, top: float, view_ray: Vector3, radius: float
) -> Array[int]:
	var parts: Array[int] = []
	# By its top, so a ball that drops into the cup is on the cup's tile until it is all in.
	var start: HolePiece = _reachable.find_under(Vector3(ball.x, top, ball.z))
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
	var can_enter: Callable = func(piece: HolePiece) -> bool:
		return _grounds[piece].any(shows) and not _grounds[piece].any(hides)
	for piece: HolePiece in _reachable.find_from(start, can_enter):
		parts.append(piece.ground_part)
		if not _walls[piece].any(hides):
			parts.append(piece.walls_part)
	return parts


## Where [param point] is on the ground once slid along [param view_ray] to [param height].
static func _slide(point: Vector3, height: float, view_ray: Vector3) -> Vector2:
	var slid: Vector3 = point + view_ray * ((height - point.y) / view_ray.y)
	return Vector2(slid.x, slid.z)


## A block of a piece of the hole, with a convex outline: ground under a floor, or a wall on it.
class _Block:
	extends RefCounted
	var _outline: PackedVector2Array
	var _tops := PackedFloat64Array()
	var _depth: float

	## Its top is [param rise] above the floor of [param piece], and it is [param depth] deep.
	func _init(piece: HolePiece, outline: PackedVector2Array, rise: float, depth: float) -> void:
		_outline = outline
		_depth = depth
		for corner: Vector2 in outline:
			_tops.append(piece.floor_at(corner) + rise)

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
