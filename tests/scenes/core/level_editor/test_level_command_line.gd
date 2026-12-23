extends GdUnitTestSuite
## LevelCommandLine: each command makes the edit its tool makes, on the same history, and
## replies in a line; a list of commands builds the sample level.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const SAVED: String = "user://test_level_command_line"
const SAMPLE: String = "res://resources/core/levels/first_tiles.json"
const SAMPLE_COMMANDS: String = "res://tests/scenes/core/level_editor/first_tiles_commands.txt"

var _session: LevelEditorSession
var _commands: LevelCommandLine


func before_test() -> void:
	_session = LevelEditorSession.new(TILESET)
	_commands = LevelCommandLine.new(_session)
	_commands.store = LevelStore.new(SAVED)


func after_test() -> void:
	if DirAccess.dir_exists_absolute(SAVED):
		for file: String in DirAccess.get_files_at(SAVED):
			DirAccess.remove_absolute(SAVED.path_join(file))
		DirAccess.remove_absolute(SAVED)


func test_a_list_of_commands_builds_the_sample_level() -> void:
	var lines: PackedStringArray = FileAccess.get_file_as_string(SAMPLE_COMMANDS).split("\n")

	var shown: PackedStringArray = _commands.run_all(lines)

	for line: String in shown:
		assert_bool(LevelCommandLine.is_error(line)).override_failure_message(line).is_false()
	assert_str(shown[shown.size() - 1]).is_equal("ok: the level can be played")
	assert_str(LevelFile.to_text(_session.level)).is_equal(FileAccess.get_file_as_string(SAMPLE))


func test_an_empty_line_and_a_comment_do_nothing_and_an_unknown_word_is_an_error() -> void:
	assert_str(_commands.run("   ")).is_empty()
	assert_str(_commands.run("# a note")).is_empty()
	assert_str(_commands.run("dance")).is_equal("error: there is no command 'dance'. Try: help")
	assert_array(Array(_commands.run_all(["# note", "", "undo"]))).is_equal(
		["> undo", "error: there is nothing to undo"]
	)
	assert_str(_commands.run("help")).contains("place <tile> <x> <y>")
	assert_str(_commands.run("tiles")).starts_with("ok: floor tee cup")


func test_a_command_written_wrong_says_how_to_write_it(
	line: String,
	_test_parameters := [
		["load"],
		["save a b"],
		["rename"],
		["biome"],
		["layer up"],
		["layer remove"],
		["fill 0 0 1"],
		["fill 0 0 1 1 walls"],
		["fill 0 0 5000 5000"],
		["erase 0 0 x 1"],
		["place floor"],
		["place floor 0 0 1 north extra"],
		["remove 0"],
		["wall 0 0 up"],
		["wall 0 0 north maybe"],
		["ground 0 0 1 1 water"],
		["ground depth deep"],
		["move 1"],
	]
) -> void:
	var command: String = line.split(" ")[0]

	assert_str(_commands.run(line)).is_equal(
		"error: write it as: %s" % LevelCommandLine.USAGE[command]
	)
	assert_bool(_session.history.can_undo()).is_false()


func test_place_and_remove_change_one_tile_of_the_active_layer() -> void:
	assert_str(_commands.run("place ramp_1 2 1 7 east,west")).is_equal("ok")

	assert_bool(_session.level.tile_at(0, Vector2i(2, 1)).equals(LevelTile.new(&"ramp_1", 3, 10)))
	assert_str(_commands.run("place floor 2 1 none")).is_equal("ok")
	assert_int(_session.level.tile_at(0, Vector2i(2, 1)).walls).is_equal(0)
	assert_str(_commands.run("place floor 2 1")).is_equal("ok: nothing changed")
	assert_str(_commands.run("remove 2 1")).is_equal("ok")
	assert_object(_session.level.tile_at(0, Vector2i(2, 1))).is_null()
	assert_str(_session.history.undo_label()).is_equal("Remove tile")


