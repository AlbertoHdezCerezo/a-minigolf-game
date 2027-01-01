extends GdUnitTestSuite
## The introduction of a level, in the level loop: between two levels the title says its name and
## its limits over a hole without its ball, then the ball falls from where the line ended onto the
## tee, where it always was, and the HUD comes in. From the menu the title comes alone over the
## ball, and closes with the shot or by itself. With reduced motion nothing moves. A hole played
## without a level is not introduced. RULE-07, FLOW-07, FLOW-08, PLAT-11, ARC-34.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const LOOP: PackedScene = preload("res://scenes/core/play/level_game_loop/level_game_loop.tscn")
const PHONE: Vector2i = Vector2i(402, 874)
const HOLE: String = "res://resources/core/holes/tower_stair.json"
const FRAME: float = 1.0 / 60.0
const NEAR: float = 0.0001
const PIXELS: float = 3.0
## When the title is open and the ball still away, and after the title has closed.
const READING: float = 1.4
const CLOSED: float = 2.3
## The furthest the ball goes in one frame, in metres.
const NO_JUMP: float = 0.12

var _device: PretendDevice
var _loop: LevelGameLoop
var _title: LevelTitle
var _introduction: LevelIntroduction
var _ball: Ball


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = PHONE
	add_child(screen)
	_loop = LOOP.instantiate()
	screen.add_child(_loop)
	_title = _loop.get_node(^"HudLayer/LevelTitle")
	_introduction = _loop.get_node(^"%LevelIntroduction")
	_ball = _loop.hole.ball
	_loop.start({LevelGameLoop.LEVEL: _level([ShotLimit.new(5), TimeLimit.new(20.0)])})


func test_the_title_says_the_name_and_the_limits_before_the_ball_comes() -> void:
	_loop.show_introduction(READING)

	assert_bool(_title.visible).is_true()
	assert_str((_title.get_node(^"%Name") as Label).text).is_equal("Stair at dusk")
	assert_array(_limits()).is_equal(["0/5", "0:20"])
	assert_bool(_ball.shown.visible).is_false()


func test_a_veil_lies_over_the_hole_while_the_title_shows(
	is_motion_reduced: bool, _test_parameters := [[false], [true]]
) -> void:
	_device.is_motion_reduced = is_motion_reduced
	var veil: CanvasItem = _title.get_node(^"%Veil")

	_title.show_at(_title.open_time, _title.open_time + 1.0)
	assert_float(veil.modulate.a).is_equal_approx(1.0, NEAR)

	_title.show_at(_title.open_time + 1.0 + _title.close_time - NEAR, _title.open_time + 1.0)
	assert_float(veil.modulate.a).is_equal_approx(0.0, 0.01)


func test_the_title_is_written_in_the_ink_that_reads_over_the_sky_behind_it(
	top: Color,
	centre: Color,
	is_dark: bool,
	_test_parameters := [
		[Color.BLACK, Color.BLACK, false],
		[Color.WHITE, Color.WHITE, true],
		[Color.BLACK, Color.WHITE, true],
	]
) -> void:
	var biome: BiomeConfig = _loop.hole.biome
	biome.sky.top_color = top
	biome.sky.center_color = centre
	# The title is right at the centre of this sky.
	biome.sky_shape.center_height = _introduction.title_height
	_loop.hole.build_changed.emit()

	assert_bool((_title.get_node(^"%Body") as CanvasItem).modulate.get_luminance() < 0.5).is_equal(
		is_dark
	)


func test_a_level_without_limits_says_only_its_name() -> void:
	_loop.start({LevelGameLoop.LEVEL: _level([])})
	_loop.show_introduction(READING)

	assert_bool(_title.visible).is_true()
	assert_array(_limits()).is_empty()


func test_a_level_gone_on_with_says_how_its_limits_stand() -> void:
	var progress := LevelProgress.new()
	progress.shots = 2
	progress.seconds = 5.0
	progress.ball_position = _ball.global_position
	progress.replay = LevelReplay.new(_loop.hole.data.fingerprint())
	var level: Level = _level([ShotLimit.new(5), TimeLimit.new(20.0)])
	_loop.start({LevelGameLoop.LEVEL: level, LevelGameLoop.PROGRESS: progress})

	assert_array(_limits()).is_equal(["2/5", "0:15"])


func test_the_ball_comes_out_of_the_line_and_falls_onto_the_tee_without_a_jump() -> void:
	var tee: Vector3 = _ball.global_position
	var time: float = 0.0
	while not _ball.shown.visible or time == 0.0:
		time += FRAME
		_loop.show_introduction(time)
	var camera: Camera3D = _loop.get_viewport().get_camera_3d()
	var first: Vector2 = camera.unproject_position(_ball.shown.global_position)

	assert_vector(first).is_equal_approx(_title.line_position, Vector2.ONE * PIXELS)

	var last: Vector3 = _ball.shown.global_position
	while time < _loop.introduction_time:
		time += FRAME
		_loop.show_introduction(time)
		assert_float(_ball.shown.global_position.distance_to(last)).is_less(NO_JUMP)
		assert_vector(_ball.global_position).is_equal(tee)
		last = _ball.shown.global_position

	assert_vector(last).is_equal_approx(tee, Vector3.ONE * NEAR)


