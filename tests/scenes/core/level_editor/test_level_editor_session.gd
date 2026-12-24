extends GdUnitTestSuite
## LevelEditorSession: edits go through it into one history, the active layer stays within
## the level, hidden layers are left out of what the view shows, and opening another level
## starts afresh.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

var _session: LevelEditorSession
var _events: Array[StringName]


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_events = []
	_session.level_changed.connect(func() -> void: _events.append(&"level"))
	_session.active_layer_changed.connect(func() -> void: _events.append(&"layer"))
	_session.hidden_layers_changed.connect(func() -> void: _events.append(&"hidden"))
	_session.level_opened.connect(func() -> void: _events.append(&"opened"))


func test_an_edit_shows_at_once_and_is_undone_and_redone_once_committed() -> void:
	var edit: LevelEdit = _session.begin("Place")

	edit.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))
	_session.commit(edit)

	assert_array(_events).is_equal([&"level"])
	assert_bool(_session.undo()).is_true()
	assert_object(_session.level.tile_at(0, Vector2i.ZERO)).is_null()
	assert_bool(_session.redo()).is_true()
	assert_object(_session.level.tile_at(0, Vector2i.ZERO)).is_not_null()
	assert_bool(_session.redo()).is_false()
	assert_array(_events).is_equal([&"level", &"level", &"level"])


func test_an_edit_made_in_one_go_is_one_step_of_undo_announced_once() -> void:
	var made: LevelEdit = _session.make(
		"Place two",
		func(edit: LevelEdit) -> void:
			edit.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))
			edit.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	)

	assert_str(made.label).is_equal("Place two")
	assert_array(_events).is_equal([&"level"])
	assert_bool(_session.has_open_edit()).is_false()
	assert_bool(_session.undo()).is_true()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)
	assert_bool(_session.history.can_undo()).is_false()


func test_an_edit_made_in_one_go_that_changes_nothing_is_not_kept() -> void:
	var made: LevelEdit = _session.make(
		"Clear", func(edit: LevelEdit) -> void: edit.set_tile(0, Vector2i.ZERO, null)
	)

	assert_bool(made.is_empty()).is_true()
	assert_bool(_session.history.can_undo()).is_false()


func test_the_active_layer_stays_within_the_level() -> void:
	_add_layers(2)

	_session.active_layer = 7
	assert_int(_session.active_layer).is_equal(2)
	_session.active_layer = -3
	assert_int(_session.active_layer).is_equal(0)


func test_the_active_layer_comes_down_when_its_layer_is_removed() -> void:
	_add_layers(2)
	_session.active_layer = 2
	_events.clear()

	var edit: LevelEdit = _session.begin("Remove")
	edit.remove_layer(2)

	assert_int(_session.active_layer).is_equal(1)
	assert_array(_events).is_equal([&"level", &"layer"])


func test_the_tools_stay_on_their_layer_when_one_is_added_or_removed_under_it() -> void:
	var edit: LevelEdit = _session.begin("Add layer")
	edit.add_layer(1)
	_session.commit(edit)
	_session.active_layer = 1
	var worked_on: LevelLayer = _session.level.layers[1]

	var under: LevelEdit = _session.begin("Add layer")
	under.add_layer(0)
	_session.commit(under)

	assert_int(_session.active_layer).is_equal(2)
	assert_object(_session.level.layers[_session.active_layer]).is_same(worked_on)
	_session.undo()
	assert_int(_session.active_layer).is_equal(1)


func test_the_history_waits_for_an_edit_in_progress() -> void:
	var placed: LevelEdit = _session.begin("Place tiles")
	placed.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	_session.commit(placed)

	var drag: LevelEdit = _session.begin("Erase area")
	# It waits from the press on, before the drag has changed anything.
	assert_bool(_session.has_open_edit()).is_true()
	assert_bool(_session.undo()).is_false()
	drag.set_tile(0, Vector2i(1, 0), null)

	assert_bool(_session.undo()).is_false()
	assert_bool(_session.redo()).is_false()
	_session.commit(drag)
	assert_bool(_session.has_open_edit()).is_false()
	assert_bool(_session.undo()).is_true()
	assert_bool(_session.undo()).is_true()
	assert_bool(_session.history.can_undo()).is_false()
	assert_object(_session.level.tile_at(0, Vector2i(1, 0))).is_null()


