extends GdUnitTestSuite
## Audibility: the game is heard until it goes to the background, and again when it is back.
## What a browser says is checked by playing the web build. SND-04.

var _audibility: Audibility
var _changes: Array[bool] = []


func before_test() -> void:
	_changes.clear()
	_audibility = auto_free(Audibility.new())
	_audibility.changed.connect(func(is_audible: bool) -> void: _changes.append(is_audible))
	add_child(_audibility)


func test_the_game_is_heard_from_the_start_outside_a_browser() -> void:
	assert_bool(_audibility.is_audible).is_true()


func test_it_is_not_heard_in_the_background() -> void:
	_audibility.notification(Node.NOTIFICATION_APPLICATION_PAUSED)

	assert_bool(_audibility.is_audible).is_false()
	assert_array(_changes).is_equal([false])


func test_it_is_heard_again_when_it_is_back() -> void:
	_audibility.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_audibility.notification(Node.NOTIFICATION_APPLICATION_RESUMED)

	assert_bool(_audibility.is_audible).is_true()
	assert_array(_changes).is_equal([false, true])


func test_it_says_nothing_when_nothing_changes() -> void:
	_audibility.notification(Node.NOTIFICATION_APPLICATION_RESUMED)

	assert_array(_changes).is_empty()
