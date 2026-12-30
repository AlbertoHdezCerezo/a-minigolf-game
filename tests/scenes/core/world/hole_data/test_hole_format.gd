extends GdUnitTestSuite
## HoleFormat: a hole is written as readable JSON and read back the same; a text that breaks
## the format or its limits is refused whole, with a message.

const MINIMAL: String = '{ "version": 1, "layers": [ { "tiles": [%s] } ] }'
const GROUND: String = '{ "version": 1, "layers": [ { "tiles": [] } ], "ground": [ %s ] }'
const RAMPS: String = """{
	"version": 1, "layers": [ { "tiles": [] }, { "tiles": [] } ], "ramps": [ %s ]
}"""
const RAMP: String = """{
	"from": { "layer": 0, "rect": [0, 0, 0, 0], "side": "east" },
	"to": { "layer": 1, "rect": [3, 0, 3, 0], "side": "west" }
}"""

var _format := HoleFormat.new()


func test_a_hole_reads_back_as_it_was_written() -> void:
	var hole: HoleData = _sample()

	var read: HoleData = _format.parse(_format.to_text(hole)).value

	assert_str(read.name).is_equal("First steps")
	assert_str(String(read.biome)).is_equal("rose_terrace")
	assert_int(read.ground_depth).is_equal(8)
	assert_int(read.layers.size()).is_equal(3)
	assert_bool(read.tile_at(0, Vector2i(0, 0)).equals(hole.tile_at(0, Vector2i(0, 0)))).is_true()
	assert_bool(read.tile_at(2, Vector2i(3, -1)).equals(hole.tile_at(2, Vector2i(3, -1)))).is_true()
	assert_dict(read.layers[1].tiles).is_empty()
	assert_array(read.open_ground.keys()).contains_exactly_in_any_order(hole.open_ground.keys())


func test_the_text_is_the_same_after_a_round_trip() -> void:
	var text: String = _format.to_text(_sample())

	assert_str(_format.to_text(_format.parse(text).value)).is_equal(text)


func test_each_tile_is_written_on_its_own_line() -> void:
	var text: String = _format.to_text(_sample())

	assert_str(text).contains(
		'\t\t\t{ "x": 0, "y": 0, "tile": "tee", "rot": 1, "walls": ["north", "west"] },\n'
	)


func test_tiles_are_written_row_by_row_whatever_the_order_they_were_placed_in() -> void:
	var hole := HoleData.new()
	hole.set_tile(0, Vector2i(1, 1), HoleTile.new(&"cup"))
	hole.set_tile(0, Vector2i(0, 0), HoleTile.new(&"tee"))

	var text: String = _format.to_text(hole)

	assert_bool(text.find('"tee"') < text.find('"cup"')).is_true()


func test_cells_without_ground_are_written_as_rectangles() -> void:
	var text: String = _format.to_text(_sample())

	assert_str(text).contains('{ "rect": [2, 0, 3, 1], "mode": "none" }')


func test_ramps_are_written_one_a_line_and_read_back_the_same() -> void:
	var hole: HoleData = _sample()
	var low := HoleRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST)
	var high := HoleRampEnd.new(2, Rect2i(3, -1, 1, 1), GridSide.SOUTH)
	hole.ramps.append(HoleRamp.new(low, high))
	hole.ramps.append(HoleRamp.new(high, low, 0.2))

	var text: String = _format.to_text(hole)
	var read: HoleData = _format.parse(text).value

	assert_bool(read.equals(hole)).is_true()
	assert_int(text.count('\n\t\t{ "from"')).is_equal(2)


func test_a_hole_without_ramps_does_not_name_them() -> void:
	assert_str(_format.to_text(_sample())).not_contains("ramps")


