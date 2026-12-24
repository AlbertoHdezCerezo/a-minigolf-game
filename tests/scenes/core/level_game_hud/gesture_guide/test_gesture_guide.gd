extends GdUnitTestSuite
## GestureGuide: its card is away until a tap on the help button, shows the four gestures
## under the button, sliding in from the right edge of the screen, and goes with the next
## tap, even a quick one; a finger that slides off the button, or a tap beside it, opens
## nothing. Open, its pictures move and the screen is copied around the card's way in too; on
## a device that asks for less motion it comes at once and its pictures stand still. The
## button takes the ink of its background, quiet at rest and solid under the pointer or a
## finger. HUD-03, ART-01, ARC-19.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")

const GESTURE_GUIDE: PackedScene = preload(
	"res://scenes/core/level_game_hud/gesture_guide/gesture_guide.tscn"
)
const TOLERANCE: Vector2 = Vector2.ONE * 0.01
## The top right corner of the help button.
const CORNER: Vector2 = Vector2(386.0, 60.0)
## The middle of the help button, from its corner.
const ON_THE_BUTTON: Vector2 = Vector2(-16.0, 16.0)
const FAR: Vector2 = Vector2(-200.0, 300.0)
const LIGHT_SKY: Color = Color("#BFE3DC")
## A reveal short enough to wait for, and more frames than it can take.
const REVEAL_TIME: float = 0.1
const MAX_FRAMES: int = 600

var _guide: GestureGuide
var _config: LevelGameHudConfig
var _card: Control
var _screen: FakeTouchScreen


func before_test() -> void:
	_config = LevelGameHudConfig.new()
	# The card comes and goes at once, unless a test gives it time.
	_config.guide_reveal_time = 0.0
	_guide = auto_free(GESTURE_GUIDE.instantiate())
	_guide.config = _config
	_guide.position = CORNER
	add_child(_guide)
	var router: DragInputRouter = auto_free(DragInputRouter.new())
	router.config = InputConfig.new()
	add_child(router)
	Draggable.connect_all_in(_guide, router)
	_card = _guide.get_node("%Card")
	_screen = FakeTouchScreen.new(get_viewport())
	# The card's containers give it its size on the next frame.
	await get_tree().process_frame


func test_the_card_is_away_until_asked_for() -> void:
	assert_bool(_card.visible).is_false()


func test_a_tap_on_the_button_opens_the_card() -> void:
	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_card.visible).is_true()


func test_the_next_tap_closes_it_even_a_quick_one() -> void:
	_screen.tap(0, CORNER + ON_THE_BUTTON)

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_card.visible).is_false()


func test_a_finger_that_slides_off_the_button_opens_nothing() -> void:
	_screen.press(0, CORNER + ON_THE_BUTTON)
	_screen.drag(0, CORNER + FAR)

	_screen.release(0)

	assert_bool(_card.visible).is_false()


func test_a_tap_beside_the_button_opens_nothing() -> void:
	_screen.tap(0, CORNER + FAR)

	assert_bool(_card.visible).is_false()


func test_the_card_shows_the_four_gestures() -> void:
	var lines: Array[String] = []
	for row: Node in _guide.get_node("%Rows").get_children():
		lines.append((row.get_node("%Text") as Label).text)

	(
		assert_array(lines)
		. is_equal(
			[
				"Pull back to aim",
				"Let go to shoot",
				"Double-tap and drag to turn",
				"Pinch to zoom",
			]
		)
	)


func test_the_card_is_under_the_button_their_right_edges_together() -> void:
	var button: Control = _guide.get_node("%Button")

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	var card: Rect2 = Rect2(_card.position, _card.size)
	assert_bool(card.size.x > button.size.x).is_true()
	assert_vector(Vector2(card.end.x, card.position.y)).is_equal_approx(
		Vector2(button.position.x + button.size.x, button.size.y + _config.guide_gap), TOLERANCE
	)


func test_open_its_pictures_move() -> void:
	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_guide.is_processing()).is_true()


func test_closed_its_pictures_stop() -> void:
	_screen.tap(0, CORNER + ON_THE_BUTTON)

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_guide.is_processing()).is_false()


