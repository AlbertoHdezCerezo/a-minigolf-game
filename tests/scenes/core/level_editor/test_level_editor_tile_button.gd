extends GdUnitTestSuite
## LevelEditorTileButton: a click picks the tile, its star asks to make it a favourite, and
## the star shows only near the pointer or on a favourite.

var _tile: LevelEditorTileButton
var _asked: Array[String]


func before_test() -> void:
	_tile = auto_free(LevelEditorTileButton.new())
	add_child(_tile)
	_asked = []
	_tile.picked.connect(func() -> void: _asked.append("pick"))
	_tile.favourite_toggled.connect(func() -> void: _asked.append("star"))
	_tile.hover_changed.connect(func(is_over: bool) -> void: _asked.append("over %s" % is_over))


func test_a_tile_of_the_list_is_48_across_with_its_star_at_its_top_right_corner() -> void:
	assert_vector(_tile.get_combined_minimum_size()).is_equal(Vector2(48.0, 48.0))
	assert_vector(_tile.star.size).is_equal(Vector2(16.0, 16.0))
	assert_vector(_tile.star.position).is_equal(Vector2(35.0, -3.0))


func test_a_click_picks_the_tile_and_a_click_on_its_star_asks_for_a_favourite() -> void:
	_tile.button.pressed.emit()
	_tile.star.pressed.emit()

	assert_array(_asked).is_equal(["pick", "star"])


func test_the_star_shows_near_the_pointer_and_always_on_a_favourite() -> void:
	assert_float(_tile.get_star_strength()).is_equal(0.0)
	assert_float(_tile.star.modulate.a).is_equal(0.0)

	_tile.button.mouse_entered.emit()
	assert_float(_tile.get_star_strength()).is_equal(LevelEditorTileButton.STAR_NEAR)

	_tile.button.mouse_exited.emit()
	_tile.star.mouse_entered.emit()
	assert_float(_tile.get_star_strength()).is_equal(1.0)

	_tile.star.mouse_exited.emit()
	assert_float(_tile.get_star_strength()).is_equal(0.0)

	_tile.is_favourite = true
	assert_float(_tile.star.modulate.a).is_equal(1.0)


func test_the_pointer_over_the_tile_is_told_but_not_the_pointer_over_its_star() -> void:
	_tile.button.mouse_entered.emit()
	_tile.button.mouse_exited.emit()
	_tile.star.mouse_entered.emit()

	assert_array(_asked).is_equal(["over true", "over false"])


func test_a_favourite_is_a_smaller_tile_without_a_star() -> void:
	var small: LevelEditorTileButton = auto_free(
		LevelEditorTileButton.new(
			LevelEditorTileButton.SMALL_SIDE, LevelEditorTileButton.SMALL_PICTURE_SIDE, false
		)
	)

	assert_vector(small.get_combined_minimum_size()).is_equal(Vector2(36.0, 36.0))
	assert_object(small.star).is_null()
	assert_float(small.get_star_strength()).is_equal(0.0)
