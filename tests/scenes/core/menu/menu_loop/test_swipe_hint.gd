extends GdUnitTestSuite
## SwipeHint: it opens as far as it is told, back and forth, and its hand swipes, or stands still
## with reduced motion. FRONT-01, PLAT-11.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const HINT: PackedScene = preload("res://scenes/core/menu/menu_loop/swipe_hint/swipe_hint.tscn")
const PHASE: StringName = &"phase"

var _device: PretendDevice
var _hint: SwipeHint
var _line: Control
var _hand_motion: AnimationPlayer


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_hint = auto_free(HINT.instantiate())
	add_child(_hint)
	_line = _hint.get_node(^"Line")
	_hand_motion = _hint.get_node(^"%HandMotion")
	_hand_motion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func test_it_opens_as_far_as_it_is_told() -> void:
	_hint.opening = 0.0
	assert_float(_line.modulate.a).is_equal_approx(0.0, 0.001)

	_hint.opening = 1.0
	assert_float(_line.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(_line.scale.x).is_equal_approx(1.0, 0.001)

	_hint.opening = 0.0
	assert_float(_line.modulate.a).is_equal_approx(0.0, 0.001)


func test_the_hand_swipes_from_the_start() -> void:
	_hint.swipe()
	_hand_motion.advance(1.0)
	var later: float = _phase()
	_hint.swipe()
	_hand_motion.advance(0.1)

	assert_float(_phase()).is_less(later)


func test_with_reduced_motion_the_hand_stands_still_half_way() -> void:
	_device.is_motion_reduced = true
	_hint.swipe()
	_hand_motion.advance(0.0)
	var first: float = _phase()
	_hand_motion.advance(1.0)

	assert_float(first).is_between(0.5, 0.9)
	assert_float(_phase()).is_equal_approx(first, 0.001)


func test_the_hand_follows_the_device_from_one_swipe_to_the_next() -> void:
	_hint.swipe()
	_hand_motion.advance(1.0)
	_device.is_motion_reduced = true
	_hand_motion.advance(3.0)
	_hand_motion.advance(0.5)
	var still: float = _phase()
	_hand_motion.advance(0.5)
	assert_float(_phase()).is_equal_approx(still, 0.001)

	_device.is_motion_reduced = false
	_hand_motion.advance(3.0)
	_hand_motion.advance(0.5)
	var moving: float = _phase()
	_hand_motion.advance(0.5)
	assert_float(_phase()).is_not_equal(moving)


func _phase() -> float:
	var hand: CanvasItem = _hint.get_node(^"Over/Swipe/Hand")
	return (hand.material as ShaderMaterial).get_shader_parameter(PHASE)
