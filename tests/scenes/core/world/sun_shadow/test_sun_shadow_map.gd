extends GdUnitTestSuite
## SunShadowMap: its image holds the whole hole as it lies slanted along the rays of the sun, as
## fine as it may be. What it draws is checked by eye. SCN-05, ARC-10, PLAT-08.

const TOLERANCE: float = 0.0001

var _build: HoleBuild


func before_test() -> void:
	_build = auto_free(HoleBuild.new())
	_build.playing_bounds = AABB(Vector3.ZERO, Vector3(1.0, 0.5, 0.25))
	add_child(_build)


func test_under_a_sun_straight_above_it_lies_right_over_the_hole() -> void:
	var area: Vector4 = SunShadowMap.new(_build, Vector3.UP).area

	assert_bool(_rect(area).encloses(Rect2(0.0, 0.0, 1.0, 0.25))).is_true()
	assert_vector(_rect(area).size).is_equal_approx(Vector2(1.0, 0.25), Vector2.ONE * 0.01)


func test_a_lower_sun_makes_room_for_what_stands_up() -> void:
	# 45 degrees up, towards +Z: a top half a metre up lies half a metre towards -Z.
	var area: Vector4 = SunShadowMap.new(_build, Vector3(0.0, 1.0, 1.0).normalized()).area

	assert_bool(_rect(area).encloses(Rect2(0.0, -0.5, 1.0, 0.75))).is_true()


func test_the_heights_reach_from_under_the_hole_to_over_it() -> void:
	_build.position.y = 2.0

	var heights: Vector2 = SunShadowMap.new(_build, Vector3.UP).heights

	assert_float(heights.x).is_less(2.0)
	assert_float(heights.x + heights.y).is_greater(2.5)


func test_a_small_hole_gets_the_finest_texels() -> void:
	var map := SunShadowMap.new(_build, Vector3.UP)

	assert_float(map.area.z / map.size.x).is_equal_approx(SunShadowMap.TEXEL_SIZE, TOLERANCE)


func test_a_large_hole_gets_no_more_texels_than_allowed_and_square_ones() -> void:
	_build.playing_bounds = AABB(Vector3.ZERO, Vector3(8.0, 0.5, 3.0))

	var map := SunShadowMap.new(_build, Vector3.UP, 512)

	assert_int(map.size.x).is_less_equal(512)
	assert_int(map.size.x).is_greater(500)
	assert_float(map.area.w / map.size.y).is_equal_approx(map.area.z / map.size.x, TOLERANCE)


func test_a_sun_on_the_horizon_has_shadows_with_an_end() -> void:
	var map := SunShadowMap.new(_build, Vector3.RIGHT)

	assert_float(map.area.z).is_less(1.0 + 0.5 / SunShadowMap.LOWEST_SUN + 1.0)


func _rect(area: Vector4) -> Rect2:
	return Rect2(area.x, area.y, area.z, area.w)
