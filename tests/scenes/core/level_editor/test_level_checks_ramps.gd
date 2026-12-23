extends GdUnitTestSuite
## LevelChecks, its flexible ramps: a ramp takes the ball from the tiles at one end to those
## at the other, wall or no wall, and a ramp that does not join a free side of tiles at both
## ends is an issue.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")


func test_a_ramp_takes_the_ball_to_a_deck_it_could_not_get_to() -> void:
	var level: LevelData = _two_decks()
	assert_bool(_kinds(level).has(LevelIssue.CUP_UNREACHABLE)).is_true()

	level.ramps.append(_ramp())

	assert_array(LevelChecks.run(level, TILESET)).is_empty()


func test_a_wall_on_the_side_a_ramp_joins_does_not_stop_the_ball() -> void:
	var level: LevelData = _two_decks()
	level.tile_at(0, Vector2i(1, 0)).walls = GridSide.EAST
	level.tile_at(3, Vector2i(5, 0)).walls = GridSide.WEST
	level.ramps.append(_ramp())

	assert_array(LevelChecks.run(level, TILESET)).is_empty()


func test_a_ramp_whose_end_has_no_tile_is_loose_and_takes_the_ball_nowhere() -> void:
	var level: LevelData = _two_decks()
	level.ramps.append(_ramp())
	level.ramps[0].to.cells.position.y = 1

	var issues: Array[LevelIssue] = LevelChecks.run(level, TILESET)

	assert_array(_kinds(level)).is_equal(
		[LevelIssue.LOOSE_RAMP, LevelIssue.CUP_UNREACHABLE, LevelIssue.CUT_OFF]
	)
	assert_str(issues[0].message).is_equal(
		"A ramp does not join a free side of tiles at both ends."
	)
	assert_array(issues[0].cells).is_equal([Vector3i(1, 0, 0), Vector3i(5, 1, 3)])


func test_a_ramp_on_a_side_with_a_tile_beyond_it_is_loose() -> void:
	var level: LevelData = _two_decks()
	level.ramps.append(_ramp())
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"floor"))

	assert_bool(_kinds(level).has(LevelIssue.LOOSE_RAMP)).is_true()


func test_a_ramp_is_loose_on_a_side_the_ball_cannot_leave_by() -> void:
	# The high end of a ramp tile: its edge is a step above where the flexible ramp starts.
	var level: LevelData = _two_decks()
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"ramp_1"))
	level.ramps.append(_ramp())
	assert_bool(_kinds(level).has(LevelIssue.LOOSE_RAMP)).is_true()
	# Its low end, on the layer's own height, is a side like any other.
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"ramp_1", 2))
	assert_bool(_kinds(level).has(LevelIssue.LOOSE_RAMP)).is_false()

	# A side the tile's own block closes: the long sides of a ramp tile.
	level.ramps[0].from.side = GridSide.NORTH
	assert_bool(_kinds(level).has(LevelIssue.LOOSE_RAMP)).is_true()


func test_a_ramp_is_loose_where_a_higher_tile_buries_its_start() -> void:
	var level: LevelData = _two_decks()
	level.ramps.append(_ramp())
	# Just beyond the side, a tile two layers up on solid ground: its ground fills the way.
	level.set_tile(2, Vector2i(2, 0), LevelTile.new(&"floor"))
	assert_bool(_kinds(level).has(LevelIssue.LOOSE_RAMP)).is_true()

	level.set_ground(Vector2i(2, 0), false)
	assert_bool(_kinds(level).has(LevelIssue.LOOSE_RAMP)).is_false()

	# Two ends that touch, one above the other, leave the ramp no room either.
	level = _two_decks()
	level.set_tile(3, Vector2i(2, 0), LevelTile.new(&"floor"))
	level.ramps.append(_ramp())
	level.ramps[0].to.cells = Rect2i(2, 0, 1, 1)
	assert_bool(_kinds(level).has(LevelIssue.LOOSE_RAMP)).is_true()


