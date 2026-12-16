extends GdUnitTestSuite
## What the BallPhysics suites share: a hole to build, a ball to shoot on it and ways to step
## the physics. It has no tests of its own.

const Fixture := preload("res://tests/scenes/core/ball/test_ball_physics_fixture.gd")
## One physics step at 60 steps per second (ARC-01).
const STEP: float = 1.0 / 60.0
## Long enough for any shot of these tests to finish.
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.001
## The ball rides a hair above the floor; a hop lifts it further than this.
const HOP_TOLERANCE: float = 0.0005
const CUP_RADIUS: float = 0.054
const CUP_DEPTH: float = 0.1
## Enough shots round the cup floor to meet the engine's wrong answers on its thin triangles.
const THIN_TRIANGLE_SHOTS: int = 240
## Floor tiles a fraction of a millimetre out of line, as a baked hole can have.
const UNEVEN_HEIGHTS: PackedFloat32Array = [0.0, 0.0003, -0.0002, 0.0005]

var _config: BallConfig
var _hole: Fixture
var _physics: BallPhysics
var _motion: BallMotionData
var _impacts: Array[BallImpactData] = []


func before_test() -> void:
	_config = BallConfig.new()
	_hole = Fixture.new()
	auto_free(_hole)
	add_child(_hole)
	_physics = BallPhysics.new(_config, _hole.get_world_3d().direct_space_state)
	_motion = BallMotionData.new()
	_impacts.clear()


## Lets the physics server take in the shapes just added, so queries find them.
func _hole_is_ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame


## A ramp from x = 0 up to a ledge 0.15 m high at x = 0.5, with flat floor before and after.
func _add_ramp_up_to_a_ledge() -> void:
	_hole.add_floor(Vector3(-1.0, 0.0, 0.0), Vector2(2.0, 2.0))
	_hole.add_ramp(Vector3.ZERO, 0.5, 0.15, 2.0)
	_hole.add_floor(Vector3(1.5, 0.15, 0.0), Vector2(2.0, 2.0))


## Where the ball's centre is when it sits on a floor of `floor_height` at `x`.
func _on_floor(x: float, floor_height: float = 0.0) -> Vector3:
	return Vector3(x, floor_height + _config.radius, 0.0)


func _place_and_shoot(from: Vector3, velocity: Vector3) -> void:
	_motion.rest_at(from)
	_motion.launch(velocity)


func _step(count: int) -> void:
	for i: int in count:
		_physics.step(_motion, STEP, _impacts)


## Steps until the ball is at rest and returns how many steps it took.
func _step_until_rest() -> int:
	for steps: int in MAX_STEPS:
		if _motion.is_at_rest:
			return steps
		_step(1)
	return MAX_STEPS


## Steps until the ball hits something and returns how fast it was going just before, or 0 if
## it never hits anything.
func _step_until_impact() -> float:
	for i: int in MAX_STEPS:
		var speed_before: float = _motion.velocity.length()
		_step(1)
		if not _impacts.is_empty():
			return speed_before
	return 0.0


## Shoots from `from` and returns where the ball comes to rest.
func _shoot_until_rest(from: Vector3, velocity: Vector3) -> Vector3:
	_place_and_shoot(from, velocity)
	_step_until_rest()
	return _motion.position
