extends GdUnitTestSuite
## PlayerSettings: a new player hears everything in full and has picked no language; it says what
## changed, and only when it did; and a text that is no settings is refused. SND-05, PLAT-12,
## ARC-42.

const MUSIC: PlayerSettings.Sound = PlayerSettings.Sound.MUSIC

var _settings: PlayerSettings


func before_test() -> void:
	_settings = PlayerSettings.new()


func test_a_new_player_hears_everything_in_full() -> void:
	for sound: PlayerSettings.Sound in PlayerSettings.Sound.values():
		assert_int(_settings.get_volume(sound)).is_equal(PlayerSettings.FULL_VOLUME)


func test_a_new_player_has_picked_no_language() -> void:
	assert_str(_settings.language).is_empty()


func test_a_volume_stays_between_off_and_full() -> void:
	_settings.set_volume(MUSIC, -3)
	assert_int(_settings.get_volume(MUSIC)).is_equal(0)

	_settings.set_volume(MUSIC, 99)
	assert_int(_settings.get_volume(MUSIC)).is_equal(PlayerSettings.FULL_VOLUME)


func test_it_says_which_sound_changed_and_only_when_it_did() -> void:
	var changes: Array[PlayerSettings.Sound] = []
	_settings.volume_changed.connect(
		func(sound: PlayerSettings.Sound) -> void: changes.append(sound)
	)

	_settings.set_volume(MUSIC, 2)
	_settings.set_volume(MUSIC, 2)

	assert_array(changes).contains_exactly([MUSIC])


func test_it_says_when_the_language_changed_and_only_when_it_did() -> void:
	var changes: Array[bool] = []
	_settings.language_changed.connect(func() -> void: changes.append(true))

	_settings.language = &"de"
	_settings.language = &"de"

	assert_array(changes).has_size(1)


func test_wrong_settings_are_refused_with_a_reason(
	text: String,
	reason: String,
	_test_parameters := [
		['{"version": 2}', "version 1"],
		['{"version": 1, "sound": 3}', "hold only"],
		['{"version": 1, "volumes": 3}', "is an object"],
		['{"version": 1, "volumes": {"birds": 3}}', "volumes holds only"],
		['{"version": 1, "volumes": {"music": 6}}', "music is a whole number"],
		['{"version": 1, "volumes": {"music": 1.5}}', "music is a whole number"],
		['{"version": 1, "volumes": {"music": "loud"}}', "music is a whole number"],
		['{"version": 1, "language": "xx"}', "language is one of"],
		['{"version": 1, "language": 3}', "language is a text"],
	]
) -> void:
	var parsed: Parsed = PlayerSettings.store.read(text)

	assert_object(parsed.value).is_null()
	assert_str(parsed.error).contains(reason)
