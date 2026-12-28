class_name PaperMesher
extends RefCounted
## Makes the shapes paper is cut in, as meshes that face the player (+Z) with their picture on
## the front. One unit is one design pixel. The shaders bend them, so a sheet that bends has
## columns and rows enough to do it smoothly. FRONT-06.

## The points that round each corner.
const _CORNER_POINTS: int = 6
## The flat cut round the front edge faces half outwards, half to the player.
const _CUT_NORMAL: float = 0.7071

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()
var _size: Vector2


## Returns a flat sheet of [param size], with no thickness.
static func sheet(size: Vector2, columns: int = 1, rows: int = 1) -> ArrayMesh:
	var mesher := PaperMesher.new(size)
	var edge: Array[Vector2] = []
	for row: int in rows + 1:
		edge.append(Vector2(size.x / 2.0, lerpf(-size.y, size.y, float(row) / rows) / 2.0))
	mesher._add_face(edge, columns, 0.0)
	return mesher._build()


## Returns a solid sheet of [param size] and [param thickness], standing on z = 0, with round
## corners of [param radius] and a flat cut, [param cut] wide, round its front edge. It has no
## back unless [param has_back].
static func slab(
	size: Vector2,
	radius: float,
	thickness: float,
	cut: float,
	columns: int = 1,
	rows: int = 1,
	has_back: bool = false
) -> ArrayMesh:
	var mesher := PaperMesher.new(size)
	mesher._add_face(mesher._right_edge(radius, cut, rows), columns, thickness)
	var divisions := Vector2i(columns, rows)
	mesher._add_wall(radius, divisions, Vector2(0.0, 0.0), Vector2(0.0, thickness - cut), 0.0)
	mesher._add_wall(
		radius, divisions, Vector2(0.0, thickness - cut), Vector2(cut, thickness), _CUT_NORMAL
	)
	if has_back:
		mesher._add_face(mesher._right_edge(radius, 0.0, rows), columns, 0.0, true)
	return mesher._build()


func _init(size: Vector2) -> void:
	_size = size


## The right edge of the outline, from its foot to its top, [param inset] in from it.
func _right_edge(radius: float, inset: float, rows: int) -> Array[Vector2]:
	var round_by: float = maxf(radius - inset, 0.01)
	var corner: Vector2 = _size / 2.0 - Vector2.ONE * (inset + round_by)
	var edge: Array[Vector2] = []
	for point: int in _CORNER_POINTS + 1:
		var angle: float = (float(point) / _CORNER_POINTS - 1.0) * PI / 2.0
		edge.append(Vector2(corner.x, -corner.y) + Vector2.from_angle(angle) * round_by)
	for row: int in range(1, rows):
		edge.append(Vector2(corner.x + round_by, lerpf(-corner.y, corner.y, float(row) / rows)))
	for point: int in _CORNER_POINTS + 1:
		var angle: float = float(point) / _CORNER_POINTS * PI / 2.0
		edge.append(corner + Vector2.from_angle(angle) * round_by)
	return edge


## Adds the front of a shape at [param height], or its back: rows of points from its right
## edge to the same edge mirrored.
func _add_face(edge: Array[Vector2], columns: int, height: float, is_back: bool = false) -> void:
	var first: int = _points.size()
	var normal: Vector3 = Vector3.FORWARD if is_back else Vector3.BACK
	for point: Vector2 in edge:
		for column: int in columns + 1:
			var across: float = lerpf(-point.x, point.x, float(column) / columns)
			_add_point(Vector3(across, point.y, height), normal)
	for row: int in edge.size() - 1:
		for column: int in columns:
			var corner: int = first + row * (columns + 1) + column
			_add_quad(corner, corner + 1, corner + columns + 2, corner + columns + 1, is_back)


## Adds the band round the shape between two outlines, each given as how far in (x) and how
## high (y) it lies. [param tilt] is how much the band faces the player.
func _add_wall(
	radius: float, divisions: Vector2i, low: Vector2, high: Vector2, tilt: float
) -> void:
	var first: int = _points.size()
	var outward_share: float = sqrt(1.0 - tilt * tilt)
	var outer: Array[Vector2] = _outline(radius, low.x, divisions)
	var inner: Array[Vector2] = _outline(radius, high.x, divisions)
	for index: int in outer.size():
		var outward: Vector2 = _outward(outer[index], radius) * outward_share
		var normal := Vector3(outward.x, outward.y, tilt)
		_add_point(Vector3(outer[index].x, outer[index].y, low.y), normal)
		_add_point(Vector3(inner[index].x, inner[index].y, high.y), normal)
	for index: int in outer.size():
		var from: int = first + index * 2
		var to: int = first + (index + 1) % outer.size() * 2
		_add_quad(from, to, to + 1, from + 1, false)


## The whole outline, counterclockwise from the foot of the right edge. It has the columns and
## the rows of the front, so that both bend alike.
func _outline(radius: float, inset: float, divisions: Vector2i) -> Array[Vector2]:
	var edge: Array[Vector2] = _right_edge(radius, inset, divisions.y)
	var top: Vector2 = edge[-1]
	var foot: Vector2 = edge[0]
	var outline: Array[Vector2] = edge.duplicate()
	for column: int in range(1, divisions.x):
		outline.append(Vector2(lerpf(top.x, -top.x, float(column) / divisions.x), top.y))
	for index: int in range(edge.size() - 1, -1, -1):
		outline.append(Vector2(-edge[index].x, edge[index].y))
	for column: int in range(1, divisions.x):
		outline.append(Vector2(lerpf(-foot.x, foot.x, float(column) / divisions.x), foot.y))
	return outline


## Which way the outline faces at [param point].
func _outward(point: Vector2, radius: float) -> Vector2:
	var corner: Vector2 = _size / 2.0 - Vector2.ONE * radius
	var beyond: Vector2 = (point.abs() - corner).max(Vector2.ZERO)
	return (beyond * point.sign()).normalized()


func _add_point(point: Vector3, normal: Vector3) -> void:
	_points.append(point)
	_normals.append(normal)
	_uvs.append(Vector2(point.x / _size.x + 0.5, 0.5 - point.y / _size.y))


## Adds two triangles. The corners are given counterclockwise as the player sees them; Godot
## draws the side its triangles run clockwise on.
func _add_quad(first: int, second: int, third: int, fourth: int, is_back: bool) -> void:
	if is_back:
		_indices.append_array([first, second, third, first, third, fourth])
	else:
		_indices.append_array([first, third, second, first, fourth, third])


func _build() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
