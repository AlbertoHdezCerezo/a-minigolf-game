extends GdUnitTestSuite
## MaterialContactSoundTones: the strength and the tone it gives for a contact speed. ARC-09.

var _tones: MaterialContactSoundTones
var _soft: ContactSound = ContactSound.new()
var _hard: ContactSound = ContactSound.new()


func before_test() -> void:
	_tones = MaterialContactSoundTones.new()
	_tones.sounds = [_soft, _hard]
	_tones.min_contact_speed = 1.0
	_tones.full_contact_speed = 3.0


func test_strength_goes_from_nothing_at_the_slowest_speed_to_full_at_the_full_speed() -> void:
	assert_float(_tones.strength_at(0.5)).is_equal(0.0)
	assert_float(_tones.strength_at(1.0)).is_equal(0.0)
	assert_float(_tones.strength_at(2.0)).is_equal_approx(0.5, 0.0001)
	assert_float(_tones.strength_at(9.0)).is_equal(1.0)


func test_equal_slowest_and_full_speeds_give_full_strength() -> void:
	_tones.full_contact_speed = _tones.min_contact_speed

	assert_float(_tones.strength_at(1.0)).is_equal(1.0)


func test_the_tones_share_the_speeds_evenly_from_softest_to_hardest() -> void:
	assert_object(_tones.sound_at(1.2)).is_same(_soft)
	assert_object(_tones.sound_at(1.9)).is_same(_soft)
	assert_object(_tones.sound_at(2.1)).is_same(_hard)
	assert_object(_tones.sound_at(9.0)).is_same(_hard)


func test_a_contact_too_slow_to_sound_is_not_heard_and_gets_the_softest_tone() -> void:
	assert_bool(_tones.is_heard_at(0.5)).is_false()
	assert_bool(_tones.is_heard_at(1.0)).is_true()
	assert_object(_tones.sound_at(0.5)).is_same(_soft)


func test_no_tones_means_no_sound_at_any_speed() -> void:
	_tones.sounds = []

	assert_object(_tones.sound_at(2.0)).is_null()
	assert_bool(_tones.is_heard_at(2.0)).is_false()
