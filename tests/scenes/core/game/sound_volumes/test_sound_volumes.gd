extends GdUnitTestSuite
## SoundVolumes: each bus is as loud as the settings say from the start, follows them when they
## change, and is silent when its sound is off. SND-05, ARC-42.

const PretendSettings := preload("res://tests/scenes/core/data/settings/pretend_settings.gd")
const SCENE: PackedScene = preload("res://scenes/core/game/sound_volumes/sound_volumes.tscn")
const FOLDER: String = "user://test_sound_volumes"
const TOLERANCE: float = 0.001


func before_test() -> void:
	PretendSettings.put_in_place(self, FOLDER)


func after_test() -> void:
	for bus: StringName in [ContactSoundPlayer.BUS, RecordingLayerPlayer.BUS, MusicLayerPlayer.BUS]:
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), 1.0)


func test_the_game_starts_as_loud_as_the_settings_say() -> void:
	Settings.saved.set_volume(PlayerSettings.Sound.MUSIC, 0)

	_start()

	assert_float(_loudness(MusicLayerPlayer.BUS)).is_equal_approx(0.0, TOLERANCE)
	assert_float(_loudness(RecordingLayerPlayer.BUS)).is_equal_approx(1.0, TOLERANCE)
	assert_float(_loudness(ContactSoundPlayer.BUS)).is_equal_approx(1.0, TOLERANCE)


func test_each_step_is_louder_than_the_one_before() -> void:
	_start()
	var before: float = -1.0

	for volume: int in PlayerSettings.FULL_VOLUME + 1:
		Settings.saved.set_volume(PlayerSettings.Sound.NATURE, volume)
		assert_float(_loudness(RecordingLayerPlayer.BUS)).is_greater(before)
		before = _loudness(RecordingLayerPlayer.BUS)

	assert_float(before).is_equal_approx(1.0, TOLERANCE)


func test_a_sound_changes_no_other() -> void:
	_start()

	Settings.saved.set_volume(PlayerSettings.Sound.EFFECTS, 1)

	assert_float(_loudness(ContactSoundPlayer.BUS)).is_less(0.5)
	assert_float(_loudness(MusicLayerPlayer.BUS)).is_equal_approx(1.0, TOLERANCE)


func _start() -> void:
	var volumes: SoundVolumes = auto_free(SCENE.instantiate())
	add_child(volumes)


func _loudness(bus: StringName) -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
