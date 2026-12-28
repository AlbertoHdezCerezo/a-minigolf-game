class_name NotebookMesher
extends RefCounted
## Makes the wire of a notebook and the pens that lie in it, as meshes of flat faces with their
## colours in the vertices. FRONT-06.

## How smooth the loops of the wire are: the pieces round each, and the sides of the wire.
const _LOOP_PIECES: int = 26
const _WIRE_SIDES: int = 6
## The ink of a clear barrel shows between these shares of a face.
const _INK := Vector2(0.25, 0.75)

var _tool := SurfaceTool.new()


## Returns a pen along x, its point to the right.
static func pen(data: PenData) -> ArrayMesh:
	var mesher := NotebookMesher.new()
	for part: PenPart in data.parts:
		for side: int in part.sides:
			mesher._add_pen_face(part, side)
	return mesher._tool.commit()


## Returns the wire: a pair of loops of [param radius] round the x axis at each of
## [param places], [param thickness] being the radius of the wire itself.
static func wire(
	places: PackedFloat32Array, pair_gap: float, radius: float, thickness: float, color: Color
) -> ArrayMesh:
	var mesher := NotebookMesher.new()
	mesher._tool.set_color(color)
	for place: float in places:
		for side: float in [-0.5, 0.5]:
			mesher._add_loop(place + side * pair_gap, radius, thickness)
	return mesher._tool.commit()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func _add_pen_face(part: PenPart, side: int) -> void:
	var is_other: bool = side % 2 == 1
	var has_ink: bool = is_other and part.ink_color.a > 0.0
	_tool.set_color(part.other_color if is_other and part.other_color.a > 0.0 else part.color)
	if not has_ink:
		_add_pen_strip(part, side, 0.0, 1.0)
		return
	_add_pen_strip(part, side, 0.0, _INK.x)
	_add_pen_strip(part, side, _INK.y, 1.0)
	_tool.set_color(part.ink_color)
	_add_pen_strip(part, side, _INK.x, _INK.y)


## Adds the strip of a face between two shares of its width.
func _add_pen_strip(part: PenPart, side: int, first: float, last: float) -> void:
	var from := Vector2.from_angle((side + 0.5) / part.sides * TAU)
	var to := Vector2.from_angle((side + 1.5) / part.sides * TAU)
	var low: Vector2 = from.lerp(to, first)
	var high: Vector2 = from.lerp(to, last)
	_add_face(
		_round_x(part.from, low),
		_round_x(part.from, high),
		_round_x(part.to, high),
		_round_x(part.to, low)
	)


## A point round the x axis: [param along] is where and how far from it, [param way] which way.
func _round_x(along: Vector2, way: Vector2) -> Vector3:
	return Vector3(along.x, way.x * along.y, way.y * along.y)


func _add_loop(place: float, radius: float, thickness: float) -> void:
	for piece: int in _LOOP_PIECES:
		for side: int in _WIRE_SIDES:
			_add_face(
				_on_loop(place, radius, thickness, piece, side),
				_on_loop(place, radius, thickness, piece + 1, side),
				_on_loop(place, radius, thickness, piece + 1, side + 1),
				_on_loop(place, radius, thickness, piece, side + 1)
			)


func _on_loop(place: float, radius: float, thickness: float, piece: int, side: int) -> Vector3:
	var across := Vector2.from_angle((side + 0.5) / _WIRE_SIDES * TAU) * thickness
	var round_by := Vector2.from_angle(float(piece) / _LOOP_PIECES * TAU) * (radius + across.x)
	return Vector3(place + across.y, round_by.x, round_by.y)


## Adds a flat face, seen from both sides. One of its ends can be a point.
func _add_face(first: Vector3, second: Vector3, third: Vector3, fourth: Vector3) -> void:
	var normal: Vector3 = (second - first).cross(third - first)
	if normal.is_zero_approx():
		normal = (third - first).cross(fourth - first)
	_tool.set_normal(normal.normalized())
	for point: Vector3 in [first, second, third, first, third, fourth]:
		_tool.add_vertex(point)