func test_a_ramp_from_a_side_of_several_tiles_joins_them_all() -> void:
	var level: LevelData = _two_decks()
	# Two tiles side by side with a wall between them: only the ramp joins the second.
	level.set_tile(3, Vector2i(5, 1), LevelTile.new(&"cup", 0, GridSide.NORTH))
	level.set_tile(3, Vector2i(5, 0), LevelTile.new(&"floor", 0, GridSide.SOUTH))
	var ramp: LevelRamp = _ramp()
	ramp.to.cells = Rect2i(5, 0, 1, 2)
	level.ramps.append(ramp)

	assert_array(LevelChecks.run(level, TILESET)).is_empty()


func test_a_side_is_free_for_a_ramp_when_its_tiles_are_open_there_and_none_lies_beyond() -> void:
	var level: LevelData = _two_decks()
	var row := Rect2i(0, 0, 2, 1)

	# The two tiles of layer 0 as one: all four sides. One of them: not towards the other.
	assert_int(LevelChecks.ramp_sides(level, TILESET, 0, row)).is_equal(GridSide.EVERY_SIDE)
	assert_int(LevelChecks.ramp_sides(level, TILESET, 0, Rect2i(1, 0, 1, 1))).is_equal(
		GridSide.NORTH | GridSide.EAST | GridSide.SOUTH
	)
	# A cell with no tile in it, another layer, no cells at all: no side.
	assert_int(LevelChecks.ramp_sides(level, TILESET, 0, Rect2i(0, 0, 3, 1))).is_equal(0)
	assert_int(LevelChecks.ramp_sides(level, TILESET, 1, row)).is_equal(0)
	assert_int(LevelChecks.ramp_sides(level, TILESET, 0, Rect2i())).is_equal(0)
	# A higher tile just across a side takes it with the ground under it, and only so.
	level.set_tile(1, Vector2i(2, 0), LevelTile.new(&"floor"))
	assert_int(LevelChecks.ramp_sides(level, TILESET, 0, row)).is_equal(
		GridSide.EVERY_SIDE & ~GridSide.EAST
	)
	level.set_ground(Vector2i(2, 0), false)
	assert_int(LevelChecks.ramp_sides(level, TILESET, 0, row)).is_equal(GridSide.EVERY_SIDE)


func test_the_tiles_within_an_area_are_the_smallest_rectangle_round_them() -> void:
	var level: LevelData = _two_decks()
	level.set_tile(0, Vector2i(1, 2), LevelTile.new(&"floor"))

	assert_that(LevelChecks.tiles_within(level, TILESET, 0, Rect2i(-3, -3, 9, 9))).is_equal(
		Rect2i(0, 0, 2, 3)
	)
	assert_that(LevelChecks.tiles_within(level, TILESET, 0, Rect2i(1, 0, 4, 1))).is_equal(
		Rect2i(1, 0, 1, 1)
	)
	(
		assert_bool(LevelChecks.tiles_within(level, TILESET, 3, Rect2i(0, 0, 2, 1)).has_area())
		. is_false()
	)
	assert_bool(LevelChecks.tiles_within(level, TILESET, 0, Rect2i()).has_area()).is_false()


## A tee and a floor on layer 0, and a cup on layer 3 three tiles to the east.
func _two_decks() -> LevelData:
	var level := LevelData.new()
	for layer: int in 3:
		level.layers.append(LevelLayer.new())
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor"))
	level.set_tile(3, Vector2i(5, 0), LevelTile.new(&"cup"))
	return level


func _ramp() -> LevelRamp:
	return LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(3, Rect2i(5, 0, 1, 1), GridSide.WEST)
	)


func _kinds(level: LevelData) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for issue: LevelIssue in LevelChecks.run(level, TILESET):
		kinds.append(issue.kind)
	return kinds
