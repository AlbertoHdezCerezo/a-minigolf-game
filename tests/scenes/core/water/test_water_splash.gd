extends GdUnitTestSuite
## WaterSplash: nothing shows until it is played, and then it shows where it was told to.

const SPLASH_SCENE: PackedScene = preload("res://scenes/core/water/water_splash.tscn")
const PLACE: Vector3 = Vector3(0.5, -0.03, 0.25)

var _splash: WaterSplash


func before_test() -> void:
	_splash = auto_free(SPLASH_SCENE.instantiate())
	add_child(_splash)


func test_nothing_shows_before_it_is_played() -> void:
	assert_bool(_splash.is_showing()).is_false()


func test_it_shows_where_it_is_played() -> void:
	_splash.play_at(PLACE)

	assert_bool(_splash.is_showing()).is_true()
	assert_vector(_splash.position).is_equal(PLACE)


func test_it_stands_straight_unless_it_is_told_to_lean() -> void:
	_splash.play_at(PLACE)

	assert_vector(_splash.basis.y).is_equal_approx(Vector3.UP, Vector3.ONE * 0.0001)


func test_it_leans_the_way_it_is_told() -> void:
	_splash.play_at(PLACE, 1.0, Vector2(1.0, 0.0))

	assert_float(_splash.basis.y.x).is_greater(0.1)
	assert_float(_splash.basis.y.z).is_equal_approx(0.0, 0.0001)
