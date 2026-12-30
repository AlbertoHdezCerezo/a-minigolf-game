extends GdUnitTestSuite
## Tee: it says where a ball rests on it, one radius above the floor it stands on, wherever it
## stands and however it is turned. FLOW-01, FLOW-03, ARC-05.

const TEE_SCENE: PackedScene = preload("res://scenes/core/world/tee/tee.tscn")
const PLACE: Vector3 = Vector3(2.0, 1.0, -3.0)
const RADIUS: float = 0.021
const TOLERANCE: Vector3 = Vector3.ONE * 0.0001

var _tee: Tee


func before_test() -> void:
	_tee = TEE_SCENE.instantiate()
	add_child(_tee)
	auto_free(_tee)
	_tee.global_position = PLACE


func test_the_ball_rests_one_radius_above_the_tee() -> void:
	assert_vector(_tee.ball_position(RADIUS)).is_equal_approx(
		PLACE + Vector3.UP * RADIUS, TOLERANCE
	)


func test_the_ball_rests_along_the_tees_own_up_on_a_tilted_tee() -> void:
	_tee.rotation.z = PI / 2.0

	assert_vector(_tee.ball_position(RADIUS)).is_equal_approx(
		PLACE + Vector3.LEFT * RADIUS, TOLERANCE
	)