func test_the_hud_comes_in_as_the_title_closes() -> void:
	var hud: LevelGameHud = _loop.get_node(^"%LevelGameHud")
	_loop.show_introduction(READING)
	assert_bool(hud.visible).is_false()

	_loop.show_introduction(CLOSED)
	assert_bool(hud.visible).is_true()


func test_the_hud_is_all_there_when_the_introduction_ends(
	is_motion_reduced: bool, _test_parameters := [[false], [true]]
) -> void:
	_device.is_motion_reduced = is_motion_reduced

	assert_float(_introduction.hud_presence_at(_loop.introduction_time)).is_equal_approx(1.0, NEAR)


func test_ended_half_way_the_ball_is_on_the_tee_and_the_title_is_gone() -> void:
	_loop.show_introduction(READING)
	_loop.end_introduction()

	assert_bool(_title.visible).is_false()
	assert_bool(_ball.shown.visible).is_true()
	assert_vector(_ball.shown.global_position).is_equal_approx(
		_ball.global_position, Vector3.ONE * NEAR
	)


func test_from_the_menu_the_title_comes_over_the_ball_and_leaves_by_itself() -> void:
	_loop.introduce()
	_play(1.5)

	assert_bool(_title.visible).is_true()
	assert_bool(_ball.shown.visible).is_true()

	_play(2.0)

	assert_bool(_title.visible).is_false()


func test_the_first_shot_closes_the_title() -> void:
	_loop.introduce()
	_play(1.9)
	_ball.shot_taken.emit(Vector3.RIGHT)
	_play(_title.close_time + FRAME)

	assert_bool(_title.visible).is_false()


func test_a_quick_first_shot_still_leaves_time_to_read() -> void:
	_loop.introduce()
	_play(0.2)
	_ball.shot_taken.emit(Vector3.RIGHT)
	_play(READING - 0.2)

	assert_bool(_title.visible).is_true()

	_play(1.0)

	assert_bool(_title.visible).is_false()


func test_with_reduced_motion_the_ball_is_there_at_once_and_never_moves() -> void:
	_device.is_motion_reduced = true
	var time: float = 0.0
	while time < _loop.introduction_time:
		time += FRAME
		_loop.show_introduction(time)
		assert_vector(_ball.shown.global_position).is_equal_approx(
			_ball.global_position, Vector3.ONE * NEAR
		)

	assert_bool(_ball.shown.visible).is_true()
	assert_bool(_title.visible).is_false()


func test_the_ball_ends_on_the_tee_when_the_device_changes_on_its_way(
	is_reduced_at_first: bool, _test_parameters := [[false], [true]]
) -> void:
	_device.is_motion_reduced = is_reduced_at_first
	var length: float = _loop.introduction_time
	_loop.show_introduction(length / 2.0)

	_device.is_motion_reduced = not is_reduced_at_first
	_loop.show_introduction(length)
	_loop.end_introduction()

	assert_bool(_ball.shown.visible).is_true()
	assert_vector(_ball.shown.global_position).is_equal_approx(
		_ball.global_position, Vector3.ONE * NEAR
	)
	assert_bool(_title.visible).is_false()


func test_a_limit_about_to_run_out_stands_still_in_the_title() -> void:
	_loop.start({LevelGameLoop.LEVEL: _level([TimeLimit.new(1.0)])})

	assert_bool(_title.get_node(^"%Limits").get_child(0).is_processing()).is_false()


func test_a_hole_without_a_level_is_not_introduced() -> void:
	_loop.start({LevelGameLoop.HOLE: HOLE})
	_loop.show_introduction(READING)
	_loop.introduce()
	_play(READING)

	assert_bool(_title.visible).is_false()
	assert_bool(_ball.shown.visible).is_true()


func test_a_name_too_long_for_the_screen_is_written_smaller() -> void:
	var level: Level = _level([])
	level.name = "The very long way around the old lighthouse"
	_loop.start({LevelGameLoop.LEVEL: level})
	var label: Label = _title.get_node(^"%Name")

	assert_float(label.get_minimum_size().x * label.scale.x).is_less_equal(
		_title.widest_name + PIXELS
	)


func _level(constraints: Array[GameConstraint]) -> Level:
	var level := Level.new()
	level.name = "Stair at dusk"
	level.hole = &"tower_stair"
	level.mode.constraints = constraints
	return level


func _limits() -> Array[String]:
	var texts: Array[String] = []
	for readout: Node in _title.get_node(^"%Limits").get_children():
		texts.append((readout.get_node(^"%Text") as RollingText).text)
	return texts


func _play(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		if _introduction.is_processing():
			_introduction._process(FRAME)
