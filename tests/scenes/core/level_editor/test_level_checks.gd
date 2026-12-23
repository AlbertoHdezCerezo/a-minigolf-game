extends GdUnitTestSuite
## LevelChecks: a level that can be played has no issues; a missing or extra tee or cup, a
## tile the tileset does not have, tiles on one cell, a cup the tee does not reach and tiles
## cut off from the tee are each reported once, in a fixed order, with their tiles sorted.
## Tiles are joined over an edge at one height that carries no wall and that neither tile
## closes: a ramp only at its two ends, a tile with blocks only where they leave an opening.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const FIRST_TILES: String = "res://resources/core/levels/first_tiles.json"


func test_a_tee_and_a_cup_joined_by_floor_have_no_issues() -> void:
	var level: LevelData = _row([&"tee", &"floor", &"cup"])

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(issues).is_empty()


func test_a_tile_buried_under_another_on_solid_ground_is_no_way() -> void:
	var level: LevelData = _row([&"tee", &"floor", &"cup"])
	level.layers.append(LevelLayer.new())
	level.set_tile(1, Vector2i(1, 0), LevelTile.new(&"floor", 0, GridSide.EVERY_SIDE))

	assert_bool(_kinds(LevelChecks.run(level, TILESET)).has(LevelIssue.CUP_UNREACHABLE)).is_true()

	# With no ground there the upper tile is a deck, and the ball rolls under it.
	level.set_ground(Vector2i(1, 0), false)
	assert_bool(_kinds(LevelChecks.run(level, TILESET)).has(LevelIssue.CUP_UNREACHABLE)).is_false()


func test_a_level_without_a_tee_says_so() -> void:
	var level: LevelData = _row([&"floor", &"cup"])

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(_kinds(issues)).contains_exactly([LevelIssue.NO_TEE])
	assert_str(issues[0].message).is_not_empty()
	assert_array(issues[0].cells).is_empty()


