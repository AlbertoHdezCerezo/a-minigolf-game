extends GdUnitTestSuite
## LevelEdit: each change it is told is made at once, taken back exactly and done again
## exactly, and a gesture of many changes is one edit.

var _level: LevelData
var _changes: int


func before_test() -> void:
	_level = LevelData.new()
	_level.name = "First"
	_level.biome = &"rose_terrace"
	_level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee", 1, GridSide.WEST))
	_changes = 0


func test_placing_a_tile_is_made_at_once_taken_back_and_done_again() -> void:
	var edit: LevelEdit = _edit()

	edit.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor", 2, GridSide.NORTH))

	assert_bool(_level.tile_at(0, Vector2i(1, 0)).equals(LevelTile.new(&"floor", 2, 1))).is_true()
	edit.revert()
	assert_object(_level.tile_at(0, Vector2i(1, 0))).is_null()
	edit.apply()
	assert_bool(_level.tile_at(0, Vector2i(1, 0)).equals(LevelTile.new(&"floor", 2, 1))).is_true()


func test_replacing_and_removing_a_tile_bring_the_old_one_back() -> void:
	var replace: LevelEdit = _edit()
	replace.set_tile(0, Vector2i.ZERO, LevelTile.new(&"cup"))
	var remove: LevelEdit = _edit()
	remove.set_tile(0, Vector2i.ZERO, null)

	assert_object(_level.tile_at(0, Vector2i.ZERO)).is_null()
	remove.revert()
	assert_str(_level.tile_at(0, Vector2i.ZERO).tile).is_equal("cup")
	replace.revert()
	assert_bool(_level.tile_at(0, Vector2i.ZERO).equals(LevelTile.new(&"tee", 1, 8))).is_true()


func test_the_edit_keeps_its_own_copy_of_a_tile() -> void:
	var tile := LevelTile.new(&"floor")
	var edit: LevelEdit = _edit()
	edit.set_tile(0, Vector2i(1, 0), tile)

	tile.tile = &"cup"
	_level.tile_at(0, Vector2i(1, 0)).walls = GridSide.EVERY_SIDE
	edit.revert()
	edit.apply()

	assert_bool(_level.tile_at(0, Vector2i(1, 0)).equals(LevelTile.new(&"floor"))).is_true()


func test_walls_are_switched_on_a_tile_and_not_on_an_empty_cell() -> void:
	var edit: LevelEdit = _edit()

	edit.set_walls(0, Vector2i.ZERO, GridSide.NORTH | GridSide.SOUTH)
	edit.set_walls(0, Vector2i(5, 5), GridSide.NORTH)

	assert_int(_level.tile_at(0, Vector2i.ZERO).walls).is_equal(GridSide.NORTH | GridSide.SOUTH)
	assert_int(_level.tile_at(0, Vector2i.ZERO).turns).is_equal(1)
	assert_object(_level.tile_at(0, Vector2i(5, 5))).is_null()
	edit.revert()
	assert_int(_level.tile_at(0, Vector2i.ZERO).walls).is_equal(GridSide.WEST)


func test_ground_name_biome_and_depth_are_taken_back_and_done_again() -> void:
	var edit: LevelEdit = _edit()

	edit.set_ground(Vector2i(2, 2), false)
	edit.set_name("Second")
	edit.set_biome(&"moon_harbour")
	edit.set_ground_depth(4)

	assert_bool(_level.has_ground(Vector2i(2, 2))).is_false()
	edit.revert()
	assert_bool(_level.has_ground(Vector2i(2, 2))).is_true()
	assert_str(_level.name).is_equal("First")
	assert_str(_level.biome).is_equal("rose_terrace")
	assert_int(_level.ground_depth).is_equal(16)
	edit.apply()
	assert_bool(_level.has_ground(Vector2i(2, 2))).is_false()
	assert_str(_level.name).is_equal("Second")
	assert_str(_level.biome).is_equal("moon_harbour")
	assert_int(_level.ground_depth).is_equal(4)


func test_a_layer_added_at_the_bottom_lifts_the_others_and_is_taken_back() -> void:
	var edit: LevelEdit = _edit()

	edit.add_layer(0)

	assert_int(_level.layers.size()).is_equal(2)
	assert_object(_level.tile_at(0, Vector2i.ZERO)).is_null()
	assert_str(_level.tile_at(1, Vector2i.ZERO).tile).is_equal("tee")
	edit.revert()
	assert_int(_level.layers.size()).is_equal(1)
	assert_str(_level.tile_at(0, Vector2i.ZERO).tile).is_equal("tee")


