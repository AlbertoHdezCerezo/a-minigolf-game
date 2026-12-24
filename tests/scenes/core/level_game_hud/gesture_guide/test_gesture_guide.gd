extends GdUnitTestSuite
## GestureGuide: its card is away until a tap on the help button, shows the four gestures
## under the button, sliding in from the right edge of the screen, and goes with the next
## tap, even a quick one; a finger that slides off the button, or a tap beside it, opens
## nothing. Open, the button shows a cross and the pictures move; for a player who asks for
## less motion the card comes at once and its pictures stand still. Its rows are drawn in
## the theme it is given for the card. HUD-03, ART-01, ARC-19, ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")

const GESTURE_GUIDE: PackedScene = preload(
	"res://scenes/core/level_game_hud/gesture_guide/gesture_guide.tscn"
)
const CLOSE_ICON: Texture2D = preload("res://scenes/core/level_game_hud/gesture_guide/close.svg")
const TOLERANCE: Vector2 = Vector2.ONE * 0.01
## The top right corner of the help button.
const CORNER: Vector2 = Vector2(386.0, 60.0)
## The middle of the help button, from its corner.
const ON_THE_BUTTON: Vector2 = Vector2(-16.0, 16.0)
const FAR: Vector2 = Vector2(-200.0, 300.0)
## More frames than the card can take to slide in.
const MAX_FRAMES: int = 600

var _root: UiRoot
var _guide: GestureGuide
var _config: LevelGameHudConfig
var _card: Control
var _screen: FakeTouchScreen


func before_test() -> void:
	# The card comes and goes at once, unless a test gives it time.
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_config = LevelGameHudConfig.new()
	_guide = GESTURE_GUIDE.instantiate()
	_guide.config = _config
	_guide.position = CORNER
	_root.add_child(_guide)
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
	var button: Control = _guide.get_node("%Help")

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	var card: Rect2 = Rect2(_card.position, _card.size)
	assert_bool(card.size.x > button.size.x).is_true()
	assert_vector(Vector2(card.end.x, card.position.y)).is_equal_approx(
		Vector2(button.position.x + button.size.x, button.size.y + _config.guide_gap), TOLERANCE
	)


func test_open_its_pictures_move() -> void:
	_root.settings.reduces_motion = false
	_screen.tap(0, CORNER + ON_THE_BUTTON)
	await _wait_for_the_card()

	assert_bool(_guide.is_processing()).is_true()


func test_closed_its_pictures_stop() -> void:
	_screen.tap(0, CORNER + ON_THE_BUTTON)

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_guide.is_processing()).is_false()


func test_open_the_button_shows_a_cross() -> void:
	_screen.tap(0, CORNER + ON_THE_BUTTON)

	var icon: TextureRect = _guide.get_node("%Help").get_node("%Icon")
	assert_object(icon.texture).is_same(CLOSE_ICON)


func test_with_time_the_card_slides_in_from_the_right_edge_of_the_screen() -> void:
	_root.settings.reduces_motion = false
	var screen_edge: float = get_viewport().get_visible_rect().size.x

	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_card.visible).is_false()
	var on_its_way: float = screen_edge
	for _frame: int in MAX_FRAMES:
		if _card.visible:
			on_its_way = _card.get_global_rect().position.x
			break
		await get_tree().process_frame
	assert_float(on_its_way).is_between(CORNER.x - _card.size.x, screen_edge)
	for _frame: int in MAX_FRAMES:
		if is_equal_approx(_card.get_global_rect().end.x, CORNER.x):
			break
		await get_tree().process_frame
	assert_float(_card.get_global_rect().end.x).is_equal_approx(CORNER.x, TOLERANCE.x)
	assert_float(_card.get_global_rect().position.x).is_less(on_its_way)


func test_with_less_motion_the_card_comes_at_once_and_its_pictures_stand_still() -> void:
	_screen.tap(0, CORNER + ON_THE_BUTTON)

	assert_bool(_card.visible).is_true()
	assert_float(_card.get_global_rect().end.x).is_equal_approx(CORNER.x, TOLERANCE.x)
	assert_bool(_guide.is_processing()).is_false()


func test_asked_for_less_motion_while_open_its_pictures_stop() -> void:
	_root.settings.reduces_motion = false
	_screen.tap(0, CORNER + ON_THE_BUTTON)
	await _wait_for_the_card()

	_root.settings.reduces_motion = true

	assert_bool(_guide.is_processing()).is_false()


func test_its_rows_are_drawn_in_the_theme_given_for_the_card() -> void:
	var on_light: UiColourSchemeConfig = _root.ui_theme.on_light
	var picture: ColorRect = _guide.get_node("%Rows").get_child(0).get_node("%Picture")

	_guide.card_theme = _root.ui_theme.build_theme(_root.settings, on_light)

	assert_object(picture.color).is_equal(on_light.ink)


## Waits until the card shows, on its way in.
func _wait_for_the_card() -> void:
	for _frame: int in MAX_FRAMES:
		if _card.visible:
			break
		await get_tree().process_frame
