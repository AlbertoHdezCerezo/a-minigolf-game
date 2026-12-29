extends GdUnitTestSuite
## MusicScore: each chord comes in its turn, its notes follow one by one, and no two rounds
## are quite the same. SND-01, ARC-36.

var _layer: MusicLayer
var _score: MusicScore


func before_test() -> void:
	_layer = MusicLayer.new()
	_layer.root = 60
	_layer.chords = [PackedInt32Array([0, 4, 7, 11]), PackedInt32Array([-5, 2])]
	_layer.seconds_per_chord = 10.0
	_layer.seconds_per_note = 1.0
	_layer.first_note_after = 2.0
	_layer.first_note_spread = 1.0
	var random := RandomNumberGenerator.new()
	random.seed = 5
	_score = MusicScore.new(_layer, random)


func test_a_chord_sounds_at_once_with_its_three_lowest_tones() -> void:
	var notes: Array[MusicNote] = _play(0.0)

	assert_array(_pitches(notes)).is_equal([60, 64, 67])
	assert_bool(notes.all(func(note: MusicNote) -> bool: return note.is_chord_tone)).is_true()


func test_the_notes_of_the_chord_follow_from_the_lowest_up() -> void:
	_play(0.0)

	var notes: Array[MusicNote] = _play(9.0)

	assert_array(_pitches(notes)).is_equal([60, 64, 67, 71])
	assert_float(notes[0].time).is_between(2.0, 3.0)
	for index: int in range(1, notes.size()):
		assert_float(notes[index].time - notes[index - 1].time).is_between(1.0, 1.1)


func test_the_chords_go_round() -> void:
	var tones: Array[MusicNote] = _play(20.0).filter(
		func(note: MusicNote) -> bool: return note.is_chord_tone
	)

	assert_array(_pitches(tones)).is_equal([60, 64, 67, 55, 62, 60, 64, 67])


func test_the_same_chord_is_played_a_little_differently_each_time() -> void:
	_layer.chords = [PackedInt32Array([0])]

	var notes: Array[MusicNote] = _play(19.0).filter(
		func(note: MusicNote) -> bool: return not note.is_chord_tone
	)

	assert_int(notes.size()).is_equal(2)
	assert_float(notes[1].time - 10.0).is_not_equal(notes[0].time)
	assert_float(notes[1].volume).is_not_equal(notes[0].volume)


func test_with_silent_chords_only_the_notes_are_left() -> void:
	_layer.chord_volume = 0.0

	assert_array(_pitches(_play(9.0))).is_equal([60, 64, 67, 71])


## What the score asks for in the next [param seconds], in small steps.
func _play(seconds: float) -> Array[MusicNote]:
	const STEP: float = 0.05
	var played: Array[MusicNote] = []
	for step: int in roundi(seconds / STEP) + 1:
		_score.advance(0.0 if step == 0 else STEP)
		var note: MusicNote = _score.take_due()
		while note != null:
			played.append(note)
			note = _score.take_due()
	return played


func _pitches(notes: Array[MusicNote]) -> Array[int]:
	var pitches: Array[int] = []
	for note: MusicNote in notes:
		pitches.append(note.pitch)
	return pitches