func test_an_edit_called_off_leaves_the_level_and_the_history_as_they_were() -> void:
	var drag: LevelEdit = _session.begin("Place tiles")
	drag.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))

	_session.cancel(drag)

	assert_object(_session.level.tile_at(0, Vector2i(1, 0))).is_null()
	assert_bool(_session.has_open_edit()).is_false()
	assert_bool(_session.history.can_undo()).is_false()


func test_a_hidden_layer_is_left_out_of_what_the_view_shows_and_stays_in_the_level() -> void:
	_add_layers(1)
	var edit: LevelEdit = _session.begin("Place")
	edit.set_tile(0, Vector2i.ZERO, LevelTile.new(&"tee"))
	edit.set_tile(1, Vector2i.ZERO, LevelTile.new(&"cup"))
	_events.clear()

	_session.set_layer_hidden(1, true)
	_session.set_layer_hidden(1, true)

	assert_array(_events).is_equal([&"hidden"])
	assert_bool(_session.is_layer_hidden(1)).is_true()
	var shown: LevelData = _session.visible_level()
	assert_int(shown.layers.size()).is_equal(2)
	assert_object(shown.tile_at(0, Vector2i.ZERO)).is_not_null()
	assert_object(shown.tile_at(1, Vector2i.ZERO)).is_null()
	assert_object(_session.level.tile_at(1, Vector2i.ZERO)).is_not_null()


func test_a_ramp_shows_while_both_its_layers_do() -> void:
	_add_layers(2)
	var edit: LevelEdit = _session.begin("Ramps")
	edit.add_ramp(
		LevelRamp.new(
			LevelRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST),
			LevelRampEnd.new(1, Rect2i(3, 0, 1, 1), GridSide.WEST)
		)
	)
	edit.add_ramp(
		LevelRamp.new(
			LevelRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.WEST),
			LevelRampEnd.new(2, Rect2i(-3, 0, 1, 1), GridSide.EAST)
		)
	)
	_session.commit(edit)
	assert_int(_session.visible_level().ramps.size()).is_equal(2)

	_session.set_layer_hidden(2, true)

	var shown: Array[LevelRamp] = _session.visible_level().ramps
	assert_int(shown.size()).is_equal(1)
	assert_int(shown[0].to.layer).is_equal(1)
	assert_int(_session.level.ramps.size()).is_equal(2)


func test_a_hidden_layer_stays_hidden_when_layers_change_places() -> void:
	_add_layers(1)
	_session.set_layer_hidden(1, true)

	var edit: LevelEdit = _session.begin("Move")
	edit.move_layer(1, 0)

	assert_bool(_session.is_layer_hidden(0)).is_true()
	assert_bool(_session.is_layer_hidden(1)).is_false()


func test_opening_another_level_starts_afresh() -> void:
	_add_layers(2)
	_session.active_layer = 2
	_session.set_layer_hidden(0, true)
	var another := LevelData.new()
	another.name = "Another"
	_events.clear()

	_session.open(another)

	assert_object(_session.level).is_same(another)
	assert_int(_session.active_layer).is_equal(0)
	assert_bool(_session.is_layer_hidden(0)).is_false()
	assert_bool(_session.history.can_undo()).is_false()
	assert_array(_events).is_equal([&"opened", &"level", &"layer"])


func _add_layers(count: int) -> void:
	var edit: LevelEdit = _session.begin("Add layers")
	for index: int in count:
		edit.add_layer(index + 1)
	_session.commit(edit)
