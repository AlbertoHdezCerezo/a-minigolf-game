extends GdUnitTestSuite
## Cup: says whether a point is inside it, from its own radius and depth, wherever it stands.
## BALL-05, ARC-05.

const CUP_SCENE: PackedScene = preload("res://scenes/core/cup/cup.tscn")
const PLACE: Vector3 = Vector3(2.0, 1.0, -3.0)

var _cup: Cup


func before_test() -> void:
	_cup = CUP_SCENE.instantiate()
	add_child(_cup)
	auto_free(_cup)
	_cup.global_position = PLACE


func test_a_point_inside_the_rim_and_below_the_green_is_held() -> void:
	var point: Vector3 = PLACE + Vector3(_cup.radius * 0.5, -_cup.depth * 0.5, 0.0)

	assert_bool(_cup.holds(point)).is_true()


func test_a_point_past_the_rim_is_not_held() -> void:
	var point: Vector3 = PLACE + Vector3(_cup.radius * 1.01, -_cup.depth * 0.5, 0.0)

	assert_bool(_cup.holds(point)).is_false()


func test_a_point_above_the_green_is_not_held() -> void:
	assert_bool(_cup.holds(PLACE + Vector3.UP * 0.001)).is_false()


func test_a_point_below_the_bottom_is_not_held() -> void:
	assert_bool(_cup.holds(PLACE + Vector3.DOWN * _cup.depth * 1.01)).is_false()
