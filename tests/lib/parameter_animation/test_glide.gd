extends GdUnitTestSuite
## Glide: it goes to its target in the time it is given, or at once without one, and shows every
## value on the way. Sent elsewhere halfway, it goes on from where it is. ARC-01.

const TIME: float = 0.1
## Long enough that it is still on its way a few frames later.
const LONG: float = 60.0

var _node: Node
var _glide: Glide
var _shown: Array[float] = []


func before_test() -> void:
	_shown = []
	_node = auto_free(Node.new())
	add_child(_node)
	_glide = Glide.new(_node, _shown.append)


func test_it_arrives_at_its_target_and_rests_there() -> void:
	_glide.animate_value(1.0, TIME)
	assert_bool(_glide.is_moving()).is_true()

	await _rest()

	assert_float(_glide.value).is_equal(1.0)
	assert_float(_shown.back()).is_equal(1.0)


func test_it_shows_the_values_on_the_way() -> void:
	_glide.animate_value(1.0, LONG)

	await _frames()

	assert_array(_shown).is_not_empty()
	assert_float(_glide.value).is_greater(0.0)
	assert_float(_glide.value).is_less(1.0)
	assert_float(_shown.back()).is_equal(_glide.value)
	assert_float(_glide.target).is_equal(1.0)


func test_without_a_duration_it_is_there_at_once() -> void:
	_glide.animate_value(1.0)

	assert_float(_glide.value).is_equal(1.0)
	assert_array(_shown).is_equal([1.0])
	assert_bool(_glide.is_moving()).is_false()


func test_sent_where_it_is_it_has_arrived() -> void:
	_glide.animate_value(0.0, LONG)

	assert_array(_shown).is_equal([0.0])
	assert_bool(_glide.is_moving()).is_false()


func test_sent_back_halfway_it_goes_on_from_where_it_is() -> void:
	_glide.animate_value(1.0)
	_glide.animate_value(0.0, LONG)
	await _frames()
	var halfway: float = _glide.value
	_shown.clear()

	_glide.animate_value(1.0, LONG)
	await _frames()

	assert_float(_shown.front()).is_greater_equal(halfway)
	assert_float(_glide.value).is_less(1.0)


func test_put_somewhere_halfway_it_stays_there() -> void:
	_glide.animate_value(1.0, LONG)
	await _frames()

	_glide.animate_value(0.5)
	await _frames()

	assert_float(_glide.value).is_equal(0.5)
	assert_bool(_glide.is_moving()).is_false()


func test_it_can_start_from_somewhere_else() -> void:
	_glide.animate_value(1.0)

	_glide.animate_value(1.0, LONG, 0.0)

	assert_float(_glide.value).is_equal(0.0)
	assert_bool(_glide.is_moving()).is_true()


func test_it_moves_along_its_curve() -> void:
	var early := Glide.new(_node, Callable(), Tween.TRANS_CUBIC, Tween.EASE_OUT)
	var late := Glide.new(_node, Callable(), Tween.TRANS_CUBIC, Tween.EASE_IN)

	early.animate_value(1.0, LONG)
	late.animate_value(1.0, LONG)
	await _frames()

	assert_float(early.value).is_greater(late.value)


## Waits until it rests, for a second at most.
func _rest() -> void:
	var until: int = Time.get_ticks_msec() + 1000
	while _glide.is_moving() and Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _frames() -> void:
	for frame: int in 4:
		await get_tree().process_frame