func test_several_tees_are_all_listed_by_layer_then_row_then_column() -> void:
	var level: LevelData = _level(2)
	level.set_tile(1, Vector2i(3, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(0, 1), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(_kinds(issues)).contains_exactly([LevelIssue.SEVERAL_TEES])
	assert_array(issues[0].cells).contains_exactly(
		[Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(3, 0, 1)]
	)


func test_a_level_without_a_cup_says_so_and_several_cups_are_all_listed() -> void:
	var none: Array[LevelIssue] = LevelChecks.run(_row([&"tee", &"floor"]), TILESET)

	assert_array(_kinds(none)).contains_exactly([LevelIssue.NO_CUP])
	assert_array(none[0].cells).is_empty()

	var level: LevelData = _row([&"cup", &"tee", &"cup"])

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(_kinds(issues)).contains_exactly([LevelIssue.SEVERAL_CUPS])
	assert_array(issues[0].cells).contains_exactly([Vector3i(0, 0, 0), Vector3i(2, 0, 0)])


func test_a_tile_the_tileset_does_not_have_is_listed_and_left_out_of_the_rest() -> void:
	var level: LevelData = _row([&"tee", &"cup"])
	level.set_tile(0, Vector2i(5, 5), LevelTile.new(&"moat"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(_kinds(issues)).contains_exactly([LevelIssue.UNKNOWN_TILE])
	assert_array(issues[0].cells).contains_exactly([Vector3i(5, 5, 0)])


func test_two_tiles_that_cover_one_cell_overlap() -> void:
	var level: LevelData = _row([&"tee", &"ramp_long", &"floor"])
	level.set_tile(0, Vector2i(0, 1), LevelTile.new(&"floor"))
	level.set_tile(0, Vector2i(1, 1), LevelTile.new(&"floor"))
	level.set_tile(0, Vector2i(2, 1), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	# The long ramp on (1, 0) also covers (2, 0), where the floor is.
	assert_array(_kinds(issues)).contains_exactly([LevelIssue.OVERLAP])
	assert_array(issues[0].cells).contains_exactly([Vector3i(1, 0, 0), Vector3i(2, 0, 0)])


func test_a_cup_the_tee_does_not_reach_is_unreachable() -> void:
	var level: LevelData = _row([&"tee", &"floor"])
	level.set_tile(0, Vector2i(3, 0), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(_kinds(issues)).contains_exactly([LevelIssue.CUP_UNREACHABLE, LevelIssue.CUT_OFF])
	assert_array(issues[0].cells).contains_exactly([Vector3i(3, 0, 0)])
	assert_array(issues[1].cells).contains_exactly([Vector3i(3, 0, 0)])


func test_tiles_the_tee_does_not_reach_are_cut_off() -> void:
	var level: LevelData = _row([&"tee", &"cup"])
	level.set_tile(0, Vector2i(4, 4), LevelTile.new(&"floor"))
	level.set_tile(0, Vector2i(3, 2), LevelTile.new(&"floor"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(_kinds(issues)).contains_exactly([LevelIssue.CUT_OFF])
	assert_array(issues[0].cells).contains_exactly([Vector3i(3, 2, 0), Vector3i(4, 4, 0)])


func test_issues_come_in_a_fixed_order() -> void:
	var level: LevelData = _level(1)
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"cup"))
	level.set_tile(0, Vector2i(4, 0), LevelTile.new(&"cup"))
	level.set_tile(0, Vector2i(6, 0), LevelTile.new(&"moat"))
	level.set_tile(0, Vector2i(8, 0), LevelTile.new(&"ramp_long"))
	level.set_tile(0, Vector2i(9, 0), LevelTile.new(&"floor"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	(
		assert_array(_kinds(issues))
		. contains_exactly(
			[
				LevelIssue.SEVERAL_CUPS,
				LevelIssue.UNKNOWN_TILE,
				LevelIssue.OVERLAP,
				LevelIssue.CUT_OFF,
			]
		)
	)


func test_a_wall_between_two_tiles_cuts_them_off() -> void:
	var walled_tee: LevelData = _row([&"tee", &"cup"])
	walled_tee.tile_at(0, Vector2i(0, 0)).walls = GridSide.EAST
	var walled_cup: LevelData = _row([&"tee", &"cup"])
	walled_cup.tile_at(0, Vector2i(1, 0)).walls = GridSide.WEST

	var behind_the_tee: Array[LevelIssue] = LevelChecks.run(walled_tee, TILESET)
	var behind_the_cup: Array[LevelIssue] = LevelChecks.run(walled_cup, TILESET)

	var cut_off: Array[StringName] = [LevelIssue.CUP_UNREACHABLE, LevelIssue.CUT_OFF]
	assert_array(_kinds(behind_the_tee)).contains_exactly(cut_off)
	assert_array(_kinds(behind_the_cup)).contains_exactly(cut_off)


func test_a_wall_on_an_edge_that_cannot_carry_one_cuts_nothing_off() -> void:
	var level: LevelData = _level(2)
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	# A ramp carries walls only along its long sides: these two are never built.
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"ramp_1", 0, GridSide.EAST | GridSide.WEST))
	level.set_tile(1, Vector2i(2, 0), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(issues).is_empty()


func test_a_ramp_joins_two_decks_one_rise_apart() -> void:
	var level: LevelData = _level(2)
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"ramp_1"))
	level.set_tile(1, Vector2i(2, 0), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(issues).is_empty()


func test_a_ramp_does_not_join_decks_at_the_wrong_height() -> void:
	var level: LevelData = _level(2)
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"ramp_2"))
	level.set_tile(1, Vector2i(2, 0), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	# The ramp is reached at its low end; the cup is one step below its high end.
	assert_array(_kinds(issues)).contains_exactly([LevelIssue.CUP_UNREACHABLE, LevelIssue.CUT_OFF])
	assert_array(issues[1].cells).contains_exactly([Vector3i(2, 0, 1)])


func test_a_ramp_is_not_crossed_over_its_long_sides() -> void:
	var level: LevelData = _level(1)
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(0, 1), LevelTile.new(&"ramp_1"))
	level.set_tile(0, Vector2i(0, 2), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(_kinds(issues)).contains_exactly([LevelIssue.CUP_UNREACHABLE, LevelIssue.CUT_OFF])
	assert_array(issues[1].cells).contains_exactly([Vector3i(0, 1, 0), Vector3i(0, 2, 0)])


func test_a_turned_ramp_climbs_the_way_it_is_turned() -> void:
	var level: LevelData = _level(2)
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	# One quarter turn clockwise: the ramp climbs to the south.
	level.set_tile(0, Vector2i(0, 1), LevelTile.new(&"ramp_1", 1))
	level.set_tile(1, Vector2i(0, 2), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(issues).is_empty()


func test_a_long_ramp_joins_decks_at_its_two_ends() -> void:
	var level: LevelData = _level(2)
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"ramp_long"))
	level.set_tile(1, Vector2i(3, 0), LevelTile.new(&"cup"))

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(issues).is_empty()


func test_a_bank_corner_is_closed_on_two_sides_however_it_is_turned() -> void:
	for turns: int in GridSide.TURNS:
		var corner := LevelTile.new(&"bank_corner", turns)
		var north: int = GridSide.rotated(GridSide.NORTH, turns)
		var east: int = GridSide.rotated(GridSide.EAST, turns)
		var south: int = GridSide.rotated(GridSide.SOUTH, turns)
		var west: int = GridSide.rotated(GridSide.WEST, turns)

		assert_bool(_is_crossed(corner, west, north)).is_true()
		assert_bool(_is_crossed(corner, west, east)).is_false()
		assert_bool(_is_crossed(corner, north, south)).is_false()


func test_a_tile_is_closed_only_where_its_own_walls_cover_a_whole_edge() -> void:
	var hall := LevelTile.new(&"narrow_hall")
	var funnel := LevelTile.new(&"funnel")
	var gate := LevelTile.new(&"gate")

	for lane: LevelTile in [hall, funnel]:
		assert_bool(_is_crossed(lane, GridSide.WEST, GridSide.EAST)).is_true()
		assert_bool(_is_crossed(lane, GridSide.WEST, GridSide.NORTH)).is_false()
		assert_bool(_is_crossed(lane, GridSide.WEST, GridSide.SOUTH)).is_false()
	assert_bool(_is_crossed(gate, GridSide.WEST, GridSide.EAST)).is_true()
	assert_bool(_is_crossed(gate, GridSide.NORTH, GridSide.SOUTH)).is_true()


func test_the_first_tiles_level_has_no_issues() -> void:
	var level: LevelData = LevelFile.read(FIRST_TILES).level

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(issues).is_empty()


## A level with [param layers] empty layers.
func _level(layers: int) -> LevelData:
	var level := LevelData.new()
	while level.layers.size() < layers:
		level.layers.append(LevelLayer.new())
	return level


## A level with [param tiles] in a row on its one layer, from the cell (0, 0) to the east. A
## tile longer than one cell pushes the next one no further: they overlap.
func _row(tiles: Array[StringName]) -> LevelData:
	var level: LevelData = _level(1)
	for x: int in tiles.size():
		level.set_tile(0, Vector2i(x, 0), LevelTile.new(tiles[x]))
	return level


func _kinds(issues: Array[LevelIssue]) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for issue: LevelIssue in issues:
		kinds.append(issue.kind)
	return kinds


## Whether the ball gets from a tee on the [param from] side of [param tile] to a cup on its
## [param to] side, all on one layer.
func _is_crossed(tile: LevelTile, from: int, to: int) -> bool:
	var level: LevelData = _level(1)
	level.set_tile(0, GridSide.offset(from), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i.ZERO, tile)
	level.set_tile(0, GridSide.offset(to), LevelTile.new(&"cup"))
	return LevelChecks.run(level, TILESET).is_empty()
