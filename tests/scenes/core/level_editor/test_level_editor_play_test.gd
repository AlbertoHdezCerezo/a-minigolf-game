extends GdUnitTestSuite
## LevelEditorPlayTest: it plays a level in a viewport and a world of its own, placed on the
## phone's rectangle, and is over when it is stopped or the hole is holed.

var _play_test: LevelEditorPlayTest
var _finishes: Array[bool]


func before_test() -> void:
	_play_test = auto_free(LevelEditorPlayTest.new())
	add_child(_play_test)
	_finishes = []
	_play_test.finished.connect(func() -> void: _finishes.append(true))


func test_it_plays_the_level_in_the_phones_rectangle_in_a_world_of_its_own() -> void:
	_play_test.start(_level(), Rect2(40.0, 20.0, 306.0, 664.0))

	var loop: LevelGameLoop = _play_test.get_loop()
	assert_bool(_play_test.is_playing()).is_true()
	assert_bool(_play_test.visible).is_true()
	assert_vector(_play_test.position).is_equal(Vector2(40.0, 20.0))
	assert_vector(_play_test.size).is_equal(Vector2(306.0, 664.0))
	assert_bool(loop.is_running).is_true()
	assert_bool(loop.controller.enabled).is_true()
	assert_object(loop.get_viewport().world_3d).is_not_same(get_viewport().world_3d)
	assert_int(loop.get_status()).is_equal(LevelGameState.Status.READY)


func test_stopping_it_puts_the_level_away() -> void:
	_play_test.start(_level(), Rect2(0.0, 0.0, 306.0, 664.0))

	_play_test.stop()
	_play_test.stop()

	assert_bool(_play_test.is_playing()).is_false()
	assert_bool(_play_test.visible).is_false()
	assert_object(_play_test.get_loop()).is_null()
	assert_int(_finishes.size()).is_equal(1)


func test_holing_out_ends_it() -> void:
	_play_test.start(_level(), Rect2(0.0, 0.0, 306.0, 664.0))

	_play_test.get_loop().end(LevelGameLoop.HOLED)
	await get_tree().process_frame

	assert_bool(_play_test.is_playing()).is_false()
	assert_int(_finishes.size()).is_equal(1)


func _level() -> LevelData:
	var level := LevelData.new()
	level.biome = &"rose_terrace"
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"cup"))
	return level
