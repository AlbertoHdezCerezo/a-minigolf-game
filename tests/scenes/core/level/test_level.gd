extends GdUnitTestSuite
## Level: opens any hole with the ball resting on the tee, in its biome and under its own sun
## and wind, which no biome changes, framed by the camera;
## reset() puts the ball back on the tee; it says once when the ball has fallen out of the
## hole; and the ball's occlusion cutout is off while the ball is in the cup. LVL-01, FLOW-01,
## FLOW-03, FLOW-04, SCN-05, SCN-07, ARC-10.

const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")
const TEE_SCENE: PackedScene = preload("res://scenes/core/tee/tee.tscn")
const CUP_SCENE: PackedScene = preload("res://scenes/core/cup/cup.tscn")
const FIRST_TILES: String = "res://resources/core/levels/first_tiles.json"
const TOLERANCE: float = 0.0001
## Physics frames for a sensor to see a ball that was put somewhere.
const SENSOR_FRAMES: int = 3
## Another hole: a tee and a cup in the air, away from where the Tower Stair has its own.
const OTHER_TEE: Vector3 = Vector3(3.0, 2.0, 1.0)
const OTHER_BOUNDS: AABB = AABB(Vector3(2.0, 1.5, 0.0), Vector3(2.0, 1.0, 2.0))
const OTHER_OUT_OF_BOUNDS_HEIGHT: float = 1.0

var _level: Level
var _falls: Array[bool] = []


func before_test() -> void:
	_level = _open(LEVEL_SCENE.instantiate() as Level)


