extends GdUnitTestSuite
## ShotHud in the level, driven by fingers on a pretend touch screen: a press shows nothing,
## the first move shows the HUD at the ball's centre, it hides on a cancel and its shapes hide
## on a shot where the shot was taken, a new aim starts faint, and a change of its config
## shows at once. Fade and dive times are zero, so every change lands at once. SHOT-04,
## SHOT-07, SHOT-09, DBG-01, ARC-13.

const RouterFixture := preload("res://tests/lib/drag_input/test_drag_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
const PHONE: Vector2i = Vector2i(402, 874)
const TOLERANCE: float = 0.0001
const FINGER: int = 0

var _level: Level
var _hud: ShotHud
var _controller: ShotController
var _touch: FakeTouchScreen
var _screen: SubViewport


func before_test() -> void:
	_screen = auto_free(SubViewport.new())
	_screen.size = PHONE
	add_child(_screen)
	_level = auto_free(LEVEL_SCENE.instantiate())
	_controller = _level.get_node(^"ShotController")
	_controller.config = ShotConfig.new()
	_controller.config.dive_time = 0.0
	_hud = _level.get_node(^"ShotHud")
	_hud.config = ShotHudConfig.new()
	_hud.config.fade_in_time = 0.0
	_hud.config.fade_out_time = 0.0
	_hud.config.arm_blend_time = 0.0
	_hud.config.arrow_pop_time = 0.0
	_hud.config.wave_time = 0.0
	_hud.config.gauge_ripple_time = 0.0
	_screen.add_child(_level)
	_level.open_file("res://resources/core/levels/tower_stair.json")
	var router: RouterFixture = auto_free(RouterFixture.new())
	router.config = InputConfig.new()
	_screen.add_child(router)
	Draggable.connect_all_in(_level, router)
	_touch = FakeTouchScreen.new(_screen)


func test_the_hud_is_hidden_before_any_aim() -> void:
	assert_bool(_hud.visible).is_false()


func test_a_press_alone_shows_nothing() -> void:
	_touch.press(FINGER, _on_screen(_level.ball.global_position))

	assert_bool(_hud.visible).is_false()


func test_a_move_too_short_to_be_a_pull_shows_and_plays_nothing() -> void:
	_hud.config.show_distance = 0.02

	_pull_back(Vector3.RIGHT * 0.01)

	assert_bool(_hud.visible).is_false()
	assert_bool(_sound(^"ShowSound").playing).is_false()


func test_the_first_move_shows_the_hud_at_the_balls_centre() -> void:
	_pull_back(Vector3.RIGHT * 0.03)

	assert_bool(_hud.visible).is_true()
	assert_float(_read(_part(^"CancelCircle"), &"opacity")).is_equal(1.0)
	assert_vector(_hud.global_position).is_equal_approx(
		_level.ball.global_position + Vector3.UP * _hud.config.height_offset, _within()
	)


func test_the_circle_marks_the_cancel_distance() -> void:
	_pull_back(Vector3.RIGHT * 0.03)

	assert_float(_read(_part(^"CancelCircle"), &"radius")).is_equal(
		_controller.config.cancel_distance
	)


func test_the_hud_turns_solid_past_the_cancel_circle() -> void:
	_pull_back(Vector3.RIGHT * 0.03)
	var inside: float = _read(_part(^"CancelCircle"), &"armed")

	_touch.drag(FINGER, _on_screen(_level.ball.global_position + Vector3.RIGHT * 0.3))

	assert_float(inside).is_equal(0.0)
	assert_float(_read(_part(^"CancelCircle"), &"armed")).is_equal(1.0)
	assert_float(_read(_part(^"DirectionArrow"), &"arrow_length")).is_greater(0.0)
	assert_float(_read(_part(^"PowerArc"), &"sweep")).is_greater(0.0)


func test_the_shadow_lies_below_the_hud_along_the_sun() -> void:
	_hud.sun.global_rotation_degrees = Vector3(-45.0, 0.0, 0.0)
	_hud.config.shadow_drop = 0.02

	_pull_back(Vector3.RIGHT * 0.03)

	var shadows: Node3D = _hud.get_node(^"Shadows")
	assert_vector(shadows.position).is_equal_approx(Vector3(0.0, -0.02, -0.02), _within())
	assert_vector((shadows.get_node(^"DragDot") as Node3D).position).is_equal_approx(
		_part(^"DragDot").position, _within()
	)


func test_the_first_move_plays_the_show_sound_only() -> void:
	_pull_back(Vector3.RIGHT * 0.03)

	assert_bool(_sound(^"ShowSound").playing).is_true()
	assert_bool(_sound(^"ArmSound").playing).is_false()
	assert_bool(_sound(^"DisarmSound").playing).is_false()


func test_crossing_the_cancel_circle_plays_a_sound_each_way() -> void:
	_pull_back(Vector3.RIGHT * 0.03)

	_touch.drag(FINGER, _on_screen(_level.ball.global_position + Vector3.RIGHT * 0.3))
	var played_on_the_way_out: bool = _sound(^"ArmSound").playing
	var played_too_early: bool = _sound(^"DisarmSound").playing
	_touch.drag(FINGER, _on_screen(_level.ball.global_position + Vector3.RIGHT * 0.03))

	assert_bool(played_on_the_way_out).is_true()
	assert_bool(played_too_early).is_false()
	assert_bool(_sound(^"DisarmSound").playing).is_true()


func test_the_sounds_take_the_configs_volume() -> void:
	_hud.config.set_value(&"sound_volume_db", -20.0)

	assert_float(_sound(^"ArmSound").volume_db).is_equal(-20.0)


func test_the_hud_hides_when_the_shot_is_cancelled() -> void:
	_pull_back(Vector3.RIGHT * 0.03)

	_touch.release(FINGER)

	assert_bool(_hud.visible).is_false()


func test_the_huds_shapes_hide_where_the_shot_was_taken() -> void:
	var taken_at: Vector3 = _level.ball.global_position
	_pull_back(Vector3.RIGHT * 0.3)

	_touch.release(FINGER)

	assert_bool(_level.ball.is_at_rest).is_false()
	assert_float(_read(_part(^"CancelCircle"), &"opacity")).is_equal(0.0)
	assert_float(_read(_part(^"DragDot"), &"opacity")).is_equal(0.0)
	assert_vector(_hud.global_position).is_equal_approx(
		taken_at + Vector3.UP * _hud.config.height_offset, _within()
	)


func test_a_new_aim_starts_faint_after_an_armed_one() -> void:
	_pull_back(Vector3.RIGHT * 0.3)
	_touch.drag(FINGER, _on_screen(_level.ball.global_position + Vector3.RIGHT * 0.3))
	_level.reset()
	_touch.release(FINGER)

	_pull_back(Vector3.RIGHT * 0.03)

	assert_bool(_hud.visible).is_true()
	assert_float(_read(_part(^"CancelCircle"), &"armed")).is_equal(0.0)
	assert_float(_read(_part(^"DirectionArrow"), &"arrow_length")).is_equal(0.0)


func test_a_changed_config_value_shows_at_once() -> void:
	_pull_back(Vector3.RIGHT * 0.03)

	_hud.config.set_value(&"circle_width", 0.02)
	_hud.config.set_value(&"dot_radius", 0.03)

	assert_float(_read(_part(^"CancelCircle"), &"width")).is_equal(0.02)
	assert_float(_part(^"DragDot").scale.x).is_equal_approx(0.06, TOLERANCE)


func test_a_drag_that_starts_far_from_the_ball_shows_the_gauge_where_it_started() -> void:
	_hud.config.gauge_hide_distance = 0.2
	var away: Vector3 = _level.ball.global_position + Vector3(0.3, 0.0, 0.0)

	_touch.press(FINGER, _on_screen(away))
	_touch.drag(FINGER, _on_screen(away + Vector3.RIGHT * 0.03))

	var gauge: ShotHudPart = _part(^"StartGauge")
	assert_float(_read(gauge, &"opacity")).is_equal(1.0)
	assert_vector(gauge.global_position).is_equal_approx(
		away + Vector3.UP * _hud.config.height_offset, Vector3(0.01, 0.01, 0.01)
	)


func test_a_drag_that_starts_close_to_the_ball_shows_no_gauge() -> void:
	_hud.config.gauge_hide_distance = 0.2

	_pull_back(Vector3.RIGHT * 0.03)

	assert_bool(_hud.visible).is_true()
	assert_float(_read(_part(^"StartGauge"), &"opacity")).is_equal(0.0)


## Presses on the ball and drags to `pull` metres from its centre, on its horizontal plane.
func _pull_back(pull: Vector3) -> void:
	_touch.press(FINGER, _on_screen(_level.ball.global_position))
	_touch.drag(FINGER, _on_screen(_level.ball.global_position + pull))


func _on_screen(point: Vector3) -> Vector2:
	return ScreenProjection.world_to_screen(_screen.get_camera_3d(), point)


func _sound(path: NodePath) -> AudioStreamPlayer:
	return _hud.get_node(path)


func _part(path: NodePath) -> ShotHudPart:
	var part: ShotHudPart = _hud.get_node(path)
	return part


func _read(part: ShotHudPart, parameter: StringName) -> float:
	var material: ShaderMaterial = part.material_override
	var value: float = material.get_shader_parameter(parameter)
	return value


func _within() -> Vector3:
	return Vector3(TOLERANCE, TOLERANCE, TOLERANCE)
