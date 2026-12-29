extends GdUnitTestSuite
## ContactSoundPlayer: sounds played and followed by hand, checked by the state it is in and
## how loud and how high it plays. ARC-09.

## Long enough for any fade to finish.
const LONG: float = 10.0
const FRAME: float = 1.0 / 60.0

var _player: ContactSoundPlayer
var _loop: ContactSound
var _burst: ContactSound


func before_test() -> void:
	_loop = ContactSound.new()
	_loop.track = AudioStreamWAV.new()
	_loop.is_continuous = true
	_loop.volume_min_db = -30.0
	_loop.volume_max_db = -6.0
	_loop.pitch_min = 0.8
	_loop.pitch_max = 1.2
	_burst = ContactSound.new()
	_burst.track = AudioStreamWAV.new()
	_player = auto_free(ContactSoundPlayer.new())
	add_child(_player)


func test_a_player_starts_silent() -> void:
	_player._process(LONG)

	assert_int(_player.state).is_equal(ContactSoundPlayer.State.SILENT)
	assert_float(_player.get_volume()).is_equal(0.0)


func test_a_burst_plays_as_loud_and_high_as_the_contact_is_strong() -> void:
	_burst.volume_min_db = -20.0
	_burst.volume_max_db = 0.0
	_burst.pitch_min = 1.0
	_burst.pitch_max = 2.0

	_player.burst(_burst, 0.5)

	assert_int(_player.state).is_equal(ContactSoundPlayer.State.BURST)
	assert_object(_player.sound).is_same(_burst)
	assert_float(_player.get_burst_volume_db()).is_equal_approx(-10.0, 0.0001)
	assert_float(_player.get_pitch()).is_equal_approx(1.5, 0.0001)


func test_each_burst_is_pitched_a_little_differently_within_its_variation() -> void:
	_burst.pitch_variation = 0.1
	_player.set_seed(7)

	_player.burst(_burst, 1.0)
	var first: float = _player.get_pitch()
	_player.burst(_burst, 1.0)
	var second: float = _player.get_pitch()

	assert_float(first).is_not_equal(second)
	for pitch: float in [first, second]:
		assert_float(absf(pitch - 1.0)).is_less_equal(0.1)


func test_a_missing_sound_plays_nothing() -> void:
	_player.burst(null, 1.0)
	_player.follow(null, 1.0)

	assert_int(_player.state).is_equal(ContactSoundPlayer.State.SILENT)


func test_a_followed_sound_fades_in_to_the_volume_of_the_contacts_strength() -> void:
	_player.follow(_loop, 1.0)
	_player._process(_loop.fade_in_time * 0.1)
	var starting: float = _player.get_volume()
	_player._process(LONG)

	assert_int(_player.state).is_equal(ContactSoundPlayer.State.FOLLOWING)
	assert_float(starting).is_between(0.001, db_to_linear(-6.0) * 0.5)
	assert_float(_player.get_volume()).is_equal_approx(db_to_linear(-6.0), 0.0001)
	assert_float(_player.get_pitch()).is_equal_approx(1.2, 0.0001)


func test_a_weaker_contact_is_followed_quieter_and_lower() -> void:
	_player.follow(_loop, 1.0)
	_player._process(LONG)

	_player.follow(_loop, 0.0)
	_player._process(LONG)

	assert_float(_player.get_volume()).is_equal_approx(db_to_linear(-30.0), 0.0001)
	assert_float(_player.get_pitch()).is_equal_approx(0.8, 0.0001)


func test_a_contact_too_slow_to_sound_dies_away_instead_of_cutting() -> void:
	_player.follow(_loop, 1.0)
	_player._process(LONG)
	var playing: float = _player.get_volume()

	_player.follow(_loop, 0.0, false)
	_player._process(_loop.fade_out_time)
	var dying: float = _player.get_volume()
	_player._process(LONG)

	assert_float(dying).is_between(playing * 0.2, playing * 0.5)
	assert_int(_player.state).is_equal(ContactSoundPlayer.State.SILENT)
	assert_float(_player.get_volume()).is_equal(0.0)


func test_a_sound_plays_on_through_a_short_loss_of_contact() -> void:
	_player.follow(_loop, 1.0)
	_player._process(LONG)
	var playing: float = _player.get_volume()

	_player.release()
	_player._process(_loop.contact_lost_time * 0.5)

	assert_int(_player.state).is_equal(ContactSoundPlayer.State.CONTACT_LOST)
	assert_float(_player.get_volume()).is_equal_approx(playing, 0.0001)

	_player.follow(_loop, 1.0)
	assert_int(_player.state).is_equal(ContactSoundPlayer.State.FOLLOWING)


func test_a_sound_dies_away_when_contact_stays_lost() -> void:
	_player.follow(_loop, 1.0)
	_player._process(LONG)

	_player.release()
	_player._process(_loop.contact_lost_time * 2.0)
	_player._process(LONG)

	assert_int(_player.state).is_equal(ContactSoundPlayer.State.SILENT)
	assert_float(_player.get_volume()).is_equal(0.0)


func test_a_contact_back_but_too_slow_to_sound_dies_away_without_waiting() -> void:
	_player.follow(_loop, 1.0)
	_player._process(LONG)
	var playing: float = _player.get_volume()
	_player.release()

	_player.follow(_loop, 0.0, false)
	_player._process(_loop.contact_lost_time * 0.5)

	assert_int(_player.state).is_equal(ContactSoundPlayer.State.FOLLOWING)
	assert_float(_player.get_volume()).is_less(playing)


func test_a_followed_sound_that_is_no_loop_plays_once_until_it_was_silent() -> void:
	_burst.track = _short_track()
	_player.follow(_burst, 1.0)
	_player._process(LONG)
	var audio: AudioStreamPlayer = _player.get_child(0)
	var at_first: bool = audio.playing
	audio.stop()
	_player._process(FRAME)
	var after_its_end: bool = audio.playing
	_player.follow(_burst, 0.0, false)
	_player._process(LONG)
	_player.follow(_burst, 1.0)
	_player._process(LONG)

	assert_bool(at_first).is_true()
	assert_bool(after_its_end).is_false()
	assert_bool(audio.playing).is_true()


func test_releasing_a_silent_player_or_a_burst_changes_nothing() -> void:
	_player.release()
	assert_int(_player.state).is_equal(ContactSoundPlayer.State.SILENT)

	_player.burst(_burst, 1.0)
	_player.release()
	assert_int(_player.state).is_equal(ContactSoundPlayer.State.BURST)


## A second of silence.
func _short_track() -> AudioStreamWAV:
	var track := AudioStreamWAV.new()
	var silence := PackedByteArray()
	silence.resize(track.mix_rate)
	track.data = silence
	return track
