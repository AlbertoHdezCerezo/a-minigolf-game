class_name PrismMesher
extends RefCounted
## Turns blocks that stand side by side into triangles with nothing hidden between them. A
## block is a prism: an outline on the ground, a height at each corner for its top and one for
## its bottom. Add the blocks, then ask for the triangles of each tag.
##
## [codeblock]
## var mesher := PrismMesher.new()
## mesher.add_prism(outline, tops, bottoms, &"floor", &"ground")
## var floor_triangles: PackedVector3Array = mesher.triangles(&"floor")
## [/codeblock]
##
## Tops are kept whole. A side that stands on a grid line (along X or along Z) loses the part
## another block's side covers from the other direction: two blocks of the same height share
## no face, and a higher block shows only what rises above its neighbour. A cover that touches
## no edge of a side (a small block against the middle of a large face) hides nothing: the
## side stays whole. Sides at other angles are kept whole. Tops are expected flat: four
## corners off one plane are split along whichever diagonal the triangulation picks. Bottoms
## are made only when asked for, and kept whole: nothing looks at a block from below, but
## something may look into one.
## Triangles come out as three corners each, clockwise seen from outside, which is the side
## Godot draws; [method normals] gives the matching flat normals.

## Two coordinates closer than this are on the same line.
const _SNAP: float = 0.00001
## A triangle smaller than this, in square metres, is left out.
const _MIN_AREA: float = 0.0000001

const _ALONG_X: int = 0
const _ALONG_Z: int = 1

## The triangles that never change, by tag: tops, sides at an angle and triangles added alone.
var _whole: Dictionary[StringName, PackedVector3Array] = {}
## What is left of the sides on grid lines, by tag. Made again when a block was added since.
var _clipped: Dictionary[StringName, PackedVector3Array] = {}
## The sides on grid lines, by line: `[axis, snapped place]` to a list of `_Side`.
var _sides: Dictionary[Vector2i, Array] = {}
var _is_clipped: bool = true