func test_the_hole_opens_with_the_ball_at_rest_on_the_tee() -> void:
	assert_vector(_level.ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(_level.ball.is_at_rest).is_true()


func test_the_hole_opens_in_its_biome() -> void:
	var biome: Biome = _level.get_node("%Biome")

	assert_object(_level.biome).is_not_null()
	assert_object(biome.config).is_same(_level.biome)


func test_a_level_file_is_played_with_the_ball_on_its_tee_in_the_biome_it_names() -> void:
	var level: Level = LEVEL_SCENE.instantiate()
	level.level_path = FIRST_TILES

	_open(level)

	var tee: Vector3 = level.course.tee.ball_position(level.ball.config.radius)
	assert_object(level.course.cup).is_not_null()
	assert_vector(level.ball.global_position).is_equal_approx(tee, _within())
	assert_str(level.biome.resource_name).is_equal("Rose terrace")


func test_another_level_takes_the_place_of_the_hole_in_play() -> void:
	var tower_stair: Course = _level.course
	var changes: Array[bool] = []
	_level.course_changed.connect(func() -> void: changes.append(true))
	var other := LevelData.new()
	other.set_tile(0, Vector2i(8, 0), LevelTile.new(&"tee"))
	other.set_tile(0, Vector2i(9, 0), LevelTile.new(&"cup"))

	_level.open_level(other)

	assert_int(changes.size()).is_equal(1)
	assert_object(_level.course).is_not_same(tower_stair)
	assert_bool(tower_stair.is_inside_tree()).is_false()
	assert_vector(_level.ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_float(_level.ball.global_position.x).is_equal_approx(2.0, TOLERANCE)


func test_the_camera_frames_the_course() -> void:
	var rig: CameraRig = _level.get_node("%CameraRig")

	assert_vector(rig.global_position).is_equal_approx(
		_level.course.playing_bounds.get_center(), _within()
	)


func test_the_hole_opens_in_its_environment() -> void:
	var environment: LevelEnvironment = _level.get_node("%LevelEnvironment")

	assert_object(_level.environment).is_not_null()
	assert_object(environment.config).is_same(_level.environment)


func test_another_environment_is_shown_when_applied() -> void:
	var environment: LevelEnvironment = _level.get_node("%LevelEnvironment")
	var other: LevelEnvironmentConfig = LevelEnvironmentConfig.new()

	_level.apply_environment(other)

	assert_object(_level.environment).is_same(other)
	assert_object(environment.config).is_same(other)


func test_another_biome_leaves_the_sun_and_the_wind_as_they_are() -> void:
	var windy: LevelEnvironmentConfig = LevelEnvironmentConfig.new()
	windy.sun = SunConfig.new()
	windy.sun.direction_degrees = 30.0
	windy.wind = WindConfig.new()
	windy.wind.strength = 2.0
	_level.apply_environment(windy)
	var sun: Vector3 = Parameters.read(Parameters.SUN_DIRECTION)

	_level.apply_biome(BiomeConfig.new())

	assert_vector(Parameters.read(Parameters.SUN_DIRECTION)).is_equal(sun)
	assert_float(Parameters.read(Parameters.WIND_STRENGTH)).is_equal(2.0)


func test_another_biome_is_shown_when_applied() -> void:
	var biome: Biome = _level.get_node("%Biome")
	var other: BiomeConfig = BiomeConfig.new()

	_level.apply_biome(other)

	assert_object(_level.biome).is_same(other)
	assert_object(biome.config).is_same(other)


func test_a_reset_mid_roll_puts_the_ball_on_the_tee_at_rest() -> void:
	_level.ball.shoot(Vector3.LEFT * 2.0)
	await _wait_for_the_sensors()

	_level.reset()

	assert_vector(_level.ball.global_position).is_equal_approx(_on_the_tee(), _within())
	assert_bool(_level.ball.is_at_rest).is_true()
	assert_vector(_level.ball.linear_velocity).is_equal(Vector3.ZERO)


func test_a_ball_below_the_out_of_bounds_height_has_fallen_out() -> void:
	_level.ball.place_at(_below_the_hole(_level.course))
	await _wait_for_the_sensors()

	assert_int(_falls.size()).is_equal(1)


func test_a_ball_far_from_the_hole_has_fallen_out_too() -> void:
	_level.ball.place_at(_below_the_hole(_level.course) + Vector3(40.0, 0.0, -40.0))
	await _wait_for_the_sensors()

	assert_int(_falls.size()).is_equal(1)


func test_a_ball_on_the_tee_has_not_fallen_out() -> void:
	await _wait_for_the_sensors()

	assert_array(_falls).is_empty()


func test_a_ball_just_above_the_out_of_bounds_height_has_not_fallen_out() -> void:
	var above: Vector3 = _below_the_hole(_level.course)
	above.y = _level.course.out_of_bounds_height + _level.ball.config.radius + 0.01
	_level.ball.place_at(above)
	await _wait_for_the_sensors()

	assert_array(_falls).is_empty()


func test_the_cutout_is_on_with_the_ball_on_the_tee() -> void:
	await _wait_for_the_sensors()

	assert_bool(_cutout().is_enabled).is_true()


func test_the_cutout_is_off_with_the_ball_in_the_cup() -> void:
	_level.ball.place_at(_in_the_cup())
	await _wait_for_the_sensors()

	assert_bool(_cutout().is_enabled).is_false()


func test_the_cutout_is_on_again_when_the_ball_leaves_the_cup() -> void:
	_level.ball.place_at(_in_the_cup())
	await _wait_for_the_sensors()

	_level.ball.place_at(_level.course.cup.global_position + Vector3.UP)
	await _wait_for_the_sensors()

	assert_bool(_cutout().is_enabled).is_true()


func test_the_cutout_is_on_again_after_a_reset_with_the_ball_in_the_cup() -> void:
	_level.ball.place_at(_in_the_cup())
	await _wait_for_the_sensors()

	_level.reset()
	await _wait_for_the_sensors()

	assert_bool(_cutout().is_enabled).is_true()


func test_another_course_plays_like_the_real_one() -> void:
	var other: Level = LEVEL_SCENE.instantiate()
	other.course_scene = _other_course_scene()
	other = _open(other)

	assert_vector(other.ball.global_position).is_equal_approx(
		OTHER_TEE + Vector3.UP * other.ball.config.radius, _within()
	)
	assert_float(other.course.out_of_bounds_height).is_equal(OTHER_OUT_OF_BOUNDS_HEIGHT)
	_falls = []
	other.ball.place_at(_below_the_hole(other.course))
	await _wait_for_the_sensors()
	assert_int(_falls.size()).is_equal(1)


## Adds `level` to the tree and listens for the ball falling out of it.
func _open(level: Level) -> Level:
	add_child(level)
	auto_free(level)
	_falls = []
	level.ball_fell_out.connect(func() -> void: _falls.append(true))
	return level


func _on_the_tee() -> Vector3:
	return _level.course.tee.ball_position(_level.ball.config.radius)


func _cutout() -> OcclusionCutout:
	return _level.ball.get_node("%OcclusionCutout")


## Where the centre of the ball is when it lies on the bottom of the cup.
func _in_the_cup() -> Vector3:
	var cup: Cup = _level.course.cup
	var height: float = cup.depth - Cup.LINER_INSET - _level.ball.config.radius
	return cup.global_position + Vector3.DOWN * height


## A point under the middle of `course`, below its out-of-bounds height.
func _below_the_hole(course: Course) -> Vector3:
	var point: Vector3 = course.playing_bounds.get_center()
	point.y = course.out_of_bounds_height - 0.5
	return point


## A hole with nothing but a tee, a cup and its measures, packed as a scene.
func _other_course_scene() -> PackedScene:
	var course: Course = auto_free(Course.new())
	var tee: Tee = TEE_SCENE.instantiate()
	var cup: Cup = CUP_SCENE.instantiate()
	course.add_child(tee)
	course.add_child(cup)
	tee.owner = course
	cup.owner = course
	tee.position = OTHER_TEE
	cup.position = OTHER_TEE + Vector3.RIGHT
	course.tee = tee
	course.cup = cup
	course.playing_bounds = OTHER_BOUNDS
	course.out_of_bounds_height = OTHER_OUT_OF_BOUNDS_HEIGHT
	var scene: PackedScene = PackedScene.new()
	scene.pack(course)
	return scene


func _within() -> Vector3:
	return Vector3.ONE * TOLERANCE


func _wait_for_the_sensors() -> void:
	for frame: int in SENSOR_FRAMES:
		await get_tree().physics_frame
