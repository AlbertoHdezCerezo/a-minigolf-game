extends GdUnitTestSuite
## The help button, in the real level loop: with the focus, a tap on it opens the gesture
## guide and aims no shot; without the focus it opens nothing; with the guide open, a
## pull-back still aims, beside the card and on it. HUD-03, SHOT-01, ARC-11, ARC-17.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/play/level_game_loop/level_game_loop.tscn"
)
## Where a pull-back starts and how far it goes: far from the button.
const PULL_FROM: Vector2 = Vector2(200.0, 400.0)
const PULL: Vector2 = Vector2(0.0, 200.0)

var _loop: LevelGameLoop
var _card: Control
var _on_the_button: Vector2
var _aims: Array[bool] = []
var _screen: FakeTouchScreen


func before_test() -> void:
	_loop = auto_free(LEVEL_GAME_LOOP.instantiate())
	add_child(_loop)
	var hud: LevelGameHud = _loop.get_node("%LevelGameHud")
	var guide: GestureGuide = hud.get_node("%GestureGuide")
	# The card comes and goes at once.
	hud.settings.reduces_motion = true
	_card = guide.get_node("%Card")
	_on_the_button = (guide.get_node("%Help") as Control).get_global_rect().get_center()
	var hole: Hole = _loop.get_node("%Hole")
	var shot: ShotController = hole.find_children("*", "ShotController", true, false)[0]
	_aims = []
	shot.aim_started.connect(func(_aim: AimData) -> void: _aims.append(true))
	_screen = FakeTouchScreen.new(get_viewport())
	# The focus, as the GameLoop gives it to the loop being played.
	_loop.controller.enabled = true
	_loop.start()
	await get_tree().physics_frame


func test_a_tap_on_the_button_opens_the_guide_and_aims_no_shot() -> void:
	_screen.tap(0, _on_the_button)

	assert_bool(_card.visible).is_true()
	assert_array(_aims).is_empty()


func test_a_pull_back_that_starts_on_the_button_aims_no_shot() -> void:
	_screen.press(0, _on_the_button)
	_screen.drag(0, _on_the_button + PULL)
	_screen.release(0)

	assert_array(_aims).is_empty()


func test_without_the_focus_a_tap_on_the_button_opens_nothing() -> void:
	_loop.controller.enabled = false

	_screen.tap(0, _on_the_button)

	assert_bool(_card.visible).is_false()


func test_given_the_focus_again_a_tap_on_the_button_opens_the_guide() -> void:
	_loop.controller.enabled = false
	_loop.controller.enabled = true

	_screen.tap(0, _on_the_button)

	assert_bool(_card.visible).is_true()


func test_a_press_on_the_button_is_called_off_when_the_focus_goes() -> void:
	_screen.press(0, _on_the_button)

	_loop.controller.enabled = false
	_screen.release(0)

	assert_bool(_card.visible).is_false()


func test_with_the_guide_open_a_pull_back_still_aims() -> void:
	_screen.tap(0, _on_the_button)

	_screen.press(0, PULL_FROM)
	_screen.drag(0, PULL_FROM + PULL)

	assert_bool(_card.visible).is_true()
	assert_int(_aims.size()).is_equal(1)


func test_with_the_guide_open_a_pull_back_on_the_card_aims_too() -> void:
	_screen.tap(0, _on_the_button)
	# The card's containers give it its size on the next frame.
	await get_tree().process_frame
	var on_the_card: Vector2 = _card.get_global_rect().get_center()

	_screen.press(0, on_the_card)
	_screen.drag(0, on_the_card + PULL)

	assert_int(_aims.size()).is_equal(1)


func test_an_open_guide_closes_when_the_level_loses_the_focus() -> void:
	_screen.tap(0, _on_the_button)

	_loop.controller.enabled = false

	assert_bool(_card.visible).is_false()
