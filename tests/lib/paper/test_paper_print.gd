extends GdUnitTestSuite
## PaperPrint: it is drawn as fine as the screen shows it, and again when the language
## changes, so what is printed is always in the language of the game. Out of sight or under a
## closed cover it has no picture, and what changes meanwhile waits until it can be seen again.
## FRONT-06, ARC-31, PLAT-07.

const DESIGN := Vector2i(120, 50)

var _print: PaperPrint


func before_test() -> void:
	_print = auto_free(PaperPrint.new())
	_print.design_size = DESIGN


func after_test() -> void:
	get_tree().root.content_scale_factor = 1.0


func test_it_has_at_least_the_pixels_the_screen_shows_it_with() -> void:
	add_child(_print)

	var window: Window = get_tree().root
	var sharpness: float = window.size.y / window.get_visible_rect().size.y
	assert_int(_print.size.x).is_greater_equal(ceili(DESIGN.x * sharpness))
	assert_int(_print.size.y).is_greater_equal(ceili(DESIGN.y * sharpness))


func test_it_is_drawn_again_when_the_language_changes() -> void:
	add_child(_print)
	_print.render_target_update_mode = SubViewport.UPDATE_DISABLED

	_print.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)

	assert_int(_print.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)


func test_out_of_sight_it_has_no_picture_and_waits_to_be_drawn() -> void:
	add_child(_print)
	_print.is_away = true
	_assert_it_waits()

	_print.refresh()
	_assert_it_waits()
	_print.propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
	_assert_it_waits()
	get_tree().root.size_changed.emit()
	_assert_it_waits()


func test_back_in_sight_it_is_as_fine_as_the_window_then_shows_it() -> void:
	add_child(_print)
	var size_before: Vector2 = _print.size
	var letters_before: float = _print.get_oversampling()
	_print.is_away = true
	get_tree().root.content_scale_factor = 2.0
	_assert_it_waits()

	_print.is_away = false

	assert_vector(Vector2(_print.size)).is_equal_approx(size_before * 2.0, Vector2.ONE * 2.0)
	assert_float(_print.get_oversampling()).is_equal_approx(letters_before * 2.0, 0.1)
	assert_int(_print.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)


func test_its_letters_stay_as_fine_while_it_is_out_of_sight() -> void:
	add_child(_print)
	var in_sight: float = _print.get_oversampling()

	_print.is_away = true
	assert_float(_print.get_oversampling()).is_equal_approx(in_sight, 0.001)

	_print.is_away = false
	assert_float(_print.get_oversampling()).is_equal_approx(in_sight, 0.001)


func test_it_waits_until_neither_a_cover_nor_its_stage_hides_it() -> void:
	add_child(_print)
	_print.is_covered = true
	_assert_it_waits()
	_print.is_away = true
	_print.is_covered = false
	_assert_it_waits()

	_print.is_away = false

	assert_int(_print.render_target_update_mode).is_equal(SubViewport.UPDATE_ONCE)


func _assert_it_waits() -> void:
	assert_vector(_print.size).is_equal(PaperStage.SMALLEST)
	assert_int(_print.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