func test_place_refuses_a_tile_or_a_wall_that_is_not_there() -> void:
	assert_str(_commands.run("place lava 0 0")).is_equal(
		"error: there is no tile 'lava'. Try: tiles"
	)
	assert_str(_commands.run("place floor 0 0 north,up")).is_equal(
		"error: walls are north, east, south and west joined by commas, or none"
	)
	assert_str(_commands.run("place ramp_1 0 0 0 east")).is_equal(
		"error: 'ramp_1' turned 0 has no wall on: east"
	)
	assert_int(_session.level.layers[0].tiles.size()).is_equal(0)


func test_fill_and_erase_work_on_a_rectangle_as_the_area_tool_does() -> void:
	assert_str(_commands.run("fill 2 0 0 1")).is_equal("ok")

	assert_int(_session.level.layers[0].tiles.size()).is_equal(6)
	assert_int(_session.level.tile_at(0, Vector2i(0, 0)).walls).is_equal(
		GridSide.NORTH | GridSide.WEST
	)
	assert_str(_commands.run("erase 1 0 1 1")).is_equal("ok")
	assert_int(_session.level.layers[0].tiles.size()).is_equal(4)
	assert_str(_commands.run("fill 5 5 6 5 nowalls")).is_equal("ok")
	assert_int(_session.level.tile_at(0, Vector2i(5, 5)).walls).is_equal(0)
	_session.undo()
	_session.undo()
	assert_int(_session.level.layers[0].tiles.size()).is_equal(6)


func test_wall_switches_one_wall_or_sets_it_on_or_off() -> void:
	_commands.run("fill 0 0 1 0 nowalls")

	assert_str(_commands.run("wall 0 0 east")).is_equal("ok")
	assert_int(_session.level.tile_at(0, Vector2i(0, 0)).walls).is_equal(GridSide.EAST)
	assert_str(_commands.run("wall 1 0 west on")).is_equal("ok: nothing changed")
	assert_str(_commands.run("wall 1 0 west off")).is_equal("ok")
	assert_int(_session.level.tile_at(0, Vector2i(0, 0)).walls).is_equal(0)
	assert_str(_commands.run("wall 0 0 north off")).is_equal("ok: nothing changed")
	assert_str(_commands.run("wall 9 9 north")).is_equal(
		"error: no tile there can have a wall on that side"
	)


func test_ramp_adds_tunes_lists_and_removes_a_ramp_each_as_one_step() -> void:
	_commands.run("layer add")
	assert_str(_commands.run("ramp list")).is_equal("ok: no ramps")

	assert_str(_commands.run("ramp add 0 1 0 1 0 east to 1 5 0 5 1 west")).is_equal("ok")
	var ramp: LevelRamp = _session.level.ramps[0]
	assert_that(ramp.from.cells).is_equal(Rect2i(1, 0, 1, 1))
	assert_that(ramp.to.cells).is_equal(Rect2i(5, 0, 1, 2))
	assert_int(ramp.to.layer).is_equal(1)
	assert_int(ramp.to.side).is_equal(GridSide.WEST)
	assert_str(_commands.run("ramp set 0 curve=0.2 width=1.5")).is_equal("ok")
	assert_str(_commands.run("ramp set 0 slope=1")).is_equal("ok")
	assert_str(_commands.run("ramp set 0 slope=1 curve=0.2")).is_equal("ok: nothing changed")
	assert_str(_commands.run("ramp list")).is_equal(
		(
			"ok: 0: layer 0 (1, 0) to (1, 0) east -> layer 1 (5, 0) to (5, 1) west,"
			+ " curve 0.20, slope 1.00, width 1.50"
		)
	)
	(
		assert_str(_commands.run("ramp add 0 0 0 0 0 west to 1 5 0 5 0 east width=0.5 curve=0.9"))
		. is_equal("ok")
	)
	assert_float(_session.level.ramps[1].width).is_equal(0.5)
	assert_str(_commands.run("ramp remove 0")).is_equal("ok")
	assert_int(_session.level.ramps.size()).is_equal(1)
	assert_str(_session.history.undo_label()).is_equal("Remove ramp")
	# The removal, the second ramp and the two changes of the first, one step each.
	for step: int in 4:
		_commands.run("undo")
	assert_int(_session.level.ramps.size()).is_equal(1)
	assert_float(_session.level.ramps[0].curve).is_equal(0.5)


