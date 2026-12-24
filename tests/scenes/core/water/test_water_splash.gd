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
