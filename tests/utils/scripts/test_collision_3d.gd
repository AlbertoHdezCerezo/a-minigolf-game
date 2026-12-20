extends GdUnitTestSuite
## Collision3D: what a rigid body reads of a contact in a physics step, whatever side it hits
## from, and the slope it tells from a surface's normal. ARC-08.

const RADIUS: float = 0.1
const TOLERANCE: float = 0.01
const MAX_STEPS: int = 240

var _body: Probe


## A ball that keeps the hardest collision it has read.
class Probe:
	extends RigidBody3D

	var hardest: Collision3D
	var _velocity_before: Vector3 = Vector3.ZERO

	func _integrate_forces(body_physics_state: PhysicsDirectBodyState3D) -> void:
		for collision: Collision3D in Collision3D.from_body(self, _velocity_before):
			if hardest == null or collision.speed > hardest.speed:
				hardest = collision
		_velocity_before = body_physics_state.linear_velocity


func before_test() -> void:
	_body = auto_free(Probe.new())
	_body.contact_monitor = true
	_body.max_contacts_reported = 4
	_body.gravity_scale = 0.0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	_body.add_child(shape)


func test_a_hit_from_above_tells_where_how_hard_and_against_what() -> void:
	var block: StaticBody3D = _add_block(Vector3.DOWN * 0.5)
	_throw(Vector3.UP * 0.5, Vector3.DOWN * 2.0)

	await _step_until_collision()

	var collision: Collision3D = _body.hardest
	assert_vector(collision.point).is_equal_approx(Vector3.ZERO, Vector3.ONE * TOLERANCE)
	assert_vector(collision.normal).is_equal_approx(Vector3.UP, Vector3.ONE * TOLERANCE)
	assert_vector(collision.velocity).is_equal_approx(Vector3.DOWN * 2.0, Vector3.ONE * 0.1)
	assert_float(collision.speed).is_equal_approx(2.0, 0.1)
	assert_object(collision.collider).is_same(block)


func test_a_collision_tells_the_kind_of_surface_its_body_names() -> void:
	var block: StaticBody3D = _add_block(Vector3.DOWN * 0.5)
	block.set_meta(Collision3D.SURFACE_META, &"sand")
	_throw(Vector3.UP * 0.5, Vector3.DOWN * 2.0)

	await _step_until_collision()

	assert_str(_body.hardest.surface).is_equal(&"sand")


func test_a_body_that_names_no_surface_gives_an_empty_one() -> void:
	var block: StaticBody3D = auto_free(StaticBody3D.new())

	assert_str(Collision3D.surface_of(block)).is_equal(&"")
	assert_str(Collision3D.surface_of(null)).is_equal(&"")


func test_a_surface_named_with_something_that_is_no_name_gives_an_empty_one() -> void:
	var block: StaticBody3D = auto_free(StaticBody3D.new())
	block.set_meta(Collision3D.SURFACE_META, 3)

	assert_str(Collision3D.surface_of(block)).is_equal(&"")


func test_a_hit_from_the_side_tells_where_how_hard_and_against_what() -> void:
	var block: StaticBody3D = _add_block(Vector3.RIGHT * 1.0)
	_throw(Vector3.ZERO, Vector3(2.0, 0.0, 1.0))

	await _step_until_collision()

	var collision: Collision3D = _body.hardest
	assert_float(collision.point.x).is_equal_approx(0.5, TOLERANCE)
	assert_vector(collision.normal).is_equal_approx(Vector3.LEFT, Vector3.ONE * TOLERANCE)
	assert_vector(collision.velocity).is_equal_approx(Vector3(2.0, 0.0, 1.0), Vector3.ONE * 0.1)
	assert_float(collision.speed).is_equal_approx(2.0, 0.1)  # only the part into the surface
	assert_object(collision.collider).is_same(block)


func test_the_slope_is_the_angle_between_the_normal_and_straight_up() -> void:
	var collision: Collision3D = Collision3D.new()

	collision.normal = Vector3.UP
	var flat: float = collision.get_slope_degrees()
	collision.normal = Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(30.0))
	var tilted: float = collision.get_slope_degrees()
	collision.normal = Vector3.LEFT
	var upright: float = collision.get_slope_degrees()

	assert_float(flat).is_equal_approx(0.0, 0.001)
	assert_float(tilted).is_equal_approx(30.0, 0.001)
	assert_float(upright).is_equal_approx(90.0, 0.001)


## A static cube of side 1 with its middle at `center`.
func _add_block(center: Vector3) -> StaticBody3D:
	var block: StaticBody3D = auto_free(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	block.add_child(shape)
	block.position = center
	add_child(block)
	return block


func _throw(from: Vector3, velocity: Vector3) -> void:
	_body.position = from
	_body.linear_velocity = velocity
	add_child(_body)


func _step_until_collision() -> void:
	for step: int in MAX_STEPS:
		await get_tree().physics_frame
		if _body.hardest != null:
			return