func test_ramp_refuses_what_is_not_a_ramp() -> void:
	var usage: String = "error: write it as: %s" % LevelCommandLine.USAGE["ramp"]

	assert_str(_commands.run("ramp")).is_equal(usage)
	assert_str(_commands.run("ramp add 0 1 0 1 0 east")).is_equal(usage)
	assert_str(_commands.run("ramp add 0 1 0 1 0 up to 0 5 0 5 0 west")).is_equal(usage)
	# The level has one layer.
	assert_str(_commands.run("ramp add 0 1 0 1 0 east to 3 5 0 5 0 west")).is_equal(usage)
	assert_str(_commands.run("ramp add 0 1 0 1 0 east 0 5 0 5 0 west")).is_equal(usage)
	for option: String in [
		"wide", "width=wide", "bend=1", "curve=0.1 curve=0.2", "curve=", "0.5", "curve=5", "width=3"
	]:
		assert_str(_commands.run("ramp add 0 1 0 1 0 east to 0 5 0 5 0 west " + option)).is_equal(
			usage
		)
	assert_str(_commands.run("ramp set")).is_equal(usage)
	assert_str(_commands.run("ramp add 0 1 0 1 0 east to 0 90 0 90 0 west")).is_equal(
		"error: the two ends of a ramp are at most 64 tiles apart"
	)
	assert_str(_commands.run("ramp remove 0")).is_equal("error: there is no ramp 0: see ramp list")
	assert_str(_commands.run("ramp set 2 curve=0")).is_equal(
		"error: there is no ramp 2: see ramp list"
	)
	assert_int(_session.level.ramps.size()).is_equal(0)


func test_layers_are_added_removed_moved_and_picked() -> void:
	assert_str(_commands.run("layer")).is_equal("ok: layer 0 of 1")
	assert_str(_commands.run("layer add")).is_equal("ok")
	assert_int(_session.active_layer).is_equal(1)
	_commands.run("place tee 0 0")
	assert_str(_commands.run("layer move 1 0")).is_equal("ok")
	assert_int(_session.active_layer).is_equal(0)
	assert_str(_session.level.tile_at(0, Vector2i(0, 0)).tile).is_equal("tee")
	assert_str(_commands.run("layer 1")).is_equal("ok: layer 1")
	assert_str(_commands.run("layer 2")).is_equal("error: the level has layers 0 to 1")
	assert_str(_commands.run("layer remove 1")).is_equal("ok")
	assert_int(_session.level.layers.size()).is_equal(1)
	assert_str(_commands.run("layer remove 0")).is_equal("ok: nothing changed")
	assert_str(_commands.run("layer add 0")).is_equal("ok")
	assert_object(_session.level.tile_at(0, Vector2i(0, 0))).is_null()


func test_a_level_takes_no_more_layers_than_it_can_hold() -> void:
	for index: int in LevelEdit.MAX_LAYERS - 1:
		_commands.run("layer add")

	assert_str(_commands.run("layer add")).is_equal(
		"error: a level has at most %d layers" % LevelEdit.MAX_LAYERS
	)
	assert_int(_session.level.layers.size()).is_equal(LevelEdit.MAX_LAYERS)


func test_ground_move_and_centre_do_what_their_tools_do() -> void:
	_commands.run("fill 4 4 7 4 nowalls")

	assert_str(_commands.run("ground 5 4 6 4 none")).is_equal("ok")
	assert_bool(_session.level.has_ground(Vector2i(5, 4))).is_false()
	assert_str(_commands.run("ground 5 4 5 4 solid")).is_equal("ok")
	assert_int(_session.level.open_ground.size()).is_equal(1)
	assert_str(_commands.run("ground depth 4")).is_equal("ok")
	assert_int(_session.level.ground_depth).is_equal(4)
	assert_str(_commands.run("move 1 -4")).is_equal("ok")
	assert_object(_session.level.tile_at(0, Vector2i(5, 0))).is_not_null()
	assert_bool(_session.level.has_ground(Vector2i(7, 0))).is_false()
	assert_str(_commands.run("centre")).is_equal("ok")
	assert_object(_session.level.tile_at(0, Vector2i(-1, 0))).is_not_null()
	assert_str(_commands.run("centre")).is_equal("ok: nothing changed")
	assert_str(_commands.run("move 9999 0")).starts_with("error: a level is moved by at most")


