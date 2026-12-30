extends GdUnitTestSuite
## Hole: opens any hole with the ball resting on the tee, in its biome and under its own sun
## and wind, which no biome changes, framed by the camera;
## reset() puts the ball back on the tee; it says once when the ball has fallen out of the
## hole; and the occlusion cutout is off while the ball is in the cup. LVL-01, FLOW-01,
## FLOW-03, FLOW-04, SCN-05, SCN-07, ARC-10.

const HOLE_SCENE: PackedScene = preload("res://scenes/core/play/hole/hole.tscn")
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const TOWER_STAIR: String = "res://resources/core/holes/tower_stair.json"
const NOT_A_HOLE: String = "res://project.godot"
const TOLERANCE: float = 0.0001
## Physics frames for a sensor to see a ball that was put somewhere.
const SENSOR_FRAMES: int = 3

var _hole: Hole
var _falls: Array[bool] = []


func before_test() -> void:
	_hole = _open(HOLE_SCENE.instantiate() as Hole)
	_hole.open_file(TOWER_STAIR)


func test_the_hole_opens_with_the_ball_at_rest_on_the_tee() -> void:
	assert_vector(_hole.ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(_hole.ball.is_at_rest).is_true()


func test_the_hole_opens_in_its_biome() -> void:
	var biome: Biome = _hole.get_node("%Biome")

	assert_object(_hole.biome).is_not_null()
	assert_object(biome.config).is_same(_hole.biome)


func test_a_hole_file_is_played_with_the_ball_on_its_tee_in_the_biome_it_names() -> void:
	var hole: Hole = _open(HOLE_SCENE.instantiate() as Hole)

	hole.open_file(TOWER_STAIR)

	var tee: Vector3 = hole.build.tee.ball_position(hole.ball.config.radius)
	assert_object(hole.build.cup).is_not_null()
	assert_vector(hole.ball.global_position).is_equal_approx(tee, _within())
	assert_str(hole.biome.resource_name).is_equal("Rose terrace")


func test_another_hole_takes_the_place_of_the_hole_in_play() -> void:
	var tower_stair: HoleBuild = _hole.build
	var changes: Array[bool] = []
	_hole.build_changed.connect(func() -> void: changes.append(true))
	var other := HoleData.new()
	other.set_tile(0, Vector2i(8, 0), HoleTile.new(&"tee"))
	other.set_tile(0, Vector2i(9, 0), HoleTile.new(&"cup"))

	_hole.open_hole(other)

	assert_int(changes.size()).is_equal(1)
	assert_object(_hole.build).is_not_same(tower_stair)
	assert_bool(tower_stair.is_inside_tree()).is_false()
	assert_vector(_hole.ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_float(_hole.ball.global_position.x).is_equal_approx(2.0, TOLERANCE)


func test_the_camera_frames_the_hole() -> void:
	var rig: CameraRig = _hole.get_node("%CameraRig")

	assert_vector(rig.global_position).is_equal_approx(
		_hole.build.playing_bounds.get_center(), _within()
	)


func test_the_hole_opens_in_its_environment() -> void:
	var environment: LevelEnvironment = _hole.get_node("%LevelEnvironment")

	assert_object(_hole.environment).is_not_null()
	assert_object(environment.config).is_same(_hole.environment)


func test_another_environment_is_shown_when_applied() -> void:
	var environment: LevelEnvironment = _hole.get_node("%LevelEnvironment")
	var other: LevelEnvironmentConfig = LevelEnvironmentConfig.new()

	_hole.apply_environment(other)

	assert_object(_hole.environment).is_same(other)
	assert_object(environment.config).is_same(other)


func test_another_biome_leaves_the_sun_and_the_wind_as_they_are() -> void:
	var windy: LevelEnvironmentConfig = LevelEnvironmentConfig.new()
	windy.sun = SunConfig.new()
	windy.sun.direction_degrees = 30.0
	windy.wind = WindConfig.new()
	windy.wind.strength = 2.0
	_hole.apply_environment(windy)
	var sun: Vector3 = Parameters.read(Parameters.SUN_DIRECTION)

	_hole.apply_biome(BiomeConfig.new())

	assert_vector(Parameters.read(Parameters.SUN_DIRECTION)).is_equal(sun)
	assert_float(Parameters.read(Parameters.WIND_STRENGTH)).is_equal(2.0)


func test_another_biome_is_shown_when_applied() -> void:
	var biome: Biome = _hole.get_node("%Biome")
	var other: BiomeConfig = BiomeConfig.new()

	_hole.apply_biome(other)

	assert_object(_hole.biome).is_same(other)
	assert_object(biome.config).is_same(other)


func test_a_reset_mid_roll_puts_the_ball_on_the_tee_at_rest() -> void:
	_hole.ball.shoot(Vector3.LEFT * 2.0)
	await _wait_for_the_sensors()

	_hole.reset()

	assert_vector(_hole.ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(_hole.ball.is_at_rest).is_true()
	assert_vector(_hole.ball.linear_velocity).is_equal(Vector3.ZERO)


func test_a_ball_below_the_out_of_bounds_height_has_fallen_out() -> void:
	_hole.ball.place_at(_below_the_hole(_hole.build))
	await _wait_for_the_sensors()

	assert_int(_falls.size()).is_equal(1)


func test_a_ball_far_from_the_hole_has_fallen_out_too() -> void:
	_hole.ball.place_at(_below_the_hole(_hole.build) + Vector3(40.0, 0.0, -40.0))
	await _wait_for_the_sensors()

	assert_int(_falls.size()).is_equal(1)


func test_a_ball_on_the_tee_has_not_fallen_out() -> void:
	await _wait_for_the_sensors()

	assert_array(_falls).is_empty()


func test_a_ball_just_above_the_out_of_bounds_height_has_not_fallen_out() -> void:
	var above: Vector3 = _below_the_hole(_hole.build)
	above.y = _hole.build.out_of_bounds_height + _hole.ball.config.radius + 0.01
	# Beside the hole: under its middle there is water, which the ball would fall into.
	above.x = _hole.build.playing_bounds.end.x + 1.0
	_hole.ball.place_at(above)
	await _wait_for_the_sensors()

	assert_array(_falls).is_empty()


func test_the_cutout_is_on_for_the_ball_on_the_tee() -> void:
	await _wait_for_the_sensors()

	assert_object(_cutout().probe.target).is_same(_hole.ball.shown)
	assert_bool(_cutout().is_enabled).is_true()


func test_the_cutout_is_off_with_the_ball_in_the_cup() -> void:
	_hole.ball.place_at(_in_the_cup())
	await _wait_for_the_sensors()

	assert_bool(_cutout().is_enabled).is_false()


func test_the_cutout_is_on_again_when_the_ball_leaves_the_cup() -> void:
	_hole.ball.place_at(_in_the_cup())
	await _wait_for_the_sensors()

	_hole.ball.place_at(_hole.build.cup.global_position + Vector3.UP)
	await _wait_for_the_sensors()

	assert_bool(_cutout().is_enabled).is_true()


func test_the_cutout_is_on_again_after_a_reset_with_the_ball_in_the_cup() -> void:
	_hole.ball.place_at(_in_the_cup())
	await _wait_for_the_sensors()

	_hole.reset()
	await _wait_for_the_sensors()

	assert_bool(_cutout().is_enabled).is_true()


func test_a_file_that_is_not_a_hole_is_refused_and_the_hole_stays() -> void:
	var tower_stair: HoleBuild = _hole.build

	await (
		assert_error(func() -> void: _hole.open_file(NOT_A_HOLE))
		. is_push_error(
			"Hole: %s is not a hole. Not JSON, line 1: Unexpected character." % NOT_A_HOLE
		)
	)

	assert_object(_hole.build).is_same(tower_stair)


## Adds `hole` to the tree and listens for the ball falling out of it.
func _open(hole: Hole) -> Hole:
	add_child(hole)
	auto_free(hole)
	_falls = []
	hole.ball_fell_out.connect(func() -> void: _falls.append(true))
	return hole


func _on_the_tee() -> Vector3:
	return _hole.build.tee.ball_position(_hole.ball.config.radius)


func _cutout() -> OcclusionCutout:
	return _hole.get_node("HoleCutout/OcclusionCutout")


## Where the centre of the ball is when it lies on the bottom of the cup.
func _in_the_cup() -> Vector3:
	var cup: Cup = _hole.build.cup
	var height: float = cup.depth - Cup.LINER_INSET - _hole.ball.config.radius
	return cup.global_position + Vector3.DOWN * height


## A point under the middle of `build`, below its out-of-bounds height.
func _below_the_hole(build: HoleBuild) -> Vector3:
	var point: Vector3 = build.playing_bounds.get_center()
	point.y = build.out_of_bounds_height - 0.5
	return point


func _within() -> Vector3:
	return Vector3.ONE * TOLERANCE


func _wait_for_the_sensors() -> void:
	for frame: int in SENSOR_FRAMES:
		await get_tree().physics_frame
