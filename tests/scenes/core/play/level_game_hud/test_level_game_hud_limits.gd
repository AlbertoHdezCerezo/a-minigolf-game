extends GdUnitTestSuite
## LevelGameHud in a level with limits: the pill shows each of them, with the icon of its kind,
## and nothing else; close to one its colour eases to the accent, and back; numbers of a time that
## runs out pulse, unless there is less motion. A kind of limit it never heard of shows too.
## Without limits it shows the shots and the time. RULE-07, HUD-01, PLAT-11, ARC-26.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const HUD: PackedScene = preload("res://scenes/core/play/level_game_hud/level_game_hud.tscn")
const DARK_SKY: Color = Color("#3A3647")
const HALF_SECOND: float = 0.5
const TOLERANCE: float = 0.001

var _device: PretendDevice
var _hud: LevelGameHud
var _state: LevelGameState


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_state = LevelGameState.new()
	_hud = auto_free(HUD.instantiate())
	_hud.config = LevelGameHudConfig.new()
	add_child(_hud)
	_hud.use_ink_for(DARK_SKY)


func test_without_limits_the_pill_shows_the_shots_and_the_time() -> void:
	_hud.show_limits([ShotLimit.new(5)], _state)
	_hud.show_limits([], _state)

	assert_array(_readouts()).is_empty()
	assert_bool(_is_shown(^"%Shots")).is_true()
	assert_bool(_is_shown(^"%Time")).is_true()


func test_a_level_with_one_limit_shows_only_that_one() -> void:
	_hud.show_limits([ShotLimit.new(5)], _state)

	assert_array(_texts()).is_equal(["0/5"])
	assert_bool(_is_shown(^"%Shots")).is_false()
	assert_bool(_is_shown(^"%Time")).is_false()


func test_both_limits_show_side_by_side_as_they_stand() -> void:
	_state.resume(2, 5.0)
	_hud.show_limits([ShotLimit.new(5), TimeLimit.new(20.0)], _state)

	assert_array(_texts()).is_equal(["2/5", "0:15"])

	_state.ball_shot()
	_state.tick(1.0)
	_hud.update_limits(_state)

	assert_array(_texts()).is_equal(["3/5", "0:14"])


func test_the_pill_keeps_its_width_as_the_shots_reach_two_digits() -> void:
	_state.resume(9, 0.0)
	_hud.show_limits([ShotLimit.new(12)], _state)
	var pill: Control = _hud.get_node(^"%Pill")
	var width: float = pill.get_combined_minimum_size().x
	_state.ball_shot()
	_hud.update_limits(_state)

	assert_float(pill.get_combined_minimum_size().x).is_equal_approx(width, TOLERANCE)


func test_a_new_kind_of_limit_shows_with_its_own_icon_and_text() -> void:
	var limit := _Bounces.new()
	_hud.show_limits([limit], _state)

	assert_array(_texts()).is_equal(["7"])
	assert_object(_icon(_readouts()[0]).texture).is_same(limit.icon())


func test_the_colour_eases_to_the_accent_on_the_last_shot_and_back() -> void:
	var limit := ShotLimit.new(2)
	_hud.config.limit_warm_time = 0.2
	_hud.config.limit_cool_time = 0.2
	_hud.show_limits([limit], _state)
	_state.ball_shot()
	_hud.update_limits(_state)

	assert_object(_color()).is_equal(_hud.config.light_ink)
	await await_millis(100)
	(
		assert_bool(_color() == _hud.config.light_ink or _color() == _hud.config.light_accent)
		. is_false()
	)
	await await_millis(200)
	assert_bool(_color().is_equal_approx(_hud.config.light_accent)).is_true()

	_state.reset()
	_hud.update_limits(_state)
	await await_millis(300)

	assert_bool(_color().is_equal_approx(_hud.config.light_ink)).is_true()


func test_a_time_that_runs_out_swells_as_one_wave_through_its_digits() -> void:
	_hud.config.pulse_time = 2.0
	_state.resume(1, 15.0)
	_hud.show_limits([TimeLimit.new(20.0)], _state)
	var readout: LimitReadout = _readouts()[0]
	readout._process(HALF_SECOND)
	var sizes: Array[float] = _digit_sizes(readout)

	assert_float(sizes[0]).is_greater(sizes[-1])
	assert_float(sizes[0]).is_between(1.0, 1.0 + _hud.config.pulse_size)