func test_a_removed_layer_comes_back_with_its_tiles() -> void:
	_edit().add_layer(1)
	var edit: LevelEdit = _edit()

	edit.remove_layer(0)

	assert_int(_level.layers.size()).is_equal(1)
	assert_object(_level.tile_at(0, Vector2i.ZERO)).is_null()
	edit.revert()
	assert_int(_level.layers.size()).is_equal(2)
	assert_str(_level.tile_at(0, Vector2i.ZERO).tile).is_equal("tee")


func test_the_last_layer_stays_and_a_full_level_takes_no_more() -> void:
	var edit: LevelEdit = _edit()

	edit.remove_layer(0)
	for index: int in LevelEdit.MAX_LAYERS + 3:
		edit.add_layer(0)

	assert_int(_level.layers.size()).is_equal(LevelEdit.MAX_LAYERS)
	edit.revert()
	assert_int(_level.layers.size()).is_equal(1)


func test_a_moved_layer_takes_its_tiles_with_it() -> void:
	_edit().add_layer(1)
	_edit().add_layer(2)
	var edit: LevelEdit = _edit()

	edit.move_layer(0, 2)
	edit.set_tile(2, Vector2i(1, 0), LevelTile.new(&"cup"))

	assert_str(_level.tile_at(2, Vector2i.ZERO).tile).is_equal("tee")
	edit.revert()
	assert_str(_level.tile_at(0, Vector2i.ZERO).tile).is_equal("tee")
	assert_object(_level.tile_at(0, Vector2i(1, 0))).is_null()
	edit.apply()
	assert_str(_level.tile_at(2, Vector2i(1, 0)).tile).is_equal("cup")


func test_a_gesture_of_many_changes_is_one_edit() -> void:
	var edit: LevelEdit = _edit()
	for x: int in range(1, 5):
		edit.set_tile(0, Vector2i(x, 0), LevelTile.new(&"floor"))
	edit.set_tile(0, Vector2i(2, 0), LevelTile.new(&"cup"))

	edit.revert()

	assert_int(_level.layers[0].tiles.size()).is_equal(1)
	edit.apply()
	assert_int(_level.layers[0].tiles.size()).is_equal(5)
	assert_str(_level.tile_at(0, Vector2i(2, 0)).tile).is_equal("cup")


func test_an_edit_that_leaves_the_level_as_it_was_is_empty() -> void:
	var edit: LevelEdit = _edit()

	assert_bool(edit.is_empty()).is_true()
	edit.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee", 1, GridSide.WEST))
	edit.set_tile(0, Vector2i(3, 0), LevelTile.new(&"floor"))
	edit.set_tile(0, Vector2i(3, 0), null)
	edit.set_ground(Vector2i.ZERO, true)
	edit.set_name("First")
	assert_bool(edit.is_empty()).is_true()
	edit.set_name("Second")
	assert_bool(edit.is_empty()).is_false()


func test_an_edit_that_is_reset_is_as_new() -> void:
	var edit: LevelEdit = _edit()
	edit.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	edit.set_name("Second")
	edit.add_layer(1)

	edit.reset()
	edit.set_tile(0, Vector2i(2, 0), LevelTile.new(&"cup"))

	assert_str(_level.name).is_equal("First")
	assert_int(_level.layers.size()).is_equal(1)
	edit.revert()
	edit.apply()
	assert_object(_level.tile_at(0, Vector2i(1, 0))).is_null()
	assert_str(_level.tile_at(0, Vector2i(2, 0)).tile).is_equal("cup")


func test_every_change_is_announced() -> void:
	var edit: LevelEdit = _edit()

	edit.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	edit.set_ground(Vector2i(1, 0), false)
	edit.add_layer(1)
	edit.revert()
	edit.apply()

	assert_int(_changes).is_equal(5)


func test_a_batch_of_changes_is_announced_once_and_an_empty_one_not_at_all() -> void:
	var edit: LevelEdit = _edit()

	edit.batch(
		func() -> void:
			for x: int in 4:
				edit.set_tile(0, Vector2i(x, 3), LevelTile.new(&"floor"))
			edit.batch(func() -> void: edit.set_ground(Vector2i(0, 3), false))
	)
	edit.batch(func() -> void: pass)

	assert_int(_changes).is_equal(1)
	assert_int(_level.layers[0].tiles.size()).is_equal(5)
	edit.set_name("After")
	assert_int(_changes).is_equal(2)


