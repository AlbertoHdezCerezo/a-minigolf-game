extends GdUnitTestSuite
## LevelFile: a level is written as readable JSON and read back the same; a text that breaks
## the format or its limits is refused whole, with a message.

const SAVED: String = "user://test_level_file/level.json"
const MINIMAL: String = '{ "version": 1, "layers": [ { "tiles": [%s] } ] }'
const GROUND: String = '{ "version": 1, "layers": [ { "tiles": [] } ], "ground": [ %s ] }'
const RAMPS: String = '{ "version": 1, "layers": [ { "tiles": [] } ], "ramps": [ %s ] }'
const END: String = '{ "layer": 0, "rect": [0, 0, 0, 0], "side": "east" }'


func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVED))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVED.get_base_dir()))


func test_a_level_reads_back_as_it_was_written() -> void:
	var level: LevelData = _sample()

	var read: LevelData = LevelFile.parse(LevelFile.to_text(level)).level

	assert_str(read.name).is_equal("First steps")
	assert_str(String(read.biome)).is_equal("rose_terrace")
	assert_int(read.ground_depth).is_equal(8)
	assert_int(read.layers.size()).is_equal(3)
	assert_bool(read.tile_at(0, Vector2i(0, 0)).equals(level.tile_at(0, Vector2i(0, 0)))).is_true()
	(
		assert_bool(read.tile_at(2, Vector2i(3, -1)).equals(level.tile_at(2, Vector2i(3, -1))))
		. is_true()
	)
	assert_dict(read.layers[1].tiles).is_empty()
	assert_array(read.open_ground.keys()).contains_exactly_in_any_order(level.open_ground.keys())


func test_the_text_is_the_same_after_a_round_trip() -> void:
	var text: String = LevelFile.to_text(_sample())

	assert_str(LevelFile.to_text(LevelFile.parse(text).level)).is_equal(text)


func test_each_tile_is_written_on_its_own_line() -> void:
	var text: String = LevelFile.to_text(_sample())

	assert_str(text).contains(
		'\t\t\t{ "x": 0, "y": 0, "tile": "tee", "rot": 1, "walls": ["north", "west"] },\n'
	)


func test_tiles_are_written_row_by_row_whatever_the_order_they_were_placed_in() -> void:
	var level := LevelData.new()
	level.set_tile(0, Vector2i(1, 1), LevelTile.new(&"cup"))
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))

	var text: String = LevelFile.to_text(level)

	assert_bool(text.find('"tee"') < text.find('"cup"')).is_true()


func test_cells_without_ground_are_written_as_rectangles() -> void:
	var text: String = LevelFile.to_text(_sample())

	assert_str(text).contains('{ "rect": [2, 0, 3, 1], "mode": "none" }')


func test_a_level_is_saved_to_a_file_and_read_from_it() -> void:
	assert_int(LevelFile.write(_sample(), SAVED)).is_equal(OK)

	var file: LevelFile = LevelFile.read(SAVED)

	assert_str(file.error).is_empty()
	assert_str(file.level.name).is_equal("First steps")


func test_saving_again_replaces_the_file() -> void:
	var level: LevelData = _sample()
	LevelFile.write(level, SAVED)
	level.name = "Second steps"

	assert_int(LevelFile.write(level, SAVED)).is_equal(OK)

	assert_str(LevelFile.read(SAVED).level.name).is_equal("Second steps")
	assert_bool(FileAccess.file_exists(SAVED + ".tmp")).is_false()


func test_a_level_that_could_not_be_read_back_is_not_saved() -> void:
	var level: LevelData = _sample()
	level.set_tile(0, Vector2i(LevelFile.MAX_COORDINATE + 1, 0), LevelTile.new(&"floor"))

	assert_int(LevelFile.write(level, SAVED)).is_equal(ERR_INVALID_DATA)

	assert_bool(FileAccess.file_exists(SAVED)).is_false()


func test_a_missing_file_is_refused() -> void:
	var file: LevelFile = LevelFile.read("user://test_level_file/nothing.json")

	assert_object(file.level).is_null()
	assert_str(file.error).contains("no level file")


func test_an_id_is_lower_case_letters_digits_and_underscores_no_longer_than_a_name() -> void:
	assert_bool(LevelFile.is_id("rose_terrace_2")).is_true()
	assert_bool(LevelFile.is_id("Rose")).is_false()
	assert_bool(LevelFile.is_id("../rose")).is_false()
	assert_bool(LevelFile.is_id("rose\n")).is_false()
	assert_bool(LevelFile.is_id("")).is_false()
	assert_bool(LevelFile.is_id("a".repeat(LevelFile.MAX_NAME_LENGTH))).is_true()
	assert_bool(LevelFile.is_id("a".repeat(LevelFile.MAX_NAME_LENGTH + 1))).is_false()