func test_a_tile_without_rot_or_walls_is_unturned_and_open() -> void:
	var hole: HoleData = _format.parse(MINIMAL % '{ "x": 1, "y": 2, "tile": "floor" }').value

	var tile: HoleTile = hole.tile_at(0, Vector2i(1, 2))
	assert_bool(tile.equals(HoleTile.new(&"floor"))).is_true()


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
		['{ "version": 1, "layers": [ { "tiles": [] } ], "holes": [] }', "A hole holds only"],
		[RAMPS % "3", "Ramp 0"],
		[RAMPS % RAMP.replace('"layer": 1', '"layer": 2'), "Ramp 0: it joins a layer"],
		['{ "version": 1, "layers": [ { "tiles": [] } ], "ramps": {} }', "ramps is a list"],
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
		[GROUND % '{ "rect": [0, 0, 1, 1], "mode": 3 }', "ground mode"],
		[GROUND % '{ "rect": [0, 0, 1, 1], "mode": [1] }', "ground mode"],
		[GROUND % '{ "rect": [0, 0, 1, 1], "mode": "none", "depth": 1 }', "ground mode"],
		['{ "version": 1, "layers": [ { "tiles": [] } ], "ground": 3 }', "ground is a list"],
		['{ "version": 1, "layers": [ { "tiles": [], "eye": true } ] }', "a layer is an object"],
		['{ "version": 1, "ground_depth": 65, "layers": [ { "tiles": [] } ] }', "ground_depth"],
		['{ "version": 1, "ground_depth": -1, "layers": [ { "tiles": [] } ] }', "ground_depth"],
		[MINIMAL % '{ "x": 0, "y": 0, "tile": "floor", "walls": "north" }', "walls"],
	]
) -> void:
	var file: Parsed = _format.parse(text)

	assert_that(file.value).is_null()
	assert_str(file.error).contains(message)


func test_a_name_longer_than_the_limit_is_refused() -> void:
	var long_name: String = "a".repeat(HoleFormat.MAX_NAME_LENGTH + 1)

	var named: Parsed = _format.parse(
		'{ "version": 1, "name": "%s", "layers": [ { "tiles": [] } ] }' % long_name
	)
	var tiled: Parsed = _format.parse(MINIMAL % ('{ "x": 0, "y": 0, "tile": "%s" }' % long_name))

	assert_str(named.error).contains("name")
	assert_str(tiled.error).contains("id of a tile")


func test_more_layers_than_the_limit_are_refused() -> void:
	var layers: Array[String] = []
	layers.resize(HoleFormat.MAX_LAYERS + 1)
	layers.fill('{ "tiles": [] }')

	var file: Parsed = _format.parse('{ "version": 1, "layers": [%s] }' % ", ".join(layers))

	assert_that(file.value).is_null()
	assert_str(file.error).contains("layers")


func test_more_tiles_than_the_limit_are_refused() -> void:
	var tiles: Array[String] = []
	for index: int in HoleFormat.MAX_TILES + 1:
		tiles.append('{ "x": %d, "y": %d, "tile": "floor" }' % [index % 100, index / 100])

	var file: Parsed = _format.parse(MINIMAL % ", ".join(tiles))

	assert_that(file.value).is_null()
	assert_str(file.error).contains("at most")


func test_more_ramps_than_the_limit_are_refused() -> void:
	var ramps: Array[String] = []
	ramps.resize(HoleFormat.MAX_RAMPS + 1)
	ramps.fill(RAMP)

	var file: Parsed = _format.parse(RAMPS % ", ".join(ramps))

	assert_that(file.value).is_null()
	assert_str(file.error).contains("at most")


func test_a_ramp_that_joins_cells_off_the_grid_is_refused(
	cell: Vector2i, _test_parameters := [[Vector2i(513, 0)], [Vector2i(0, -513)]]
) -> void:
	var hole: HoleData = _sample()
	var low := HoleRampEnd.new(0, Rect2i(cell, Vector2i.ONE), GridSide.EAST)
	var high := HoleRampEnd.new(1, Rect2i(cell, Vector2i.ONE), GridSide.EAST)
	hole.ramps.append(HoleRamp.new(low, high))

	assert_str(_format.parse(_format.to_text(hole)).error).contains("within 512")


func _sample() -> HoleData:
	var hole := HoleData.new()
	hole.name = "First steps"
	hole.biome = &"rose_terrace"
	hole.ground_depth = 8
	hole.layers.append(HoleLayer.new())
	hole.layers.append(HoleLayer.new())
	hole.set_tile(0, Vector2i(0, 0), HoleTile.new(&"tee", 1, GridSide.NORTH | GridSide.WEST))
	hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"floor"))
	hole.set_tile(2, Vector2i(3, -1), HoleTile.new(&"cup", 0, GridSide.EVERY_SIDE))
	for cell: Vector2i in [Vector2i(2, 0), Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 1)]:
		hole.set_ground(cell, false)
	return hole
