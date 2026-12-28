extends GdUnitTestSuite
## PaperPrint: it is drawn as fine as the screen shows it, and again when the language
## changes, so what is printed is always in the language of the game. FRONT-06, PLAT-07.

const DESIGN := Vector2i(120, 50)

var _print: PaperPrint


func before_test() -> void:
	_print = auto_free(PaperPrint.new())
	_print.design_size = DESIGN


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
