extends GdUnitTestSuite
## ContactSound: the volume and pitch it gives for a contact's strength. ARC-09.


func test_a_stronger_contact_is_louder_and_higher_between_the_sounds_own_ends() -> void:
	var sound: ContactSound = ContactSound.new()
	sound.volume_min_db = -30.0
	sound.volume_max_db = -10.0
	sound.pitch_min = 0.8
	sound.pitch_max = 1.2

	assert_float(sound.volume_db_at(0.0)).is_equal_approx(-30.0, 0.0001)
	assert_float(sound.volume_db_at(0.5)).is_equal_approx(-20.0, 0.0001)
	assert_float(sound.volume_db_at(1.0)).is_equal_approx(-10.0, 0.0001)
	assert_float(sound.pitch_at(0.0)).is_equal_approx(0.8, 0.0001)
	assert_float(sound.pitch_at(1.0)).is_equal_approx(1.2, 0.0001)