## Returns a normal for each corner of [param corners], three by three: the flat normal of the
## triangle the corner belongs to.
static func normals(corners: PackedVector3Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	result.resize(corners.size())
	for index: int in range(0, corners.size() - 2, 3):
		var normal: Vector3 = _normal(corners[index], corners[index + 1], corners[index + 2])
		result[index] = normal
		result[index + 1] = normal
		result[index + 2] = normal
	return result


static func _normal(first: Vector3, second: Vector3, third: Vector3) -> Vector3:
	return (third - first).cross(second - first).normalized()


## Adds a block. [param outline] is its shape on the ground (x, z), without holes;
## [param tops] and [param bottoms] give the height of each of its corners. Its top goes to
## [param top_tag], or is left out when the tag is empty; its sides go to [param side_tag]. Its
## bottom goes to [param bottom_tag], if there is one and the block has any height.
func add_prism(
	outline: PackedVector2Array,
	tops: PackedFloat64Array,
	bottoms: PackedFloat64Array,
	top_tag: StringName,
	side_tag: StringName,
	bottom_tag: StringName = &"",
) -> void:
	assert(outline.size() >= 3 and tops.size() == outline.size() and bottoms.size() == tops.size())
	_is_clipped = false
	if Geometry2D.is_polygon_clockwise(outline):
		outline = outline.duplicate()
		outline.reverse()
		tops = tops.duplicate()
		tops.reverse()
		bottoms = bottoms.duplicate()
		bottoms.reverse()
	if not top_tag.is_empty():
		_add_face(outline, tops, top_tag, Vector3.UP)
	var has_height: bool = false
	for index: int in outline.size():
		has_height = has_height or tops[index] > bottoms[index]
		var next: int = (index + 1) % outline.size()
		_add_side(
			outline[index],
			outline[next],
			Vector2(bottoms[index], tops[index]),
			Vector2(bottoms[next], tops[next]),
			side_tag
		)
	if has_height and not bottom_tag.is_empty():
		_add_face(outline, bottoms, bottom_tag, Vector3.DOWN)


## Returns the triangles tagged [param tag], three corners each.
func triangles(tag: StringName) -> PackedVector3Array:
	if not _is_clipped:
		_clip_sides()
	var result := PackedVector3Array()
	if _whole.has(tag):
		result.append_array(_whole[tag])
	if _clipped.has(tag):
		result.append_array(_clipped[tag])
	return result


## Adds a triangle of its own to [param tag], wound so that it is drawn from the side
## [param outward] points to. For the shapes that are no prism.
func add_triangle(
	tag: StringName, first: Vector3, second: Vector3, third: Vector3, outward: Vector3
) -> void:
	_append(_whole, tag, first, second, third, outward)


## Adds a standing face of its own to [param tag], from [param from] to [param to] on the
## ground (x, z), each end with its bottom (x) and top (y) heights. It is seen from the left
## of the way it runs, and on a grid line it is clipped as the sides of blocks are. For the
## shapes that are no prism.
func add_side(
	from: Vector2, to: Vector2, from_heights: Vector2, to_heights: Vector2, tag: StringName
) -> void:
	_is_clipped = false
	_add_side(from, to, from_heights, to_heights, tag)


## Adds the outline at [param heights], drawn from the side [param outward] points to.
func _add_face(
	outline: PackedVector2Array, heights: PackedFloat64Array, tag: StringName, outward: Vector3
) -> void:
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for index: int in range(0, indices.size() - 2, 3):
		var corners: Array[Vector3] = []
		for corner: int in 3:
			var point: int = indices[index + corner]
			corners.append(Vector3(outline[point].x, heights[point], outline[point].y))
		add_triangle(tag, corners[0], corners[1], corners[2], outward)


## Keeps one side of a block, from [param from] to [param to] on the ground, each end with
## its bottom (x) and top (y) heights. The outline runs clockwise seen from above, so outside is to
## the left of the way it runs.
func _add_side(
	from: Vector2, to: Vector2, from_heights: Vector2, to_heights: Vector2, tag: StringName
) -> void:
	if from_heights.y - from_heights.x < _SNAP and to_heights.y - to_heights.x < _SNAP:
		return  # no height at either end: nothing to show
	var along: Vector2 = to - from
	var outward := Vector3(along.y, 0.0, -along.x).normalized()
	var is_along_x: bool = absf(along.y) < _SNAP
	var is_along_z: bool = absf(along.x) < _SNAP
	if is_along_x == is_along_z:
		# At an angle (or no length at all): nothing is clipped against it.
		var low_from := Vector3(from.x, from_heights.x, from.y)
		var low_to := Vector3(to.x, to_heights.x, to.y)
		var high_from := Vector3(from.x, from_heights.y, from.y)
		var high_to := Vector3(to.x, to_heights.y, to.y)
		add_triangle(tag, low_from, low_to, high_to, outward)
		add_triangle(tag, low_from, high_to, high_from, outward)
		return
	var side := _Side.new()
	side.tag = tag
	side.outward = outward
	side.axis = _ALONG_X if is_along_x else _ALONG_Z
	side.place = from.y if is_along_x else from.x
	var start: float = from.x if is_along_x else from.y
	var end: float = to.x if is_along_x else to.y
	side.from = minf(start, end)
	side.to = maxf(start, end)
	side.shape = PackedVector2Array(
		[
			Vector2(start, from_heights.x),
			Vector2(end, to_heights.x),
			Vector2(end, to_heights.y),
			Vector2(start, from_heights.y),
		]
	)
	var line := Vector2i(side.axis, roundi(side.place / _SNAP))
	if not _sides.has(line):
		_sides[line] = []
	_sides[line].append(side)


## Cuts from every side what the sides facing it cover, and makes triangles of the rest.
func _clip_sides() -> void:
	_is_clipped = true
	_clipped.clear()
	for line: Vector2i in _sides:
		var sides: Array[_Side] = []
		sides.assign(_sides[line])
		# In the order they start, a side meets only its neighbours in the list: the ones
		# after it that start before it ends, and the ones before it within the longest side.
		sides.sort_custom(_starts_before)
		var longest: float = 0.0
		for side: _Side in sides:
			longest = maxf(longest, side.to - side.from)
		for index: int in sides.size():
			var side: _Side = sides[index]
			var pieces: Array[PackedVector2Array] = [side.shape]
			var other: int = index + 1
			while other < sides.size() and sides[other].from < side.to - _SNAP:
				pieces = _cut_if_facing(pieces, side, sides[other])
				other += 1
			other = index - 1
			while other >= 0 and sides[other].from > side.from - longest - _SNAP:
				pieces = _cut_if_facing(pieces, side, sides[other])
				other -= 1
			for piece: PackedVector2Array in pieces:
				_add_piece(side, piece)


func _starts_before(first: _Side, second: _Side) -> bool:
	return first.from < second.from


func _cut_if_facing(
	pieces: Array[PackedVector2Array], side: _Side, other: _Side
) -> Array[PackedVector2Array]:
	if other.outward.dot(side.outward) < 0.0 and other.overlaps(side):
		return _cut(pieces, other.shape)
	return pieces


func _cut(
	pieces: Array[PackedVector2Array], cover: PackedVector2Array
) -> Array[PackedVector2Array]:
	var rest: Array[PackedVector2Array] = []
	for piece: PackedVector2Array in pieces:
		for part: PackedVector2Array in Geometry2D.clip_polygons(piece, cover):
			# A cover that lies inside a piece comes back as the piece and, clockwise, the
			# hole: the hole is not a piece to draw, so that side stays whole.
			if not Geometry2D.is_polygon_clockwise(part):
				rest.append(part)
	return rest


func _add_piece(side: _Side, piece: PackedVector2Array) -> void:
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(piece)
	for index: int in range(0, indices.size() - 2, 3):
		_append(
			_clipped,
			side.tag,
			side.in_space(piece[indices[index]]),
			side.in_space(piece[indices[index + 1]]),
			side.in_space(piece[indices[index + 2]]),
			side.outward
		)


## Keeps a triangle in [param store], wound so that it is drawn from the side
## [param outward] points to. One with no area is left out.
func _append(
	store: Dictionary[StringName, PackedVector3Array],
	tag: StringName,
	first: Vector3,
	second: Vector3,
	third: Vector3,
	outward: Vector3,
) -> void:
	if (second - first).cross(third - first).length() * 0.5 < _MIN_AREA:
		return
	if not store.has(tag):
		store[tag] = PackedVector3Array()
	if _normal(first, second, third).dot(outward) < 0.0:
		store[tag].append_array([first, third, second])
	else:
		store[tag].append_array([first, second, third])


## One side of a block that stands on a grid line.
class _Side:
	extends RefCounted
	var tag: StringName
	var outward: Vector3
	var axis: int
	## Where the line is: its z when it runs along X, its x when it runs along Z.
	var place: float
	## The side seen flat: x is the place along the line, y the height.
	var shape: PackedVector2Array
	## Where the side starts and ends along the line.
	var from: float
	var to: float

	## Whether [param other] reaches along the line somewhere this side does.
	func overlaps(other: _Side) -> bool:
		return from < other.to - _SNAP and other.from < to - _SNAP

	## A point of [member shape] back in the world.
	func in_space(point: Vector2) -> Vector3:
		if axis == _ALONG_X:
			return Vector3(point.x, point.y, place)
		return Vector3(place, point.y, point.x)