func test_a_tile_without_rot_or_walls_is_unturned_and_open() -> void:
	var file: LevelFile = LevelFile.parse(MINIMAL % '{ "x": 1, "y": 2, "tile": "floor" }')

	var tile: LevelTile = file.level.tile_at(0, Vector2i(1, 2))
	assert_bool(tile.equals(LevelTile.new(&"floor"))).is_true()


func test_a_broken_text_is_refused_with_a_message(
	text: String,
	message: String,
	_test_parameters := [
		["{", "Not JSON"],
		["[]", "JSON object"],
		['{ "version": 2, "layers": [ { "tiles": [] } ] }', "version 1"],
		['{ "version": 1 }', "layers"],
		['{ "version": 1, "layers": [] }', "layers"],
		['{ "version": 1, "layers": [ 3 ] }', "a layer is an object"],
		['{ "version": 1, "name": 4, "layers": [ { "tiles": [] } ] }', "name"],
		['{ "version": 1, "biome": "Rose!", "layers": [ { "tiles": [] } ] }', "biome"],
		['{ "version": 1, "ground_depth": 0.5, "layers": [ { "tiles": [] } ] }', "ground_depth"],
		[MINIMAL % '{ "x": 0.5, "y": 0, "tile": "floor" }', "x and y"],
		[MINIMAL % '{ "x": 9999, "y": 0, "tile": "floor" }', "x and y"],
		[MINIMAL % '{ "x": 4294967297, "y": 0, "tile": "floor" }', "x and y"],
		[MINIMAL % '{ "x": 1e300, "y": 0, "tile": "floor" }', "x and y"],
		[MINIMAL % '{ "x": 3.000001, "y": 0, "tile": "floor" }', "x and y"],
		[MINIMAL % '{ "x": 0, "y": 0, "tile": "floor\\n" }', "id of a tile"],
		[MINIMAL % '{ "x": 0, "y": 0, "tile": "floor", "rotation": 1 }', "a tile holds only"],
		['{ "version": 1, "layers": [ { "tiles": [] } ], "holes": [] }', "A level holds only"],
		[GROUND % '{ "rect": [-1e300, 0, 0, 0], "mode": "none" }', "whole numbers"],
		[GROUND % '{ "rect": [-512, -512, 512, 512], "mode": "none" }', "at most"],
		[MINIMAL % '{ "x": 0, "y": 0, "tile": "../floor" }', "id of a tile"],
		[MINIMAL % '{ "x": 0, "y": 0, "tile": "floor", "rot": 4 }', "rot"],
		[MINIMAL % '{ "x": 0, "y": 0, "tile": "floor", "walls": ["up"] }', "walls"],
		[
			MINIMAL % '{ "x": 0, "y": 0, "tile": "floor" }, { "x": 0, "y": 0, "tile": "cup" }',
			"two tiles",
		],
		[
			GROUND % '{ "rect": [0, 0, 1], "mode": "none" }',
			"rect",
		],
		[
			GROUND % '{ "rect": [0, 0, 1, 1], "mode": "arches" }',
			"ground mode",
		],
	]
) -> void:
	var file: LevelFile = LevelFile.parse(text)

	assert_object(file.level).is_null()
	assert_str(file.error).contains(message)


func test_more_layers_than_the_limit_are_refused() -> void:
	var layers: Array[String] = []
	layers.resize(LevelFile.MAX_LAYERS + 1)
	layers.fill('{ "tiles": [] }')

	var file: LevelFile = LevelFile.parse('{ "version": 1, "layers": [%s] }' % ", ".join(layers))

	assert_object(file.level).is_null()
	assert_str(file.error).contains("layers")


func test_more_tiles_than_the_limit_are_refused() -> void:
	var tiles: Array[String] = []
	for index: int in LevelFile.MAX_TILES + 1:
		tiles.append('{ "x": %d, "y": %d, "tile": "floor" }' % [index % 100, index / 100])

	var file: LevelFile = LevelFile.parse(MINIMAL % ", ".join(tiles))

	assert_object(file.level).is_null()
	assert_str(file.error).contains("at most")