func test_rename_and_biome_are_edits_and_undo_and_redo_say_what_they_did() -> void:
	assert_str(_commands.run("rename My  first hole")).is_equal("ok")
	assert_str(_session.level.name).is_equal("My first hole")
	assert_str(_commands.run("biome moon_harbour")).is_equal("ok")
	assert_str(_session.level.biome).is_equal("moon_harbour")
	assert_str(_commands.run("biome mars")).starts_with(
		"error: there is no biome 'mars'. There are: coral_cliff"
	)

	assert_str(_commands.run("undo")).is_equal("ok: undid Biome")
	assert_str(_commands.run("redo")).is_equal("ok: did Biome again")
	assert_str(_commands.run("redo")).is_equal("error: there is nothing to redo")


func test_check_says_one_issue_a_line_with_its_cells() -> void:
	_commands.run("place tee 0 0")
	_commands.run("place floor 3 0")

	var reply: String = _commands.run("check")

	(
		assert_array(Array(reply.split("\n")))
		. is_equal(
			[
				"issue no_cup: The level has no cup.",
				"issue cut_off: Some tiles cannot be reached from the tee. 3,0,0",
			]
		)
	)
	assert_bool(LevelCommandLine.is_error(reply)).is_false()


func test_new_load_and_save_work_with_level_files() -> void:
	var opened: Array[String] = []
	var saved: Array[String] = []
	_commands.level_opened.connect(func(path: String) -> void: opened.append(path))
	_commands.level_saved.connect(func(path: String) -> void: saved.append(path))

	assert_str(_commands.run("new Over the bridge")).is_equal("ok: a new level, 'Over the bridge'")
	assert_str(_session.level.biome).is_equal("rose_terrace")
	_commands.run("place tee 1 1")
	assert_str(_commands.run("save")).is_equal("ok: saved in %s/over_the_bridge.json" % SAVED)
	assert_bool(_session.history.is_saved()).is_true()
	assert_str(_commands.run("save %s/copy.json" % SAVED)).is_equal(
		"ok: saved in %s/copy.json" % SAVED
	)
	# The level stays in its own file, and one in no file yet is not saved over another's.
	assert_str(_commands.path).is_equal(SAVED + "/over_the_bridge.json")
	assert_str(_commands.run("save")).starts_with("ok: saved in")
	_commands.run("new Over the bridge!")
	assert_str(_commands.run("save")).starts_with("error: another level is saved in")
	assert_str(_commands.run("new")).is_equal("ok: a new level, 'New level'")
	assert_str(_commands.run("load over the BRIDGE")).is_equal(
		"ok: 'Over the bridge' from %s/over_the_bridge.json" % SAVED
	)
	assert_str(_session.level.tile_at(0, Vector2i(1, 1)).tile).is_equal("tee")
	assert_str(_commands.run("load %s" % SAMPLE)).starts_with("ok: 'First tiles'")

	assert_array(opened).is_equal(["", "", "", SAVED + "/over_the_bridge.json", SAMPLE])
	assert_array(saved).is_equal(
		[SAVED + "/over_the_bridge.json", SAVED + "/copy.json", SAVED + "/over_the_bridge.json"]
	)


func test_a_level_is_not_saved_or_loaded_where_it_should_not_be(
	line: String,
	reply: String,
	_test_parameters := [
		["save /tmp/level.json", "error: a level is saved in a .json file under res:// or user://"],
		["save user://levels/level.txt", "error: a level is saved in a .json file under res://"],
		["save user://a/../../level.json", "error: a level is saved in a .json file under res://"],
		["load nowhere at all", "error: user://test_level_command_line/nowhere_at_all.json is not"],
	]
) -> void:
	assert_str(_commands.run(line)).starts_with(reply)