func test_a_layer_the_level_does_not_have_is_an_error_and_changes_nothing() -> void:
	var edit: LevelEdit = _edit()

	await (
		assert_error(func() -> void: edit.set_tile(4, Vector2i.ZERO, LevelTile.new(&"floor")))
		. is_push_error("LevelEdit: there is no layer 4.")
	)

	assert_bool(edit.is_empty()).is_true()


func test_a_ramp_is_added_tuned_and_removed_and_each_is_taken_back() -> void:
	var add: LevelEdit = _edit()
	var ramp: LevelRamp = _ramp()
	add.add_ramp(ramp)
	assert_int(_level.ramps.size()).is_equal(1)
	assert_bool(_level.ramps[0].equals(ramp)).is_true()
	# The level keeps a ramp of its own: the one it was given can change without it.
	assert_object(_level.ramps[0]).is_not_same(ramp)
	assert_bool(add.is_empty()).is_false()

	var tune: LevelEdit = _edit()
	ramp.curve = 0.1
	ramp.width = 9.0
	tune.set_ramp(0, ramp)
	assert_float(_level.ramps[0].curve).is_equal(0.1)
	assert_float(_level.ramps[0].width).is_equal(1.0)
	tune.revert()
	assert_float(_level.ramps[0].curve).is_equal(0.5)
	tune.apply()
	assert_float(_level.ramps[0].curve).is_equal(0.1)

	var remove: LevelEdit = _edit()
	remove.remove_ramp(0)
	assert_int(_level.ramps.size()).is_equal(0)
	remove.revert()
	assert_float(_level.ramps[0].curve).is_equal(0.1)
	add.revert()
	assert_int(_level.ramps.size()).is_equal(0)
	assert_int(_changes).is_equal(7)


func test_a_ramp_change_that_changes_nothing_is_an_empty_edit() -> void:
	_level.ramps.append(_ramp())
	var edit: LevelEdit = _edit()

	edit.set_ramp(0, _ramp())
	edit.set_ramp(3, _ramp())
	edit.remove_ramp(-1)
	edit.slide_ramps(Vector2i.ZERO)
	# A ramp to a layer the level does not have is refused: it could not be saved.
	var lost: LevelRamp = _ramp()
	lost.to.layer = _level.layers.size()
	await (
		assert_error(func() -> void: edit.add_ramp(lost))
		. is_push_error("LevelEdit: the level cannot hold that ramp.")
	)
	await (
		assert_error(func() -> void: edit.set_ramp(0, lost))
		. is_push_error("LevelEdit: the level cannot hold that ramp.")
	)

	assert_bool(edit.is_empty()).is_true()
	assert_int(_changes).is_equal(0)


func test_ramps_follow_their_layers_and_go_with_a_layer_that_is_removed() -> void:
	_level.layers.append(LevelLayer.new())
	_level.layers.append(LevelLayer.new())
	var ramp: LevelRamp = _ramp()
	ramp.to.layer = 2
	_level.ramps.append(ramp)

	var add: LevelEdit = _edit()
	add.add_layer(1)
	assert_int(_level.ramps[0].from.layer).is_equal(0)
	assert_int(_level.ramps[0].to.layer).is_equal(3)
	var move: LevelEdit = _edit()
	move.move_layer(3, 1)
	assert_int(_level.ramps[0].to.layer).is_equal(1)
	move.revert()
	assert_int(_level.ramps[0].to.layer).is_equal(3)
	var remove: LevelEdit = _edit()
	remove.remove_layer(3)
	assert_int(_level.ramps.size()).is_equal(0)
	remove.revert()
	assert_int(_level.ramps[0].to.layer).is_equal(3)
	add.revert()
	assert_int(_level.ramps[0].to.layer).is_equal(2)


func test_ramps_slide_with_the_level() -> void:
	_level.ramps.append(_ramp())
	var edit: LevelEdit = _edit()

	edit.slide_ramps(Vector2i(2, -1))

	assert_that(_level.ramps[0].from.cells).is_equal(Rect2i(2, -1, 1, 1))
	assert_that(_level.ramps[0].to.cells).is_equal(Rect2i(6, 1, 1, 1))
	edit.reset()
	assert_that(_level.ramps[0].from.cells).is_equal(Rect2i(0, 0, 1, 1))
	assert_bool(edit.is_empty()).is_true()


func _ramp() -> LevelRamp:
	return LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(0, Rect2i(4, 2, 1, 1), GridSide.WEST)
	)


func _edit() -> LevelEdit:
	var edit := LevelEdit.new(_level, "Test")
	edit.changed.connect(func() -> void: _changes += 1)
	return edit
