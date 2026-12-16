extends Node3D
## Small pieces of a hole, built in code, for the ball physics tests to roll on: floors, walls,
## ramps, a floor made of many triangles and a floor with a cup. Floors and ramps go on the
## "ground" layer, walls on the "walls" layer.

const GROUND_LAYER: int = 1
const WALLS_LAYER: int = 2
const FLOOR_THICKNESS: float = 0.2
const CUP_SEGMENTS: int = 32


## A flat floor whose top face is centred on `top_center`, `size` wide along x and z.
func add_floor(top_center: Vector3, size: Vector2) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(size.x, FLOOR_THICKNESS, size.y)
	_add_body(box, top_center + Vector3.DOWN * FLOOR_THICKNESS * 0.5, 0.0, GROUND_LAYER)


## A wall centred on `center`, turned `yaw_degrees` around the vertical.
func add_wall(center: Vector3, size: Vector3, yaw_degrees: float = 0.0) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	_add_body(box, center, yaw_degrees, WALLS_LAYER)


## A ramp that starts at `start` and climbs `rise` over `length` along +x, `width` wide.
func add_ramp(start: Vector3, length: float, rise: float, width: float) -> void:
	var wedge: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	var half: float = width * 0.5
	wedge.points = PackedVector3Array(
		[
			Vector3(0.0, 0.0, -half),
			Vector3(0.0, 0.0, half),
			Vector3(length, 0.0, -half),
			Vector3(length, 0.0, half),
			Vector3(length, rise, -half),
			Vector3(length, rise, half),
		]
	)
	_add_body(wedge, start, 0.0, GROUND_LAYER)


## A flat floor made of `cells` x `cells` squares of two triangles each, as a baked mesh is.
func add_triangle_floor(top_center: Vector3, size: float, cells: int) -> void:
	var faces: PackedVector3Array = PackedVector3Array()
	var cell: float = size / cells
	var corner: Vector3 = Vector3(-size * 0.5, 0.0, -size * 0.5)
	for column: int in cells:
		for row: int in cells:
			var a: Vector3 = corner + Vector3(column * cell, 0.0, row * cell)
			var b: Vector3 = a + Vector3(cell, 0.0, 0.0)
			var c: Vector3 = a + Vector3(cell, 0.0, cell)
			var d: Vector3 = a + Vector3(0.0, 0.0, cell)
			faces.append_array(
				[a, b, c, a, c, d] if (column + row) % 2 == 0 else [a, b, d, b, c, d]
			)
	_add_triangles(faces, top_center)


## A square floor, `size` wide, with a round cup of `cup_radius` and `cup_depth` in its centre.
func add_cup_floor(top_center: Vector3, size: float, cup_radius: float, cup_depth: float) -> void:
	var faces: PackedVector3Array = PackedVector3Array()
	var bottom: Vector3 = Vector3.DOWN * cup_depth
	for segment: int in CUP_SEGMENTS:
		var from_angle: float = TAU * segment / CUP_SEGMENTS
		var to_angle: float = TAU * (segment + 1) / CUP_SEGMENTS
		var from_rim: Vector3 = Vector3(cos(from_angle), 0.0, sin(from_angle)) * cup_radius
		var to_rim: Vector3 = Vector3(cos(to_angle), 0.0, sin(to_angle)) * cup_radius
		var from_side: Vector3 = _on_square(from_angle, size * 0.5)
		var to_side: Vector3 = _on_square(to_angle, size * 0.5)
		faces.append_array([from_rim, from_side, to_side, from_rim, to_side, to_rim])
		faces.append_array(
			[from_rim, to_rim, to_rim + bottom, from_rim, to_rim + bottom, from_rim + bottom]
		)
		faces.append_array([bottom, from_rim + bottom, to_rim + bottom])
	_add_triangles(faces, top_center)


## The point where the direction at `angle` leaves a square of `half_size` around the origin.
func _on_square(angle: float, half_size: float) -> Vector3:
	var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	return direction * (half_size / maxf(absf(direction.x), absf(direction.z)))


func _add_triangles(faces: PackedVector3Array, origin: Vector3) -> void:
	var mesh: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(faces)
	_add_body(mesh, origin, 0.0, GROUND_LAYER)


func _add_body(shape: Shape3D, origin: Vector3, yaw_degrees: float, layer: int) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = origin
	body.rotation_degrees.y = yaw_degrees
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