func test_with_time_the_card_slides_in_from_the_right_edge_of_the_screen() -> void:
	_config.guide_reveal_time = REVEAL_TIME
	var screen_edge: float = get_viewport().get_visible_rect().size.x

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_card.visible).is_false()
	await get_tree().process_frame
	await get_tree().process_frame
	var on_its_way: float = _card.get_global_rect().position.x
	assert_bool(_card.visible).is_true()
	assert_float(on_its_way).is_between(CORNER.x - _card.size.x, screen_edge)
	for _frame: int in MAX_FRAMES:
		if is_equal_approx(_card.get_global_rect().end.x, CORNER.x):
			break
		await get_tree().process_frame
	assert_float(_card.get_global_rect().end.x).is_equal_approx(CORNER.x, TOLERANCE.x)
	assert_float(_card.get_global_rect().position.x).is_less(on_its_way)


func test_with_less_motion_the_card_comes_at_once_and_its_pictures_stand_still() -> void:
	_config.guide_reveal_time = REVEAL_TIME
	_guide.reduces_motion = true

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_card.visible).is_true()
	assert_float(_card.get_global_rect().end.x).is_equal_approx(CORNER.x, TOLERANCE.x)
	assert_bool(_guide.is_processing()).is_false()


func test_closed_the_screen_is_copied_around_the_button_only() -> void:
	var button_glass: Control = _guide.get_node("%ButtonGlass")

	_assert_copies(button_glass.get_global_rect())


func test_open_the_screen_is_copied_around_the_cards_way_in_too() -> void:
	var button_glass: Control = _guide.get_node("%ButtonGlass")
	var screen_edge: float = get_viewport().get_visible_rect().size.x

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	var way_in: Rect2 = _card.get_global_rect()
	way_in.end.x = screen_edge
	_assert_copies(button_glass.get_global_rect().merge(way_in))


func test_at_rest_the_button_writes_in_the_quiet_ink_of_its_background() -> void:
	var help: TextureRect = _guide.get_node("%Help")

	_guide.use_ink_for(LIGHT_SKY)

	assert_object(help.self_modulate).is_equal(
		Color(_config.dark_ink, _config.guide_button_opacity)
	)
	assert_object(_rim()).is_equal(Color(_config.dark_ink, _config.rim_opacity))


func test_under_a_finger_the_mark_and_the_rim_are_solid() -> void:
	var help: TextureRect = _guide.get_node("%Help")
	_config.guide_light_time = 0.0

	_screen.press(0, CORNER + ON_THE_BUTTON)

	assert_object(help.self_modulate).is_equal(_config.light_ink)
	assert_object(_rim()).is_equal(_config.light_ink)


func test_the_finger_lifted_the_button_rests_again() -> void:
	var help: TextureRect = _guide.get_node("%Help")
	_config.guide_light_time = 0.0
	_screen.press(0, CORNER + ON_THE_BUTTON)

	_screen.release(0)

	assert_object(help.self_modulate).is_equal(
		Color(_config.light_ink, _config.guide_button_opacity)
	)


func test_under_the_pointer_the_mark_and_the_rim_are_solid() -> void:
	var help: TextureRect = _guide.get_node("%Help")
	_config.guide_light_time = 0.0

	_move_pointer_to(CORNER + ON_THE_BUTTON)

	assert_object(help.self_modulate).is_equal(_config.light_ink)
	assert_object(_rim()).is_equal(_config.light_ink)


func test_the_pointer_gone_the_button_rests_again() -> void:
	_config.guide_light_time = 0.0
	_move_pointer_to(CORNER + ON_THE_BUTTON)

	_move_pointer_to(CORNER + FAR)

	assert_object(_rim()).is_equal(Color(_config.light_ink, _config.rim_opacity))


func test_with_time_the_button_lights_up_little_by_little() -> void:
	var help: TextureRect = _guide.get_node("%Help")
	_config.guide_light_time = REVEAL_TIME

	_screen.press(0, CORNER + ON_THE_BUTTON)

	assert_float(help.self_modulate.a).is_equal(_config.guide_button_opacity)
	for _frame: int in MAX_FRAMES:
		if is_equal_approx(help.self_modulate.a, 1.0):
			break
		await get_tree().process_frame
	assert_float(help.self_modulate.a).is_equal_approx(1.0, TOLERANCE.x)


func _rim() -> Color:
	var glass: ColorRect = _guide.get_node("%ButtonGlass")
	return (glass.material as ShaderMaterial).get_shader_parameter(&"rim_color")


func _move_pointer_to(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)


func _assert_copies(around: Rect2) -> void:
	var behind: BackBufferCopy = _guide.get_node("%Behind")
	var expected: Rect2 = (
		get_viewport().get_final_transform() * around.grow(_config.get_blur_reach())
	)
	assert_vector(behind.rect.position).is_equal_approx(expected.position, TOLERANCE)
	assert_vector(behind.rect.size).is_equal_approx(expected.size, TOLERANCE)
