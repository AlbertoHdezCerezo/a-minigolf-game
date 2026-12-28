extends GdUnitTestSuite
## ShotController while the view slides under a still finger, as when the menu gives way to the
## level: the drag still starts where the finger went down on the screen, and pulls as far.
## SHOT-01, FLOW-08, ARC-34.

const RouterFixture := preload("res://tests/lib/drag_input/test_drag_input_router_fixture.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
const PHONE: Vector2i = Vector2i(402, 874)
const START: Vector2 = Vector2(200.0, 400.0)
const PULLED: Vector2 = Vector2(200.0, 450.0)
const PIXEL: float = 0.1

var _screen: SubViewport
var _level: Level
var _touch: FakeTouchScreen
var _pull: Vector3
var _anchor: Vector3
var _changes: int = 0


func before_test() -> void:
	_changes = 0
	_screen = auto_free(SubViewport.new())
	_screen.size = PHONE
	add_child(_screen)
	_level = LEVEL_SCENE.instantiate()
	_screen.add_child(_level)
	_level.open_file("res://resources/core/levels/tower_stair.json")
	var router := RouterFixture.new()
	router.config = InputConfig.new()
	_screen.add_child(router)
	Draggable.connect_all_in(_level, router)
	_touch = FakeTouchScreen.new(_screen)
	var controller: ShotController = _level.get_node(^"%ShotController")
	controller.aim_changed.connect(_on_controller_aim_changed)


func test_the_aim_stays_under_the_finger_as_the_view_slides() -> void:
	_touch.press(0, START)
	_touch.drag(0, PULLED)
	var pull_before: Vector3 = _pull

	_level.show_behind_menu(-50.0, Vector2.ZERO, 0.0, 0.0)

	var on_screen: Vector2 = _screen.get_camera_3d().unproject_position(_anchor)
	assert_vector(on_screen).is_equal_approx(START, Vector2.ONE * PIXEL)
	assert_vector(_pull).is_equal_approx(pull_before, Vector3.ONE * 0.001)


func test_with_no_finger_down_a_view_that_slides_aims_nothing() -> void:
	_level.show_behind_menu(-50.0, Vector2.ZERO, 0.0, 0.0)

	assert_int(_changes).is_equal(0)


func _on_controller_aim_changed(aim: AimData) -> void:
	_changes += 1
	_pull = aim.pull
	_anchor = aim.anchor_position
