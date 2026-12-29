extends GdUnitTestSuite
## Instrument: a pitch is played from the nearest recorded one, at the speed that brings it
## there. ARC-36.

var _harp := Instrument.new(SoundscapeStore.INSTRUMENTS.path_join("harp"))


func test_a_recorded_note_plays_as_it_is() -> void:
	var player: AudioStreamPlayer = auto_free(AudioStreamPlayer.new())

	_harp.tune(player, MusicNote.new(0.0, 60, 1.0, false))

	assert_str(player.stream.resource_path).ends_with("harp/note_60.wav")
	assert_float(player.pitch_scale).is_equal_approx(1.0, 0.0001)


func test_a_pitch_in_between_plays_from_the_nearest_one() -> void:
	var player: AudioStreamPlayer = auto_free(AudioStreamPlayer.new())

	_harp.tune(player, MusicNote.new(0.0, 61, 1.0, true))

	assert_str(player.stream.resource_path).ends_with("harp/tone_60.wav")
	assert_float(player.pitch_scale).is_equal_approx(1.0595, 0.0001)


func test_an_octave_up_is_twice_as_fast() -> void:
	assert_float(Instrument.speed_for(48, 60)).is_equal_approx(2.0, 0.0001)


func test_an_instrument_is_told_by_its_files() -> void:
	assert_bool(Instrument.is_in(SoundscapeStore.INSTRUMENTS.path_join("harp"))).is_true()
	assert_bool(Instrument.is_in(SoundscapeStore.RECORDINGS)).is_false()


func test_a_folder_that_is_not_there_is_not_playable() -> void:
	assert_bool(Instrument.new("res://nowhere").is_playable()).is_false()