func test_a_time_that_gets_close_while_it_is_played_starts_to_swell() -> void:
	var limit := TimeLimit.new(20.0)
	_hud.config.limit_warm_time = 0.1
	_hud.config.pulse_time = 0.4
	_state.resume(1, 11.0)
	_hud.show_limits([limit], _state)
	_state.ball_shot()
	_state.tick(2.0)
	_hud.update_limits(_state)
	var largest: float = 1.0
	for frame: int in 40:
		await await_millis(15)
		largest = maxf(largest, _digit_sizes(_readouts()[0])[0])

	assert_float(largest).is_greater(1.0 + _hud.config.pulse_size / 2.0)


func test_the_shots_and_a_time_that_is_far_never_pulse() -> void:
	_state.resume(4, 1.0)
	_hud.show_limits([ShotLimit.new(5), TimeLimit.new(20.0)], _state)

	assert_bool(_readouts()[0].is_processing()).is_false()
	assert_bool(_readouts()[1].is_processing()).is_false()


func test_with_less_motion_nothing_pulses() -> void:
	_device.is_motion_reduced = true
	_state.resume(1, 15.0)
	_hud.show_limits([TimeLimit.new(20.0)], _state)

	assert_float(_largest_digit_in_a_pulse()).is_equal_approx(1.0, TOLERANCE)
	assert_bool(_color().is_equal_approx(_hud.config.light_accent)).is_true()


func test_a_pulse_stops_and_goes_on_as_the_player_asks_for_less_motion_or_not() -> void:
	_state.resume(1, 15.0)
	_hud.show_limits([TimeLimit.new(20.0)], _state)
	assert_float(_largest_digit_in_a_pulse()).is_greater(1.0 + TOLERANCE)

	_device.is_motion_reduced = true
	assert_float(_largest_digit_in_a_pulse()).is_equal_approx(1.0, TOLERANCE)

	_device.is_motion_reduced = false
	assert_float(_largest_digit_in_a_pulse()).is_greater(1.0 + TOLERANCE)


func test_a_holed_ball_marks_the_first_limit_and_stops_the_pulse() -> void:
	_state.resume(1, 15.0)
	var limit := TimeLimit.new(20.0)
	_hud.show_limits([limit], _state)
	_hud.show_holed(true)

	assert_object(_icon(_readouts()[0]).texture).is_not_same(limit.icon())
	assert_float(_digit_sizes(_readouts()[0])[0]).is_equal_approx(1.0, TOLERANCE)

	_hud.show_holed(false)

	assert_object(_icon(_readouts()[0]).texture).is_same(limit.icon())


func _readouts() -> Array[LimitReadout]:
	var readouts: Array[LimitReadout] = []
	readouts.assign(_hud.get_node(^"%Limits").get_children())
	return readouts


func _texts() -> Array[String]:
	var texts: Array[String] = []
	for readout: LimitReadout in _readouts():
		texts.append((readout.get_node(^"%Text") as RollingText).text)
	return texts


func _icon(readout: LimitReadout) -> TextureRect:
	return readout.get_node(^"%Icon")


func _color() -> Color:
	return (_readouts()[0].get_node(^"%Text") as CanvasItem).modulate


func _digit_sizes(readout: LimitReadout) -> Array[float]:
	var sizes: Array[float] = []
	for cell: Control in readout.get_node(^"%Text").get_children():
		sizes.append(cell.scale.x)
	return sizes


## Takes the first limit through a whole pulse, and returns how large its first digit gets.
func _largest_digit_in_a_pulse() -> float:
	var steps: int = 20
	var largest: float = 0.0
	for step: int in steps:
		_readouts()[0]._process(_hud.config.pulse_time / steps)
		largest = maxf(largest, _digit_sizes(_readouts()[0])[0])
	return largest


func _is_shown(path: NodePath) -> bool:
	return (_hud.get_node(path) as Control).visible


## A kind of limit the game does not have.
class _Bounces:
	extends GameConstraint

	var _icon := PlaceholderTexture2D.new()

	func is_broken(_level_state: LevelGameState) -> bool:
		return false

	func text(_level_state: LevelGameState) -> String:
		return "7"

	func longest_text() -> String:
		return "10"

	func broken_text() -> String:
		return ""

	func is_close(_level_state: LevelGameState) -> bool:
		return false

	func icon() -> Texture2D:
		return _icon
