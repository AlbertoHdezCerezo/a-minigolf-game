extends GdUnitTestSuite
## LevelSnapshot: a picture lies over the level from the moment it is covered, shows as much as it
## is told, and is dropped once none of it shows. FLOW-07, FLOW-08, ARC-34.

const SNAPSHOT: PackedScene = preload("res://scenes/core/level_snapshot/level_snapshot.tscn")
const LOOP: PackedScene = preload("res://scenes/core/level_game_loop/level_game_loop.tscn")
const HOLE: String = "res://resources/core/holes/tower_stair.json"

var _snapshot: LevelSnapshot
var _picture: TextureRect
var _loop: LevelGameLoop


func before_test() -> void:
	_loop = auto_free(LOOP.instantiate())
	add_child(_loop)
	_loop.start({LevelGameLoop.HOLE: HOLE})
	_snapshot = auto_free(SNAPSHOT.instantiate())
	add_child(_snapshot)
	_picture = _snapshot.get_node(^"%Picture")


func test_nothing_lies_over_the_level_at_first() -> void:
	assert_bool(_picture.visible).is_false()


func test_covering_a_level_lays_its_whole_picture_over_it() -> void:
	_snapshot.cover(_loop.hole)

	assert_bool(_picture.visible).is_true()
	assert_object(_picture.texture).is_not_null()
	assert_float(_snapshot.opacity).is_equal(1.0)


func test_a_picture_that_does_not_show_any_more_is_dropped() -> void:
	_snapshot.cover(_loop.hole)

	_snapshot.opacity = 0.5
	assert_float(_picture.modulate.a).is_equal_approx(0.5, 0.001)
	assert_bool(_picture.visible).is_true()

	_snapshot.opacity = 0.0
	assert_bool(_picture.visible).is_false()
	assert_object(_picture.texture).is_null()
