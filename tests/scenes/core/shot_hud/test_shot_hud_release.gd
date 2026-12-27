extends GdUnitTestSuite
## ShotHud in the level when a shot is released, driven by a finger on a pretend touch screen
## with the dive's time moved on by hand: the dot dives to the ball and stays solid while the
## other shapes fade, it hides when the ball is shot, the hit pop plays on the shot only, and
## the HUD is put away when the pop is over or the shot is dropped. Fade times are zero, so
## every change lands at once. SHOT-08, ART-04, ARC-13.

const RouterFixture := preload("res://tests/lib/drag_input/test_drag_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
const PHONE: Vector2i = Vector2i(402, 874)
const TOLERANCE: float = 0.0001
const FINGER: int = 0
const DIVE_TIME: float = 0.1
const PULL: float = 0.2

var _level: Level
var _hud: ShotHud
var _controller: ShotController
var _touch: FakeTouchScreen
var _screen: SubViewport
var _router: RouterFixture


func before_test() -> void:
	_screen = auto_free(SubViewport.new())
	_screen.size = PHONE
	add_child(_screen)
	_level = auto_free(LEVEL_SCENE.instantiate())
	_controller = _level.get_node(^"ShotController")
	_controller.config = ShotConfig.new()
	_controller.config.dive_time = DIVE_TIME
	_hud = _level.get_node(^"ShotHud")
	_hud.config = ShotHudConfig.new()
	_hud.config.fade_in_time = 0.0
	_hud.config.fade_out_time = 0.0
	_hud.config.arm_blend_time = 0.0
	_hud.config.arrow_pop_time = 0.0
	_hud.config.wave_time = 0.0
	_screen.add_child(_level)
	_level.open_file("res://resources/core/levels/tower_stair.json")
	_router = auto_free(RouterFixture.new())
	_router.config = InputConfig.new()
	_screen.add_child(_router)
	Draggable.connect_all_in(_level, _router)
	_touch = FakeTouchScreen.new(_screen)


func test_a_released_shot_keeps_the_dot_solid_while_the_other_shapes_fade() -> void:
	_pull_back(Vector3.RIGHT * PULL)

	_touch.release(FINGER)

	assert_bool(_hud.visible).is_true()
	assert_float(_read(_part(^"DragDot"), &"opacity")).is_equal(1.0)
	assert_float(_read(_part(^"DragLine"), &"opacity")).is_equal(1.0)
	assert_float(_read(_part(^"CancelCircle"), &"opacity")).is_equal(0.0)
	assert_float(_read(_part(^"DirectionArrow"), &"opacity")).is_equal(0.0)
	assert_float(_part(^"DragDot").position.x).is_equal_approx(PULL, 0.01)


func test_the_dot_dives_towards_the_ball_slowly_then_fast() -> void:
	_pull_back(Vector3.RIGHT * PULL)
	_touch.release(FINGER)
	var released_at: float = _part(^"DragDot").position.x

	_hud._process(DIVE_TIME * 0.5)

	# Half the time is a quarter of the way.
	assert_float(_part(^"DragDot").position.x).is_equal_approx(released_at * 0.75, TOLERANCE)

	_hud._process(DIVE_TIME * 0.5)

	assert_float(_part(^"DragDot").position.x).is_equal_approx(0.0, TOLERANCE)


func test_the_dot_and_its_line_hide_when_the_ball_is_shot() -> void:
	_pull_back(Vector3.RIGHT * PULL)
	_touch.release(FINGER)

	_controller._physics_process(DIVE_TIME)

	assert_bool(_level.ball.is_at_rest).is_false()
	assert_float(_read(_part(^"DragDot"), &"opacity")).is_equal(0.0)
	assert_float(_read(_part(^"DragLine"), &"opacity")).is_equal(0.0)


func test_the_hit_pop_plays_when_the_ball_is_shot_not_on_the_release() -> void:
	_pull_back(Vector3.RIGHT * PULL)

	_touch.release(FINGER)

	assert_bool(_pop().is_playing()).is_false()

	_controller._physics_process(DIVE_TIME)

	assert_bool(_pop().is_playing()).is_true()
	assert_bool(_hud.visible).is_true()


func test_the_hud_is_put_away_when_the_hit_pop_is_over() -> void:
	_pull_back(Vector3.RIGHT * PULL)
	_touch.release(FINGER)
	_controller._physics_process(DIVE_TIME)

	_pop()._process(_hud.config.get_pop_lifetime())

	assert_bool(_pop().is_playing()).is_false()
	assert_bool(_hud.visible).is_false()


func test_a_cancelled_shot_has_no_dive_and_no_pop() -> void:
	_pull_back(Vector3.RIGHT * 0.03)

	_touch.release(FINGER)

	assert_bool(_hud.is_processing()).is_false()
	assert_bool(_pop().is_playing()).is_false()
	assert_bool(_hud.visible).is_false()


func test_a_reset_during_the_dive_hides_the_hud_without_a_pop() -> void:
	_pull_back(Vector3.RIGHT * PULL)
	_touch.release(FINGER)

	_level.reset()
	_controller._physics_process(DIVE_TIME)

	assert_bool(_hud.visible).is_false()
	assert_bool(_hud.is_processing()).is_false()
	assert_bool(_pop().is_playing()).is_false()


func test_a_new_aim_after_a_shot_shows_the_dot_again() -> void:
	_pull_back(Vector3.RIGHT * PULL)
	_touch.release(FINGER)
	_controller._physics_process(DIVE_TIME)
	_level.reset()
	_router.time += 1.0  # not a double press: that would turn the view

	_pull_back(Vector3.RIGHT * PULL)

	assert_float(_read(_part(^"DragDot"), &"opacity")).is_equal(1.0)
	assert_float(_part(^"DragDot").position.x).is_equal_approx(PULL, 0.01)
	assert_bool(_pop().is_playing()).is_false()


func test_a_shot_whose_aim_was_never_drawn_pops_on_its_ball() -> void:
	_hud.config.show_distance = 1.0
	var taken_at: Vector3 = _level.ball.global_position
	_hud.global_position = Vector3.ONE
	_pull_back(Vector3.RIGHT * PULL)
	_touch.release(FINGER)

	_controller._physics_process(DIVE_TIME)

	assert_bool(_pop().is_playing()).is_true()
	assert_vector(_pop().global_position).is_equal_approx(
		taken_at + Vector3.UP * _hud.config.height_offset, Vector3.ONE * TOLERANCE
	)


## Presses on the ball and drags to `pull` metres from its centre, on its horizontal plane.
func _pull_back(pull: Vector3) -> void:
	_touch.press(FINGER, _on_screen(_level.ball.global_position))
	_touch.drag(FINGER, _on_screen(_level.ball.global_position + pull))


func _on_screen(point: Vector3) -> Vector2:
	return ScreenProjection.world_to_screen(_screen.get_camera_3d(), point)


func _pop() -> ShotHudHitPop:
	var pop: ShotHudHitPop = _hud.get_node(^"HitPop")
	return pop


func _part(path: NodePath) -> ShotHudPart:
	var part: ShotHudPart = _hud.get_node(path)
	return part


func _read(part: ShotHudPart, parameter: StringName) -> float:
	var material: ShaderMaterial = part.material_override
	var value: float = material.get_shader_parameter(parameter)
	return value
