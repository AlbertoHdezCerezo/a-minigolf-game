extends GdUnitTestSuite
## UiIconButton: a tap on it says pressed, and a finger that slides off, or a tap beside it,
## does not. At rest its icon is in the quiet ink; under a finger or the pointer the icon and
## the border are solid. It turns its icon into another, at once with less motion. ARC-21,
## ARC-11, PLAT-11.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")

const ICON_BUTTON: PackedScene = preload("res://lib/ui/components/ui_icon_button.tscn")
const AT: Vector2 = Vector2(300.0, 60.0)
const ON_THE_BUTTON: Vector2 = Vector2(16.0, 16.0)
const FAR: Vector2 = Vector2(-200.0, 300.0)
## More frames than a turn or a light can take.
const MAX_FRAMES: int = 600

var _button: UiIconButton
var _root: UiRoot
var _scheme: UiColourSchemeConfig
var _first: Texture2D
var _second: Texture2D
var _presses: Array[bool] = []
var _screen: FakeTouchScreen


func before_test() -> void:
	_root = _make_root(false)
	_scheme = _root.ui_theme.on_dark
	_presses = []
	_first = PlaceholderTexture2D.new()
	_second = PlaceholderTexture2D.new()
	_button = _make_button(_root)
	_screen = FakeTouchScreen.new(get_viewport())
	# The container gives the button its size on the next frame.
	await get_tree().process_frame


func test_a_tap_on_it_says_pressed() -> void:
	_screen.tap(0, AT + ON_THE_BUTTON)

	assert_int(_presses.size()).is_equal(1)


func test_two_quick_taps_are_two_presses() -> void:
	_screen.tap(0, AT + ON_THE_BUTTON)
	_screen.tap(0, AT + ON_THE_BUTTON)

	assert_int(_presses.size()).is_equal(2)


func test_a_finger_that_slides_off_it_presses_nothing() -> void:
	_screen.press(0, AT + ON_THE_BUTTON)
	_screen.drag(0, AT + FAR)

	_screen.release(0)

	assert_array(_presses).is_empty()


func test_a_tap_beside_it_presses_nothing() -> void:
	_screen.tap(0, AT + FAR)

	assert_array(_presses).is_empty()


func test_it_is_a_fingertip_wide() -> void:
	var input: InputConfig = _button.input_config
	var fingertip: float = input.min_touch_size * get_viewport().get_visible_rect().size.x

	assert_float(_button.size.x).is_less(fingertip)
	_screen.tap(0, AT + ON_THE_BUTTON + Vector2(0.45 * fingertip, 0.0))

	assert_int(_presses.size()).is_equal(1)


func test_at_rest_its_icon_is_in_the_quiet_ink() -> void:
	assert_object(_icon().self_modulate).is_equal(_scheme.ink_quiet)
	assert_object(_border()).is_equal(_scheme.border)


func test_under_a_finger_it_is_filled_and_its_rim_is_solid() -> void:
	_screen.press(0, AT + ON_THE_BUTTON)

	assert_bool(_icon().self_modulate.is_equal_approx(_scheme.ink_inverse)).is_true()
	assert_object(_border()).is_equal(_scheme.ink)


func test_the_finger_lifted_it_rests_again() -> void:
	_screen.press(0, AT + ON_THE_BUTTON)

	_screen.release(0)

	assert_object(_icon().self_modulate).is_equal(_scheme.ink_quiet)


func test_under_the_pointer_its_icon_and_rim_are_solid() -> void:
	_move_pointer_to(AT + ON_THE_BUTTON)

	assert_object(_icon().self_modulate).is_equal(_scheme.ink)
	assert_object(_border()).is_equal(_scheme.ink)


func test_the_pointer_gone_it_rests_again() -> void:
	_move_pointer_to(AT + ON_THE_BUTTON)

	_move_pointer_to(AT + FAR)

	assert_object(_border()).is_equal(_scheme.border)


func test_new_colours_show_at_once() -> void:
	_root.background = Color.WHITE

	assert_object(_icon().self_modulate).is_equal(_root.ui_theme.on_light.ink_quiet)


func test_it_shows_the_icon_it_is_given() -> void:
	assert_object(_icon().texture).is_same(_first)


func test_an_icon_given_later_is_put_there_at_once() -> void:
	_button.icon = _second

	assert_object(_icon().texture).is_same(_second)


func test_with_less_motion_another_icon_takes_its_place_at_once() -> void:
	_button.show_icon(_second)

	assert_object(_icon().texture).is_same(_second)
	assert_float(_icon().modulate.a).is_equal(1.0)


func test_with_time_one_icon_turns_into_the_other() -> void:
	var button: UiIconButton = _make_button(_make_root(true))
	var icon: TextureRect = button.get_node("%Icon")

	button.show_icon(_second)

	assert_object(icon.texture).is_same(_first)
	assert_float(icon.modulate.a).is_equal(1.0)
	for _frame: int in MAX_FRAMES:
		if icon.texture == _second:
			break
		await get_tree().process_frame
	assert_object(icon.texture).is_same(_second)
	assert_float(icon.modulate.a).is_equal(1.0)
	assert_float(icon.rotation).is_equal(0.0)


func test_asked_back_on_its_way_it_turns_back() -> void:
	var button: UiIconButton = _make_button(_make_root(true))
	var icon: TextureRect = button.get_node("%Icon")
	button.show_icon(_second)
	await get_tree().process_frame
	await get_tree().process_frame

	button.show_icon(_first)

	# The first icon is back once it stands upright and solid again.
	for _frame: int in MAX_FRAMES:
		if icon.rotation == 0.0 and icon.modulate.a == 1.0:
			break
		await get_tree().process_frame
	assert_object(icon.texture).is_same(_first)
	assert_float(icon.rotation).is_equal(0.0)
	assert_float(icon.modulate.a).is_equal(1.0)


func test_without_animation_it_changes_at_once_even_with_time() -> void:
	var button: UiIconButton = _make_button(_make_root(true))

	button.show_icon(_second, false)

	assert_object((button.get_node("%Icon") as TextureRect).texture).is_same(_second)


func _make_root(is_moving: bool) -> UiRoot:
	var root: UiRoot = auto_free(UiRootFixture.make(is_moving))
	add_child(root)
	return root


func _make_button(root: UiRoot) -> UiIconButton:
	var button: UiIconButton = ICON_BUTTON.instantiate()
	button.icon = _first
	button.input_config = InputConfig.new()
	button.material = UiRootFixture.glass()
	button.position = AT
	root.add_child(button)
	var router: DragInputRouter = auto_free(DragInputRouter.new())
	router.config = button.input_config
	add_child(router)
	Draggable.connect_all_in(button, router)
	if root == _root:
		button.pressed.connect(func() -> void: _presses.append(true))
	return button


func _icon() -> TextureRect:
	return _button.get_node("%Icon")


func _border() -> Color:
	return (_button.material as ShaderMaterial).get_shader_parameter(&"rim_color")


func _move_pointer_to(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
