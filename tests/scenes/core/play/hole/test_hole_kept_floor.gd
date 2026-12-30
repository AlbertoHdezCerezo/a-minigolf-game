extends GdUnitTestSuite
## Hole and the floor that stays: in the cutout of a hidden ball, a ramp the ball can go up stays
## whole and the block that hides the ball is cut, in the hole that is open; and the circle of a
## ball that got lost closes with the floor it had. SCN-07.

const HOLE_SCENE: PackedScene = preload("res://scenes/core/play/hole/hole.tscn")

var _hole: Hole
var _cutout: OcclusionCutout
var _fade_time: float


func before_test() -> void:
	_hole = auto_free(HOLE_SCENE.instantiate())
	add_child(_hole)
	_cutout = _hole.get_node(^"HoleCutout/OcclusionCutout")
	_fade_time = _cutout.config.fade_time
	# Another hole was open before.
	_hole.open_hole(HoleData.new())
	var data := HoleData.new()
	for layer: int in 4:
		data.add_layer(1)
	data.set_tile(0, Vector2i.ZERO, HoleTile.new(&"tee"))
	data.set_tile(0, Vector2i(1, 0), HoleTile.new(&"ramp_2"))
	# The camera looks from the south east.
	data.set_tile(4, Vector2i(1, 1), HoleTile.new(&"floor"))
	data.set_tile(4, Vector2i(0, 1), HoleTile.new(&"floor"))
	_hole.open_hole(data)
	await _wait()


func after_test() -> void:
	# The config is the one the game uses.
	_cutout.config.fade_time = _fade_time


func test_the_ramp_beside_a_hidden_ball_stays_and_the_block_in_front_does_not() -> void:
	assert_bool(_cutout.is_open).is_true()
	for tile: PlacedTile in _hole.build.tiles:
		assert_bool(_cutout.kept_parts.has(tile.ground_part)).is_equal(tile.layer == 0)


func test_the_circle_closes_with_the_floor_it_had_once_switched_off() -> void:
	var kept: Array[int] = _cutout.kept_parts

	# It would take long to close.
	_cutout.config.fade_time = 10.0
	_cutout.is_enabled = false
	_hole.ball.place_at(Vector3(3.0, 0.0, 3.0))
	await _wait()

	assert_bool(_cutout.is_open).is_true()
	assert_array(_cutout.kept_parts).is_equal(kept)


func _wait() -> void:
	for frame: int in 5:
		await get_tree().physics_frame
		await get_tree().process_frame