func test_ramps_are_written_one_a_line_and_read_back_as_they_were() -> void:
	var level: LevelData = _sample()
	var ramp := LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(1, 0, 1, 2), GridSide.EAST),
		LevelRampEnd.new(2, Rect2i(3, -1, 1, 1), GridSide.SOUTH)
	)
	ramp.curve = 0.35
	ramp.slope = 1.0
	ramp.width = 1.5
	level.ramps.append(ramp)
	level.ramps.append(LevelRamp.new(ramp.to.duplicate(), ramp.from.duplicate()))

	var text: String = LevelFile.to_text(level)
	var read: LevelData = LevelFile.parse(text).level

	(
		assert_str(text)
		. contains(
			(
				'\t\t{ "from": { "layer": 0, "rect": [1, 0, 1, 1], "side": "east" }, "to": { "layer": 2,'
				+ ' "rect": [3, -1, 3, -1], "side": "south" }, "curve": 0.35, "slope": 1, "width": 1.5 },\n'
			)
		)
	)
	assert_int(read.ramps.size()).is_equal(2)
	assert_bool(read.ramps[0].equals(ramp)).is_true()
	assert_bool(read.ramps[1].equals(level.ramps[1])).is_true()
	assert_str(LevelFile.to_text(read)).is_equal(text)
	# A level without ramps is written without the list, as it was before ramps.
	assert_str(LevelFile.to_text(_sample())).not_contains("ramps")


@warning_ignore("unused_parameter")
func test_a_broken_ramp_is_refused_with_a_message(
	ramp: String,
	message: String,
	_test_parameters := [
		['"none"', "a ramp holds"],
		['{ "from": END, "to": END, "colour": 1 }', "a ramp holds"],
		['{ "from": END }', "an end holds"],
		['{ "from": END, "to": { "layer": 5, "rect": [0, 0, 0, 0], "side": "east" } }', "end"],
		['{ "from": END, "to": { "layer": 0, "rect": [0, 0, 0], "side": "east" } }', "end"],
		['{ "from": END, "to": { "layer": 0, "rect": [0, 0, 0, 0], "side": "up" } }', "end"],
		['{ "from": END, "to": { "layer": 0, "rect": [0, 0, 40, 0], "side": "east" } }', "end"],
		['{ "from": END, "to": { "layer": 0, "rect": [90, 0, 90, 0], "side": "east" } }', "apart"],
		['{ "from": END, "to": END, "curve": 2 }', "curve is from 0"],
		['{ "from": END, "to": END, "slope": "steep" }', "curve is from 0"],
		['{ "from": END, "to": END, "width": 3 }', "curve is from 0"],
	]
) -> void:
	# END stands for a good end.
	var file: LevelFile = LevelFile.parse(RAMPS % ramp.replace("END", END))

	assert_object(file.level).is_null()
	assert_str(file.error).contains(message)


func test_a_ramp_is_read_in_the_steps_it_is_kept_in_and_its_rect_either_way_round() -> void:
	var far: String = '{ "layer": 0, "rect": [4, 2, 3, 0], "side": "west" }'
	var written: String = '{ "from": END, "to": %s, "curve": 0.333, "width": 1.6 }' % far

	var level: LevelData = LevelFile.parse(RAMPS % written.replace("END", END)).level

	assert_that(level.ramps[0].to.cells).is_equal(Rect2i(3, 0, 2, 3))
	assert_float(level.ramps[0].curve).is_equal_approx(0.33, 0.00001)
	assert_float(level.ramps[0].width).is_equal(1.5)
	# What is written back is what was read.
	var again: LevelData = LevelFile.parse(LevelFile.to_text(level)).level
	assert_bool(again.ramps[0].equals(level.ramps[0])).is_true()


func test_more_ramps_than_the_limit_are_refused() -> void:
	var ramps := PackedStringArray()
	for index: int in LevelFile.MAX_RAMPS + 1:
		ramps.append('{ "from": %s, "to": %s }' % [END, END])

	var file: LevelFile = LevelFile.parse(RAMPS % ", ".join(ramps))

	assert_object(file.level).is_null()
	assert_str(file.error).contains("at most %d ramps" % LevelFile.MAX_RAMPS)


func _sample() -> LevelData:
	var level := LevelData.new()
	level.name = "First steps"
	level.biome = &"rose_terrace"
	level.ground_depth = 8
	level.layers.append(LevelLayer.new())
	level.layers.append(LevelLayer.new())
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee", 1, GridSide.NORTH | GridSide.WEST))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	level.set_tile(2, Vector2i(3, -1), LevelTile.new(&"cup", 0, GridSide.EVERY_SIDE))
	for cell: Vector2i in [Vector2i(2, 0), Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 1)]:
		level.set_ground(cell, false)
	return level
