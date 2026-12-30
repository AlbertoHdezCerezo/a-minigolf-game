extends GdUnitTestSuite
## NoteFeedbackChannel: plays the note of a cue as loud as the cue says; notes ring over each other
## until it is stopped, and a cue that names no note plays nothing. ARC-18, ARC-36.

const HARP: String = "res://assets/audio/instruments/harp"
const TOLERANCE: float = 0.001

var _channel: NoteFeedbackChannel


func before_test() -> void:
	_channel = auto_free(NoteFeedbackChannel.new())
	_channel.instrument = HARP
	_channel.volume = 0.5
	add_child(_channel)


func test_a_cue_plays_its_note() -> void:
	_channel.play(NoteFeedbackCue.new(60, 0.4))

	var playing: Array[AudioStreamPlayer] = _playing()
	assert_int(playing.size()).is_equal(1)
	assert_str(playing[0].stream.resource_path).is_equal(HARP.path_join("note_60.wav"))
	assert_float(playing[0].volume_linear).is_equal_approx(0.2, TOLERANCE)


func test_notes_ring_over_each_other_until_it_stops() -> void:
	for pitch: int in [53, 60, 65]:
		_channel.play(NoteFeedbackCue.new(pitch, 1.0))
	assert_int(_playing().size()).is_equal(3)

	_channel.stop()
	for frame: int in 120:
		await get_tree().process_frame
		if _playing().is_empty():
			break

	assert_array(_playing()).is_empty()


func test_a_note_after_it_stopped_is_heard_alone() -> void:
	_channel.play(NoteFeedbackCue.new(53, 1.0))
	_channel.stop()

	_channel.play(NoteFeedbackCue.new(60, 1.0))

	assert_int(_playing().size()).is_equal(1)
	assert_float(_playing()[0].volume_linear).is_equal_approx(0.5, TOLERANCE)


func test_more_notes_than_voices_take_the_place_of_the_first() -> void:
	for index: int in NoteFeedbackChannel.MAX_VOICES + 1:
		_channel.play(NoteFeedbackCue.new(60, 1.0))

	assert_int(_playing().size()).is_equal(NoteFeedbackChannel.MAX_VOICES)


func test_a_cue_without_a_note_plays_nothing() -> void:
	_channel.play(FeedbackCue.new())

	assert_array(_playing()).is_empty()


func _playing() -> Array[AudioStreamPlayer]:
	var playing: Array[AudioStreamPlayer] = []
	for voice: AudioStreamPlayer in _channel.find_children("*", "AudioStreamPlayer", true, false):
		if voice.playing:
			playing.append(voice)
	return playing
